class CategoryModel {
  final String id;
  final String? userId;
  final String name;
  final bool isDefault;
  final DateTime? createdAt;

  CategoryModel({
    required this.id,
    this.userId,
    required this.name,
    this.isDefault = false,
    this.createdAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      name: json['name'] as String,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (userId != null) 'user_id': userId,
      'name': name,
      'is_default': isDefault,
    };
  }
}
