class Promotion {
  final String id;
  final String storeId;
  final String title;
  final String? description;
  final int? pointsRequired;
  final bool isActive;
  final DateTime createdAt;

  Promotion({
    required this.id,
    required this.storeId,
    required this.title,
    this.description,
    this.pointsRequired,
    this.isActive = true,
    required this.createdAt,
  });

  factory Promotion.fromJson(Map<String, dynamic> json) {
    return Promotion(
      id: json['id'] as String,
      storeId: json['store_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      pointsRequired: json['points_required'] as int?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'store_id': storeId,
      'title': title,
      'description': description,
      'points_required': pointsRequired,
      'is_active': isActive,
    };
  }
}
