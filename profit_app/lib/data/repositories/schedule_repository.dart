import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/schedule_model.dart';

class ScheduleRepository {
  ScheduleRepository._();
  static final ScheduleRepository instance = ScheduleRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _db.collection('users').doc(uid).collection('schedules');

  /// Escucha todas las suscripciones (`type: 'subscription'`).
  Stream<List<ScheduleModel>> watchSubscriptions(String uid) {
    return _collection(uid)
        .where('type', isEqualTo: 'subscription')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ScheduleModel.fromFirestore(d.data(), d.id))
            .toList()
          ..sort((a, b) => a.nextDateKey.compareTo(b.nextDateKey)));
  }

  /// Escucha programaciones de ingreso (`type: 'income'`), por ejemplo salario quincenal.
  Stream<List<ScheduleModel>> watchIncomeSchedules(String uid) {
    return _collection(uid)
        .where('type', isEqualTo: 'income')
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ScheduleModel.fromFirestore(d.data(), d.id))
            .toList());
  }

  /// Guarda una nueva programación o suscripción.
  Future<void> createSchedule(String uid, ScheduleModel schedule) async {
    final docRef = schedule.id.isNotEmpty
        ? _collection(uid).doc(schedule.id)
        : _collection(uid).doc();

    await docRef.set(schedule.toFirestore());
  }

  /// Cambia el estado activo de una programación (pausar o reactivar, nunca borrar físicamente según arquitectura).
  Future<void> setActive(String uid, String scheduleId, bool active) async {
    await _collection(uid).doc(scheduleId).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Actualiza monto o regla de una suscripción existente.
  Future<void> updateSchedule(
      String uid, String scheduleId, Map<String, dynamic> data) async {
    await _collection(uid).doc(scheduleId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Registra que el usuario usó esta suscripción hoy (T28).
  Future<void> markUsed(String uid, String scheduleId) async {
    await _collection(uid).doc(scheduleId).update({
      'lastUsedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
