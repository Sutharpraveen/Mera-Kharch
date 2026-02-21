import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/expense.dart';
import '../models/income.dart';
import '../models/recurring_expense.dart';

class DbService {
  static final DbService _instance = DbService._internal();
  factory DbService() => _instance;
  DbService._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, "expense_tracker.db");

    return openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await db.execute("""
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL,
            notes TEXT
          )
        """);
        await db.execute("""
          CREATE TABLE income(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            category TEXT DEFAULT 'Other'
          )
        """);
        await db.execute("""
          CREATE TABLE recurring_expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            notes TEXT,
            repeat_type TEXT NOT NULL,
            start_date TEXT NOT NULL,
            day_of_month INTEGER DEFAULT 1,
            last_applied_date TEXT
          )
        """);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              "ALTER TABLE expenses ADD COLUMN notes TEXT");
          await db.execute("""
            CREATE TABLE IF NOT EXISTS income(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              amount REAL NOT NULL,
              date TEXT NOT NULL
            )
          """);
        }
        if (oldVersion < 3) {
          try {
            await db.execute(
                "ALTER TABLE income ADD COLUMN category TEXT DEFAULT 'Other'");
          } catch (_) {}
        }
        if (oldVersion < 4) {
          await db.execute("""
            CREATE TABLE IF NOT EXISTS recurring_expenses(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              amount REAL NOT NULL,
              category TEXT NOT NULL,
              notes TEXT,
              repeat_type TEXT NOT NULL,
              start_date TEXT NOT NULL,
              day_of_month INTEGER DEFAULT 1,
              last_applied_date TEXT
            )
          """);
        }
      },
    );
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert("expenses", expense.toMap());
  }

  Future<List<Expense>> getExpenses() async {
    final db = await database;
    final rows = await db.query("expenses", orderBy: "date DESC");
    return rows.map((e) => Expense.fromMap(e)).toList();
  }

  Future<List<Expense>> getExpensesBetween(DateTime start, DateTime end) async {
    final db = await database;
    final startStr = DateTime(start.year, start.month, start.day).toIso8601String();
    final endStr = DateTime(end.year, end.month, end.day, 23, 59, 59).toIso8601String();
    final rows = await db.query(
      "expenses",
      where: "date >= ? AND date <= ?",
      whereArgs: [startStr, endStr],
      orderBy: "date DESC",
    );
    return rows.map((e) => Expense.fromMap(e)).toList();
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete("expenses", where: "id = ?", whereArgs: [id]);
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return db.update(
      "expenses",
      expense.toMap(),
      where: "id = ?",
      whereArgs: [expense.id],
    );
  }

  Future<int> insertIncome(Income income) async {
    final db = await database;
    return db.insert("income", income.toMap());
  }

  Future<List<Income>> getIncome() async {
    final db = await database;
    final rows = await db.query("income", orderBy: "date DESC");
    return rows.map((e) => Income.fromMap(e)).toList();
  }

  Future<int> deleteIncome(int id) async {
    final db = await database;
    return db.delete("income", where: "id = ?", whereArgs: [id]);
  }

  Future<int> updateIncome(Income income) async {
    if (income.id == null) return 0;
    final db = await database;
    return db.update(
      "income",
      income.toMap(),
      where: "id = ?",
      whereArgs: [income.id],
    );
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete("expenses");
    await db.delete("income");
    await db.delete("recurring_expenses");
  }

  Future<void> insertExpensesBulk(List<Expense> list) async {
    final db = await database;
    final batch = db.batch();
    for (final e in list) {
      batch.insert("expenses", e.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> insertIncomesBulk(List<Income> list) async {
    final db = await database;
    final batch = db.batch();
    for (final i in list) {
      batch.insert("income", i.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<List<RecurringExpense>> getRecurringExpenses() async {
    final db = await database;
    final rows = await db.query('recurring_expenses', orderBy: 'id ASC');
    return rows.map((r) => RecurringExpense.fromMap(r)).toList();
  }

  Future<int> insertRecurringExpense(RecurringExpense r) async {
    final db = await database;
    final map = r.toMap()..remove('id');
    return db.insert('recurring_expenses', map);
  }

  Future<int> updateRecurringExpense(RecurringExpense r) async {
    if (r.id == null) return 0;
    final db = await database;
    return db.update(
      'recurring_expenses',
      r.toMap(),
      where: 'id = ?',
      whereArgs: [r.id],
    );
  }

  Future<int> deleteRecurringExpense(int id) async {
    final db = await database;
    return db.delete('recurring_expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// Runs all recurring expense applications in one transaction to avoid
  /// duplicate entries if the app crashes between insert and update.
  Future<void> applyRecurringInTransaction(
    List<Expense> expensesToInsert,
    List<RecurringExpense> recurringToUpdate,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final e in expensesToInsert) {
        await txn.insert('expenses', e.toMap());
      }
      for (final r in recurringToUpdate) {
        if (r.id != null) {
          await txn.update(
            'recurring_expenses',
            r.toMap(),
            where: 'id = ?',
            whereArgs: [r.id],
          );
        }
      }
    });
  }
}
