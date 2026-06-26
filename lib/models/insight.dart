/// Represents a smart spending insight
class Insight {
  final String id;
  final String title;
  final String description;
  final InsightType type;
  final double? percentageChange;
  final String? categoryName;
  final String emoji;

  const Insight({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    this.percentageChange,
    this.categoryName,
    required this.emoji,
  });
}

enum InsightType {
  overspending,
  saving,
  trend,
  tip,
  budget,
  achievement,
}
