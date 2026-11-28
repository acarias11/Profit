import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/schedule_processor.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/subscription_detector.dart';
import '../models/schedule_model.dart';
import '../models/transaction_model.dart';
import '../repositories/schedule_repository.dart';
import 'auth_providers.dart';
import 'transaction_providers.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>((_) {
  return ScheduleRepository.instance;
});

/// Stream de todas las suscripciones del usuario.
final subscriptionsStreamProvider = StreamProvider<List<ScheduleModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.read(scheduleRepositoryProvider).watchSubscriptions(user.uid);
});

/// Stream de ingresos programados activos (ej. salario quincenal).
final activeIncomeSchedulesProvider = StreamProvider<List<ScheduleModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.read(scheduleRepositoryProvider).watchIncomeSchedules(user.uid);
});

/// Resumen de suscripciones activas: total mensual y total anual proyectado.
class SubscriptionsSummary {
  final int monthlyTotalCents;
  final int yearlyTotalCents;
  final int activeCount;
  final ScheduleModel? nextDue;

  const SubscriptionsSummary({
    required this.monthlyTotalCents,
    required this.yearlyTotalCents,
    required this.activeCount,
    this.nextDue,
  });

  factory SubscriptionsSummary.empty() => const SubscriptionsSummary(
        monthlyTotalCents: 0,
        yearlyTotalCents: 0,
        activeCount: 0,
      );
}

final subscriptionsSummaryProvider = Provider<SubscriptionsSummary>((ref) {
  final subsAsync = ref.watch(subscriptionsStreamProvider);
  final subs = (subsAsync.valueOrNull ?? []).where((s) => s.active).toList();

  int monthlyTotal = 0;
  for (final s in subs) {
    if (s.rule.type == 'weekly') {
      monthlyTotal += (s.amountCents * 4.33).round();
    } else if (s.rule.type == 'biweekly') {
      monthlyTotal += (s.amountCents * 2.16).round();
    } else {
      monthlyTotal += s.amountCents;
    }
  }

  // Próximo cobro más cercano
  final sorted = [...subs]..sort((a, b) => a.nextDateKey.compareTo(b.nextDateKey));
  final nextDue = sorted.isNotEmpty ? sorted.first : null;

  return SubscriptionsSummary(
    monthlyTotalCents: monthlyTotal,
    yearlyTotalCents: monthlyTotal * 12,
    activeCount: subs.length,
    nextDue: nextDue,
  );
});

/// Información para el cálculo de "Dinero disponible por día":
/// (balance actual - suscripciones a vencer antes del pago) / días hasta el próximo pago
class DailyAvailableSummary {
  final int dailyAmountCents;
  final int daysUntilPayday;
  final String nextPaydayKey;
  final int committedExpensesCents;

  const DailyAvailableSummary({
    required this.dailyAmountCents,
    required this.daysUntilPayday,
    required this.nextPaydayKey,
    required this.committedExpensesCents,
  });
}

final dailyAvailableProvider = Provider<DailyAvailableSummary?>((ref) {
  final incomesAsync = ref.watch(activeIncomeSchedulesProvider);
  final incomes = incomesAsync.valueOrNull ?? [];
  if (incomes.isEmpty) return null;

  final primaryIncome = incomes.first;
  final nextPayday = primaryIncome.nextDateKey;
  final today = DateKeys.todayKey();

  final todayDt = DateTime.parse(today);
  final nextPaydayDt = DateTime.parse(nextPayday);
  final daysDiff = nextPaydayDt.difference(todayDt).inDays;
  final daysUntilPayday = daysDiff > 0 ? daysDiff : 1;

  // Suscripciones que caen antes o en la fecha de pago
  final subsAsync = ref.watch(subscriptionsStreamProvider);
  final activeSubs = (subsAsync.valueOrNull ?? []).where((s) => s.active);

  int committedCents = 0;
  for (final sub in activeSubs) {
    if (sub.nextDateKey.compareTo(nextPayday) <= 0) {
      committedCents += sub.amountCents;
    }
  }

  // Dinero actual disponible (usando el balance del mes o un cálculo razonable)
  return DailyAvailableSummary(
    dailyAmountCents: 0, // Se complementará en la UI combinando con el balance actual
    daysUntilPayday: daysUntilPayday,
    nextPaydayKey: nextPayday,
    committedExpensesCents: committedCents,
  );
});

/// Transacciones vinculadas a alguna programación/suscripción (para total acumulado T28).
final scheduledTransactionsStreamProvider =
    StreamProvider<List<TransactionModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref
      .read(transactionRepositoryProvider)
      .watchScheduledTransactions(user.uid);
});

/// Suscripciones activas sin uso registrado por >45 días (T28).
final forgottenSubscriptionsProvider =
    Provider<List<ForgottenSubscription>>((ref) {
  final subs = ref.watch(subscriptionsStreamProvider).valueOrNull ?? [];
  final txs = ref.watch(scheduledTransactionsStreamProvider).valueOrNull ?? [];
  return SubscriptionDetector.detectForgotten(subs, txs);
});

/// Procesa automáticamente las suscripciones e ingresos vencidos al iniciar sesión o refrescar.
final dueSchedulesProcessorProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return 0;
  return ScheduleProcessor.processDueSchedules(user.uid);
});
