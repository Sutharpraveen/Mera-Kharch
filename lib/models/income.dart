class Income {
  final int? id;
  final String title;
  final double amount;
  final DateTime date;
  final String category;

  Income({
    this.id,
    required this.title,
    required this.amount,
    required this.date,
    this.category = 'Other',
  });

  Map<String, dynamic> toMap() => {
        "id": id,
        "title": title,
        "amount": amount,
        "date": date.toIso8601String(),
        "category": category,
      };

  factory Income.fromMap(Map<String, dynamic> map) => Income(
        id: map["id"] as int?,
        title: map["title"] as String? ?? "Income",
        amount: (map["amount"] as num).toDouble(),
        date: DateTime.parse(map["date"] as String),
        category: map["category"] as String? ?? 'Other',
      );
}
