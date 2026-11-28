/// Modelo de categoría de transacción.
/// Colección: users/{uid}/categories/{categoryId}
class CategoryModel {
  final String id;
  final String name;
  final String icon; // nombre de ícono lucide/material (ej. "utensils", "car", etc.)
  final String colorHex;
  final String type; // "expense", "income", "both"
  final int sortOrder;
  final bool isDefault;
  final bool archived;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.type,
    required this.sortOrder,
    this.isDefault = false,
    this.archived = false,
  });

  factory CategoryModel.fromFirestore(Map<String, dynamic> data, String id) {
    return CategoryModel(
      id: id,
      name: (data['name'] as String?) ?? '',
      icon: (data['icon'] as String?) ?? 'circle',
      colorHex: (data['colorHex'] as String?) ?? '#3DDC97',
      type: (data['type'] as String?) ?? 'expense',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isDefault: (data['isDefault'] as bool?) ?? false,
      archived: (data['archived'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'icon': icon,
      'colorHex': colorHex,
      'type': type,
      'sortOrder': sortOrder,
      'isDefault': isDefault,
      'archived': archived,
    };
  }

  CategoryModel copyWith({
    String? name,
    String? icon,
    String? colorHex,
    String? type,
    int? sortOrder,
    bool? isDefault,
    bool? archived,
  }) {
    return CategoryModel(
      id: id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      type: type ?? this.type,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      archived: archived ?? this.archived,
    );
  }
}
