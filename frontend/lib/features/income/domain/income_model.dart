class IncomeModel {
  final int id;
  final double amount;
  final String category;
  final String categoryDisplay;
  final DateTime date;
  final String source;
  final String description;

  IncomeModel({
    required this.id,
    required this.amount,
    required this.category,
    required this.categoryDisplay,
    required this.date,
    required this.source,
    required this.description,
  });

  factory IncomeModel.fromJson(Map<String, dynamic> json) {
    return IncomeModel(
      id: json['id'] as int,
      amount: double.parse(json['amount'].toString()),
      category: json['category'] as String,
      categoryDisplay: json['category_display'] as String,
      date: DateTime.parse(json['date'].toString()),
      source: (json['source'] ?? '') as String,
      description: (json['description'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'source': source,
      'description': description,
    };
  }
}
