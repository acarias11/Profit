import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';

/// CRUD del documento users/{uid} en Firestore.
class UserRepository {
  UserRepository._();
  static final UserRepository instance = UserRepository._();

  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      _db.collection('users').doc(uid);

  /// Stream del perfil. Emite null si el doc no existe.
  Stream<UserProfile?> watchUser(String uid) {
    return _ref(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserProfile.fromFirestore(snap.data()!, uid);
    });
  }

  Future<UserProfile?> getUser(String uid) async {
    final snap = await _ref(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromFirestore(snap.data()!, uid);
  }

  /// Crea el documento de perfil si aún no existe (primer login).
  Future<void> createUserIfNeeded(User firebaseUser) async {
    final snap = await _ref(firebaseUser.uid).get();
    if (!snap.exists) {
      final profile = UserProfile.defaultFor(firebaseUser);
      await _ref(firebaseUser.uid).set(profile.toFirestore());
    }
  }

  /// Marca el onboarding como completado y guarda la moneda elegida.
  Future<void> markOnboardingDone(String uid, {String? currency}) async {
    await _ref(uid).set({
      'onboardingDone': true,
      if (currency != null) 'baseCurrency': currency,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Actualiza campos sueltos del perfil.
  Future<void> updateProfile(
      String uid, Map<String, dynamic> data) async {
    await _ref(uid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
