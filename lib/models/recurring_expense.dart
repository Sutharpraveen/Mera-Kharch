class RecurringExpense {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final String? notes;
  final String repeatType; // 'monthly' | 'weekly'
  final DateTime startDate;
  final int dayOfMonth; // 1-31 for monthly
  final DateTime? lastAppliedDate;

  RecurringExpense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.notes,
    required this.repeatType,
    required this.startDate,
    this.dayOfMonth = 1,
    this.lastAppliedDate,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'notes': notes,
        'repeat_type': repeatType,
        'start_date': startDate.toIso8601String(),
        'day_of_month': dayOfMonth,
        'last_applied_date':
            lastAppliedDate?.toIso8601String(),
      };

  factory RecurringExpense.fromMap(Map<String, dynamic> map) =>
      RecurringExpense(
        id: map['id'] as int?,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] as String,
        notes: map['notes'] as String?,
        repeatType: map['repeat_type'] as String? ?? 'monthly',
        startDate: DateTime.parse(map['start_date'] as String),
        dayOfMonth: map['day_of_month'] as int? ?? 1,
        lastAppliedDate: map['last_applied_date'] != null
            ? DateTime.parse(map['last_applied_date'] as String)
            : null,
      );

  RecurringExpense copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    String? notes,
    String? repeatType,
    DateTime? startDate,
    int? dayOfMonth,
    DateTime? lastAppliedDate,
  }) =>
      RecurringExpense(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        notes: notes ?? this.notes,
        repeatType: repeatType ?? this.repeatType,
        startDate: startDate ?? this.startDate,
        dayOfMonth: dayOfMonth ?? this.dayOfMonth,
        lastAppliedDate: lastAppliedDate ?? this.lastAppliedDate,
      );
}
