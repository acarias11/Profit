/// Modelo de contexto de gasto/ingreso (Personal, Familia, Amigos, etc.).
/// Colección: users/{uid}/contexts/{contextId}
class ContextModel {
  final String id;
  final String name;
  final String icon;
  final bool archived;

  const ContextModel({
    required this.id,
    required this.name,
    required this.icon,
    this.archived = false,
  });

  factory ContextModel.fromFirestore(Map<String, dynamic> data, String id) {
    return ContextModel(
      id: id,
      name: (data['name'] as String?) ?? '',
      icon: (data['icon'] as String?) ?? 'user',
      archived: (data['archived'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'icon': icon,
      'archived': archived,
    };
  }
}
