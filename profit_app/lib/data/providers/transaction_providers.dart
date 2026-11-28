import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_keys.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import 'auth_providers.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((_) {
  return TransactionRepository.instance;
});

/// Mes seleccionado actualmente para el filtrado (por defecto el mes actual "YYYY-MM").
final selectedMonthProvider = StateProvider<String>((ref) {
  return DateKeys.currentMonthKey();
});

/// Stream de transacciones del mes seleccionado para el usuario logueado.
final currentMonthTransactionsProvider =
    StreamProvider<List<TransactionModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value([]);

  final monthKey = ref.watch(selectedMonthProvider);
  final repo = ref.read(transactionRepositoryProvider);
  return repo.watchTransactionsByMonth(user.uid, monthKey);
});

/// Resumen financiero del mes actual calculado a partir de las transacciones confirmadas.
class MonthlySummary {
  final int totalIncomeCents;
  final int totalExpenseCents;
  final int balanceCents;
  final Map<String, int> expensesByCategoryCents;

  const MonthlySummary({
    required this.totalIncomeCents,
    required this.totalExpenseCents,
    required this.balanceCents,
    required this.expensesByCategoryCents,
  });

  factory MonthlySummary.empty() => const MonthlySummary(
        totalIncomeCents: 0,
        totalExpenseCents: 0,
        balanceCents: 0,
        expensesByCategoryCents: {},
      );
}

final monthlySummaryProvider = Provider<MonthlySummary>((ref) {
  final txAsync = ref.watch(currentMonthTransactionsProvider);
  final transactions = txAsync.valueOrNull ?? [];

  int income = 0;
  int expense = 0;
  final byCat = <String, int>{};

  for (final tx in transactions) {
    if (tx.status != 'confirmed') continue;

    if (tx.type == 'income') {
      income += tx.amountCents;
    } else if (tx.type == 'expense') {
      expense += tx.amountCents;
      byCat[tx.categoryId] = (byCat[tx.categoryId] ?? 0) + tx.amountCents;
    }
  }

  return MonthlySummary(
    totalIncomeCents: income,
    totalExpenseCents: expense,
    balanceCents: income - expense,
    expensesByCategoryCents: byCat,
  );
});
