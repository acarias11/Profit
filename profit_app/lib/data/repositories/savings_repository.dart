import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/budget_envelope.dart';
import '../models/savings_goal.dart';

class SavingsRepository {
  SavingsRepository._();
  static final SavingsRepository instance = SavingsRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _goals(String uid) =>
      _db.collection('users').doc(uid).collection('goals');

  CollectionReference<Map<String, dynamic>> _envelopes(String uid) =>
      _db.collection('users').doc(uid).collection('envelopes');

  Stream<List<SavingsGoal>> watchGoals(String uid) {
    return _goals(uid)
        .where('archived', isEqualTo: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => SavingsGoal.fromFirestore(doc.data(), doc.id))
                  .toList()
                ..sort((a, b) {
                  if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
                  return a.createdAt.compareTo(b.createdAt);
                }),
        );
  }

  Future<void> saveGoal(String uid, SavingsGoal goal) async {
    final activeGoals = await _goals(
      uid,
    ).where('archived', isEqualTo: false).get();
    final batch = _db.batch();
    for (final doc in activeGoals.docs) {
      if (doc.id != goal.id &&
          goal.isPrimary &&
          doc.data()['isPrimary'] == true) {
        batch.update(doc.reference, {'isPrimary': false});
      }
    }

    final ref = goal.id.isEmpty ? _goals(uid).doc() : _goals(uid).doc(goal.id);
    batch.set(ref, goal.toFirestore());
    await batch.commit();
  }

  Future<void> archiveGoal(String uid, String goalId) async {
    await _goals(
      uid,
    ).doc(goalId).update({'archived': true, 'isPrimary': false});
  }

  Future<void> addContribution(
    String uid,
    String goalId, {
    required int amountCents,
    required String dateKey,
    String? note,
  }) async {
    if (amountCents == 0) {
      throw ArgumentError.value(
        amountCents,
        'amountCents',
        'No puede ser cero.',
      );
    }
    final goalRef = _goals(uid).doc(goalId);
    final contributionRef = goalRef.collection('contributions').doc();
    final batch = _db.batch();
    batch.set(contributionRef, {
      'amountCents': amountCents,
      'dateKey': dateKey,
      if (note != null && note.isNotEmpty) 'note': note,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(goalRef, {'savedCents': FieldValue.increment(amountCents)});
    await batch.commit();
  }

  Stream<List<BudgetEnvelope>> watchEnvelopes(String uid, String monthKey) {
    return _envelopes(uid)
        .where('monthKey', isEqualTo: monthKey)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BudgetEnvelope.fromFirestore(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> saveEnvelope(String uid, BudgetEnvelope envelope) async {
    final id = '${envelope.categoryId}_${envelope.monthKey}';
    await _envelopes(uid).doc(id).set(envelope.toFirestore());
  }

  Future<void> deleteEnvelope(String uid, String envelopeId) async {
    await _envelopes(uid).doc(envelopeId).delete();
  }
}
