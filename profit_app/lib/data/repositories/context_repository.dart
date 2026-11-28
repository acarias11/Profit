import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/context_model.dart';

class ContextRepository {
  ContextRepository._();
  static final ContextRepository instance = ContextRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _db.collection('users').doc(uid).collection('contexts');

  /// Contextos por defecto según Arquitectura_Firebase.md §3.10
  static const List<ContextModel> defaultContexts = [
    ContextModel(id: 'ctx_personal', name: 'Personal', icon: 'user'),
    ContextModel(id: 'ctx_amigos', name: 'Amigos', icon: 'users'),
    ContextModel(id: 'ctx_trabajo', name: 'Trabajo', icon: 'briefcase'),
    ContextModel(id: 'ctx_familia', name: 'Familia', icon: 'home'),
    ContextModel(id: 'ctx_pareja', name: 'Pareja', icon: 'heart'),
  ];

  Future<void> seedDefaultsIfNeeded(String uid) async {
    final col = _collection(uid);
    final snap = await col.limit(1).get();
    if (snap.docs.isEmpty) {
      final batch = _db.batch();
      for (final ctx in defaultContexts) {
        batch.set(col.doc(ctx.id), ctx.toFirestore());
      }
      await batch.commit();
    }
  }

  Stream<List<ContextModel>> watchContexts(String uid) {
    return _collection(uid)
        .where('archived', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ContextModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }
}
