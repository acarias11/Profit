import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/life_hours.dart';
import '../../core/utils/money.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/transaction_providers.dart';

class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends ConsumerState<ExpensesPage> {
  String _typeFilter = 'all'; // "all", "expense", "income"
  String? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final currency = profile?.baseCurrency ?? 'HNL';
    final txAsync = ref.watch(currentMonthTransactionsProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    final categories = categoriesAsync.valueOrNull ?? [];
    final categoriesMap = {for (final c in categories) c.id: c};
    final summary = ref.watch(monthlySummaryProvider);
    final workHoursPerWeek = profile?.workHoursPerWeek;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Historial de Movimientos',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Filtros de Tipo (Todos, Gastos, Ingresos)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Todos',
                  isSelected: _typeFilter == 'all',
                  onTap: () => setState(() => _typeFilter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Gastos',
                  isSelected: _typeFilter == 'expense',
                  onTap: () => setState(() => _typeFilter = 'expense'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Ingresos',
                  isSelected: _typeFilter == 'income',
                  onTap: () => setState(() => _typeFilter = 'income'),
                ),
              ],
            ),
          ),

          // Lista de transacciones
          Expanded(
            child: txAsync.when(
              data: (transactions) {
                var filtered = transactions;
                if (_typeFilter != 'all') {
                  filtered = filtered
                      .where((t) => t.type == _typeFilter)
                      .toList();
                }
                if (_categoryFilter != null) {
                  filtered = filtered
                      .where((t) => t.categoryId == _categoryFilter)
                      .toList();
                }

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            LucideIcons.inbox,
                            size: 48,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No hay transacciones en este filtro',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Registra tus gastos o ingresos para verlos aquí reflejados.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Agrupamos por fecha
                final grouped = <String, List<TransactionModel>>{};
                for (final tx in filtered) {
                  grouped.putIfAbsent(tx.dateKey, () => []).add(tx);
                }

                final dates = grouped.keys.toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  itemCount: dates.length,
                  itemBuilder: (context, index) {
                    final dateKey = dates[index];
                    final dayTxs = grouped[dateKey]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 8),
                          child: Text(
                            dateKey,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        ...dayTxs.map((tx) {
                          final cat = categoriesMap[tx.categoryId];
                          return Dismissible(
                            key: Key(tx.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.expense,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                LucideIcons.trash2,
                                color: Colors.white,
                              ),
                            ),
                            confirmDismiss: (direction) async {
                              return await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: AppColors.surface,
                                  title: const Text('¿Eliminar transacción?'),
                                  content: const Text(
                                    'Esta acción no se puede deshacer.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text(
                                        'Eliminar',
                                        style: TextStyle(
                                          color: AppColors.expense,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            onDismissed: (_) {
                              final user = ref
                                  .read(authStateProvider)
                                  .valueOrNull;
                              if (user != null) {
                                ref
                                    .read(transactionRepositoryProvider)
                                    .deleteTransaction(user.uid, tx.id);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _HistoryTile(
                                tx: tx,
                                category: cat,
                                currency: currency,
                                lifeHoursText: tx.type == 'expense'
                                    ? LifeHours.formatExpenseHours(
                                        expenseCents: tx.amountCents,
                                        monthlyIncomeCents:
                                            summary.totalIncomeCents,
                                        workHoursPerWeek: workHoursPerWeek,
                                      )
                                    : null,
                                onTap: () => _showTxDetail(
                                  context,
                                  tx,
                                  cat,
                                  currency,
                                  tx.type == 'expense'
                                      ? LifeHours.formatExpenseHours(
                                          expenseCents: tx.amountCents,
                                          monthlyIncomeCents:
                                              summary.totalIncomeCents,
                                          workHoursPerWeek: workHoursPerWeek,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  void _showTxDetail(
    BuildContext context,
    TransactionModel tx,
    CategoryModel? category,
    String currency,
    String? lifeHoursText,
  ) {
    final isExpense = tx.type == 'expense';
    final amountColor = isExpense ? AppColors.expense : AppColors.income;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category?.name ?? (isExpense ? 'Gasto' : 'Ingreso'),
                style: GoogleFonts.inter(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${isExpense ? "-" : "+"} ${Money.format(tx.amountCents, currency)}',
                style: GoogleFonts.inter(
                  color: amountColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (lifeHoursText != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.aiBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.clock,
                        size: 14,
                        color: AppColors.ai,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        lifeHoursText,
                        style: GoogleFonts.inter(
                          color: AppColors.ai,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'Fecha: ${tx.dateKey} • Origen: ${tx.source}',
                style: GoogleFonts.inter(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
              if (tx.note != null && tx.note!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  tx.note!,
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/add-transaction?type=${tx.type}', extra: tx);
                  },
                  icon: const Icon(LucideIcons.pencil, size: 16),
                  label: const Text('Editar movimiento'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.income.withValues(alpha: 0.15)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.income : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.income : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.tx,
    required this.category,
    required this.currency,
    this.lifeHoursText,
    this.onTap,
  });

  final TransactionModel tx;
  final CategoryModel? category;
  final String currency;
  final String? lifeHoursText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isExpense = tx.type == 'expense';
    final sign = isExpense ? '-' : '+';
    final amountColor = isExpense ? AppColors.expense : AppColors.income;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: amountColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isExpense ? LucideIcons.arrowDownRight : LucideIcons.arrowUpRight,
                color: amountColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category?.name ?? (isExpense ? 'Gasto' : 'Ingreso'),
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (tx.note != null && tx.note!.isNotEmpty)
                    Text(
                      tx.note!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  if (lifeHoursText != null)
                    Text(
                      lifeHoursText!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ai,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '$sign ${Money.format(tx.amountCents, currency)}',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
