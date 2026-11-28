import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_keys.dart';
import '../models/budget_envelope.dart';
import '../models/savings_goal.dart';
import '../models/transaction_model.dart';
import '../repositories/savings_repository.dart';
import 'auth_providers.dart';
import 'transaction_providers.dart';

final savingsRepositoryProvider = Provider<SavingsRepository>(
  (_) => SavingsRepository.instance,
);

final savingsGoalsProvider = StreamProvider<List<SavingsGoal>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.read(savingsRepositoryProvider).watchGoals(user.uid);
});

final currentEnvelopeMonthProvider = StateProvider<String>(
  (_) => DateKeys.currentMonthKey(),
);

final currentMonthEnvelopesProvider = StreamProvider<List<BudgetEnvelope>>((
  ref,
) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  final monthKey = ref.watch(currentEnvelopeMonthProvider);
  return ref.read(savingsRepositoryProvider).watchEnvelopes(user.uid, monthKey);
});

final savingsMonthTransactionsProvider = StreamProvider<List<TransactionModel>>(
  (ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return Stream.value([]);
    return ref
        .read(transactionRepositoryProvider)
        .watchTransactionsByMonth(user.uid, DateKeys.currentMonthKey());
  },
);
