import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';

class CategoryRepository {
  CategoryRepository._();
  static final CategoryRepository instance = CategoryRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _db.collection('users').doc(uid).collection('categories');

  /// Lista de categorías por defecto según Arquitectura_Firebase.md §3.10
  static const List<CategoryModel> defaultCategories = [
    // Gastos
    CategoryModel(id: 'cat_comida', name: 'Comida', icon: 'utensils', colorHex: '#FF6B6B', type: 'expense', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'cat_transporte', name: 'Transporte', icon: 'car', colorHex: '#5AA9FF', type: 'expense', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'cat_suscripciones', name: 'Suscripciones', icon: 'repeat', colorHex: '#7C5CFF', type: 'expense', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'cat_hogar', name: 'Hogar', icon: 'home', colorHex: '#FFA940', type: 'expense', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'cat_salud', name: 'Salud', icon: 'heart', colorHex: '#FF4D4F', type: 'expense', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'cat_entretenimiento', name: 'Entretenimiento', icon: 'film', colorHex: '#9254DE', type: 'expense', sortOrder: 6, isDefault: true),
    CategoryModel(id: 'cat_educacion', name: 'Educación', icon: 'book', colorHex: '#36CFC9', type: 'expense', sortOrder: 7, isDefault: true),
    CategoryModel(id: 'cat_compras', name: 'Compras', icon: 'shopping-bag', colorHex: '#F759AB', type: 'expense', sortOrder: 8, isDefault: true),
    CategoryModel(id: 'cat_otros_gastos', name: 'Otros', icon: 'tag', colorHex: '#8C8C8C', type: 'expense', sortOrder: 9, isDefault: true),
    // Ingresos
    CategoryModel(id: 'cat_salario', name: 'Salario', icon: 'briefcase', colorHex: '#3DDC97', type: 'income', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'cat_freelance', name: 'Freelance', icon: 'laptop', colorHex: '#13C2C2', type: 'income', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'cat_otros_ingresos', name: 'Otros ingresos', icon: 'plus-circle', colorHex: '#52C41A', type: 'income', sortOrder: 3, isDefault: true),
  ];

  /// Siembra categorías por defecto en el primer acceso si la colección está vacía.
  Future<void> seedDefaultsIfNeeded(String uid) async {
    final col = _collection(uid);
    final snap = await col.limit(1).get();
    if (snap.docs.isEmpty) {
      final batch = _db.batch();
      for (final cat in defaultCategories) {
        batch.set(col.doc(cat.id), cat.toFirestore());
      }
      await batch.commit();
    }
  }

  Stream<List<CategoryModel>> watchCategories(String uid) {
    return _collection(uid)
        .where('archived', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => CategoryModel.fromFirestore(doc.data(), doc.id))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));
  }

  Future<void> addCategory(String uid, CategoryModel category) async {
    await _collection(uid).doc(category.id).set(category.toFirestore());
  }

  Future<void> archiveCategory(String uid, String categoryId) async {
    await _collection(uid).doc(categoryId).update({'archived': true});
  }
}
