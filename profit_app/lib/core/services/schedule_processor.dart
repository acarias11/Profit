import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/models/schedule_model.dart';
import '../utils/date_keys.dart';
import '../utils/schedule_rules.dart';

/// Procesa en cliente las programaciones (suscripciones e ingresos) cuya fecha
/// `nextDateKey <= todayKey`, creando su transacción con ID determinístico
/// `{scheduleId}_{dateKey}` y avanzando `nextDateKey`.
/// Garantiza que se descuenten o acrediten al pasar la fecha incluso sin Cloud Functions.
class ScheduleProcessor {
  ScheduleProcessor._();

  // Usado solo para evitar ejecuciones simultáneas, NO para bloquear re-runs.
  static bool _isRunning = false;

  static Future<int> processDueSchedules(String uid) async {
    if (_isRunning) return 0;
    _isRunning = true;

    try {
      final db = FirebaseFirestore.instance;
      final todayKey = DateKeys.todayKey();
      final schedulesRef = db.collection('users').doc(uid).collection('schedules');
      final txRef = db.collection('users').doc(uid).collection('transactions');

      final snap = await schedulesRef
          .where('active', isEqualTo: true)
          .where('nextDateKey', isLessThanOrEqualTo: todayKey)
          .get();

      if (snap.docs.isEmpty) return 0;

      int createdCount = 0;
      final batch = db.batch();

      for (final doc in snap.docs) {
        final schedule = ScheduleModel.fromFirestore(doc.data(), doc.id);
        var currentDueKey = schedule.nextDateKey;
        var stillActive = schedule.active;
        var guard = 0;

        while (stillActive &&
            currentDueKey.compareTo(todayKey) <= 0 &&
            guard < 12) {
          guard++;
          final deterministicId = '${schedule.id}_$currentDueKey';
          final dueDate = DateKeys.noonLocal(currentDueKey);
          final txType = schedule.type == 'income' ? 'income' : 'expense';
          final fallbackCat =
              schedule.type == 'income' ? 'cat_salario' : 'cat_suscripciones';

          batch.set(
            txRef.doc(deterministicId),
            {
              'type': txType,
              'amountCents': schedule.amountCents,
              'currency': schedule.currency,
              'categoryId': schedule.categoryId ?? fallbackCat,
              if (schedule.contextId != null) 'contextId': schedule.contextId,
              'note': schedule.name,
              'date': Timestamp.fromDate(dueDate),
              'dateKey': currentDueKey,
              'monthKey': DateKeys.monthKey(dueDate),
              'weekKey': DateKeys.weekKey(dueDate),
              'source': 'schedule',
              'status': schedule.mode == 'variable' ? 'pending' : 'confirmed',
              'scheduleId': schedule.id,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
          createdCount++;

          final nextKey = ScheduleRules.nextOccurrence(
            schedule.rule,
            currentDueKey,
          );

          if (schedule.endDate != null &&
              nextKey.compareTo(schedule.endDate!) > 0) {
            stillActive = false;
            currentDueKey = nextKey;
            break;
          }
          currentDueKey = nextKey;
        }

        // Siempre actualiza nextDateKey, aunque la tx ya existiera (merge idempotente).
        final nextDate = DateKeys.noonLocal(currentDueKey);
        batch.update(doc.reference, {
          'nextDateKey': currentDueKey,
          'nextDate': Timestamp.fromDate(nextDate),
          'active': stillActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Commitea siempre que haya schedules vencidos: actualiza nextDateKey aunque
      // las transacciones ya existieran (IDs determinísticos con merge:true).
      await batch.commit();
      return createdCount;
    } finally {
      _isRunning = false;
    }
  }
}
