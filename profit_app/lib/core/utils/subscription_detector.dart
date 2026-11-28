import '../../data/models/schedule_model.dart';
import '../../data/models/transaction_model.dart';

class ForgottenSubscription {
  final ScheduleModel schedule;
  final int daysSinceLastUse;
  final int totalPaidCents;

  const ForgottenSubscription({
    required this.schedule,
    required this.daysSinceLastUse,
    required this.totalPaidCents,
  });
}

/// Detecta suscripciones activas sin uso registrado por más de [thresholdDays] días (T28).
class SubscriptionDetector {
  SubscriptionDetector._();

  static const int defaultThresholdDays = 45;

  static List<ForgottenSubscription> detectForgotten(
    List<ScheduleModel> schedules,
    List<TransactionModel> scheduleTransactions, {
    DateTime? now,
    int thresholdDays = defaultThresholdDays,
  }) {
    final referenceNow = now ?? DateTime.now();

    final totalsBySchedule = <String, int>{};
    for (final tx in scheduleTransactions) {
      final sid = tx.scheduleId;
      if (sid == null || sid.isEmpty) continue;
      totalsBySchedule[sid] = (totalsBySchedule[sid] ?? 0) + tx.amountCents;
    }

    final forgotten = <ForgottenSubscription>[];
    for (final s in schedules) {
      if (!s.active || s.type != 'subscription') continue;
      final lastUsed = s.lastUsedAt ?? s.createdAt;
      final days = referenceNow.difference(lastUsed).inDays;
      if (days > thresholdDays) {
        forgotten.add(
          ForgottenSubscription(
            schedule: s,
            daysSinceLastUse: days,
            totalPaidCents: totalsBySchedule[s.id] ?? 0,
          ),
        );
      }
    }

    forgotten.sort((a, b) => b.daysSinceLastUse.compareTo(a.daysSinceLastUse));
    return forgotten;
  }
}
