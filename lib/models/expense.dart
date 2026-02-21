class Expense {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String? notes;

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        "id": id,
        "title": title,
        "amount": amount,
        "category": category,
        "date": date.toIso8601String(),
        "notes": notes,
      };

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map["id"] as int?,
        title: map["title"] as String,
        amount: (map["amount"] as num).toDouble(),
        category: map["category"] as String,
        date: DateTime.parse(map["date"] as String),
        notes: map["notes"] as String?,
      );
}
