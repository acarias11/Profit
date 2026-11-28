import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/data/subscription_brands.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/life_hours.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/category_model.dart';
import '../../data/models/schedule_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/schedule_providers.dart';
import '../../data/providers/transaction_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final currency = profile?.baseCurrency ?? 'HNL';
    final summary = ref.watch(monthlySummaryProvider);
    final txAsync = ref.watch(currentMonthTransactionsProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final subsAsync = ref.watch(subscriptionsStreamProvider);
    ref.watch(dueSchedulesProcessorProvider);

    final categoriesMap = {
      for (final c in categoriesAsync.valueOrNull ?? <CategoryModel>[]) c.id: c,
    };

    final userName = profile?.displayName ?? 'Usuario';

    // Cálculo de Dinero Disponible por Día (T20)
    final now = DateTime.now();
    final endOfMonth = DateTime(now.year, now.month + 1, 0).day;
    final remainingDays = (endOfMonth - now.day) + 1;
    final effectiveRemainingDays = remainingDays > 0 ? remainingDays : 1;

    final netAvailable = summary.balanceCents > 0 ? summary.balanceCents : 0;
    final dailyCents = (netAvailable / effectiveRemainingDays).round();

    // Verificación de alerta ámbar de suscripción próxima (T19)
    ScheduleModel? upcomingSub;
    final todayKey = DateKeys.todayKey();
    for (final s in subsAsync.valueOrNull ?? <ScheduleModel>[]) {
      if (!s.active) continue;
      final diff = DateTime.parse(
        s.nextDateKey,
      ).difference(DateTime.parse(todayKey)).inDays;
      if (diff >= 0 && diff <= (s.reminderDaysBefore ?? 1)) {
        upcomingSub = s;
        break;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hola, $userName 👋',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Resumen del mes',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Perfil y ajustes',
            onPressed: () => context.push('/settings'),
            icon: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.surfaceAlt,
              backgroundImage: profile?.photoUrl == null
                  ? null
                  : NetworkImage(profile!.photoUrl!),
              child: profile?.photoUrl == null
                  ? Text(
                      userName.isEmpty
                          ? 'U'
                          : userName.substring(0, 1).toUpperCase(),
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dueSchedulesProcessorProvider);
          ref.invalidate(currentMonthTransactionsProvider);
          ref.invalidate(subscriptionsStreamProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Alerta ámbar de suscripción próxima (si aplica)
              if (upcomingSub != null) ...[
                _UpcomingSubscriptionAlert(
                  sub: upcomingSub,
                  currency: currency,
                  onTap: () => context.go('/subscriptions'),
                ),
                const SizedBox(height: 16),
              ],

              // Tarjeta Principal: Balance y Disponible
              _BalanceHeroCard(
                balanceCents: summary.balanceCents,
                incomeCents: summary.totalIncomeCents,
                expenseCents: summary.totalExpenseCents,
                dailyCents: dailyCents,
                remainingDays: effectiveRemainingDays,
                currency: currency,
                lifeHoursText: LifeHours.formatExpenseHours(
                  expenseCents: summary.totalExpenseCents,
                  monthlyIncomeCents: summary.totalIncomeCents,
                  workHoursPerWeek: profile?.workHoursPerWeek,
                ),
              ),

              const SizedBox(height: 24),

              // Gráfica de Dona por Categoría (si hay gastos)
              if (summary.totalExpenseCents > 0) ...[
                Text(
                  'Gastos por categoría',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _CategoryDonutCard(
                  summary: summary,
                  categoriesMap: categoriesMap,
                  currency: currency,
                ),
                const SizedBox(height: 24),
              ],

              // Transacciones Recientes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Movimientos recientes',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/expenses'),
                    child: Text(
                      'Ver todos',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.income,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              txAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return _EmptyTransactionsPrompt();
                  }

                  final recent = transactions.take(5).toList();
                  return Column(
                    children: recent.map((tx) {
                      final cat = categoriesMap[tx.categoryId];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _TransactionTile(
                          tx: tx,
                          category: cat,
                          currency: currency,
                          onTap: () => context.push(
                            '/add-transaction?type=${tx.type}',
                            extra: tx,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (e, _) =>
                    Center(child: Text('Error cargando movimientos: $e')),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingSubscriptionAlert extends StatelessWidget {
  const _UpcomingSubscriptionAlert({
    required this.sub,
    required this.currency,
    required this.onTap,
  });

  final ScheduleModel sub;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.warningBorder),
        ),
        child: Row(
          children: [
            SubscriptionBrandAvatar(
              name: sub.name,
              active: sub.active,
              size: 38,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${sub.name} cobra pronto',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Monto estimado: ${Money.format(sub.amountCents, currency)} (${sub.nextDateKey})',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              color: AppColors.warning,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  const _BalanceHeroCard({
    required this.balanceCents,
    required this.incomeCents,
    required this.expenseCents,
    required this.dailyCents,
    required this.remainingDays,
    required this.currency,
    this.lifeHoursText,
  });

  final int balanceCents;
  final int incomeCents;
  final int expenseCents;
  final int dailyCents;
  final int remainingDays;
  final String currency;
  final String? lifeHoursText;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      color: AppColors.surface,
      borderColor: AppColors.borderStrong,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'BALANCE NETO DEL MES',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  currency,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            Money.format(balanceCents, currency),
            style: GoogleFonts.inter(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: balanceCents >= 0 ? AppColors.income : AppColors.expense,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 12),

          // T20: Tarjeta Dinero disponible por día
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.income.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.income.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.calendarCheck2,
                  color: AppColors.income,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                      children: [
                        const TextSpan(text: 'Te quedan '),
                        TextSpan(
                          text: Money.format(dailyCents, currency),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.income,
                          ),
                        ),
                        TextSpan(text: ' por día (en $remainingDays días).'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (lifeHoursText != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.aiBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.ai.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.clock,
                    color: AppColors.ai,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tus gastos del mes: $lifeHoursText',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.income.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          LucideIcons.arrowUpRight,
                          color: AppColors.income,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ingresos',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            Money.format(incomeCents, currency),
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 32, color: AppColors.border),
                const SizedBox(width: 14),
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.expense.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          LucideIcons.arrowDownRight,
                          color: AppColors.expense,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gastos',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            Money.format(expenseCents, currency),
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDonutCard extends StatelessWidget {
  const _CategoryDonutCard({
    required this.summary,
    required this.categoriesMap,
    required this.currency,
  });

  final MonthlySummary summary;
  final Map<String, CategoryModel> categoriesMap;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final entries = summary.expensesByCategoryCents.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = summary.totalExpenseCents;

    final sections = entries.map((e) {
      final cat = categoriesMap[e.key];
      final color = _parseColor(cat?.colorHex ?? '#7C5CFF');
      final percent = (e.value / total) * 100;
      return PieChartSectionData(
        value: e.value.toDouble(),
        title: '${percent.round()}%',
        color: color,
        radius: 28,
        titleStyle: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          SizedBox(
            height: 140,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 40,
                sectionsSpace: 3,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...entries.take(3).map((e) {
            final cat = categoriesMap[e.key];
            final color = _parseColor(cat?.colorHex ?? '#7C5CFF');
            final percent = ((e.value / total) * 100).toStringAsFixed(1);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cat?.name ?? 'Otros',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '$percent% (${Money.format(e.value, currency)})',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return AppColors.ai;
    }
  }
}
class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({
    required this.tx,
    required this.category,
    required this.currency,
    this.onTap,
  });

  final TransactionModel tx;
  final CategoryModel? category;
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExpense = tx.type == 'expense';
    final sign = isExpense ? '-' : '+';
    final amountColor = isExpense ? AppColors.expense : AppColors.income;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.expense,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(LucideIcons.trash2, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        if (uid == null) return false;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
              isExpense ? '¿Eliminar gasto?' : '¿Eliminar ingreso?',
            ),
            content: const Text('Esta acción no se puede deshacer.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Eliminar',
                  style: TextStyle(color: AppColors.expense),
                ),
              ),
            ],
          ),
        );
        return confirmed ?? false;
      },
      onDismissed: (_) async {
        final repo = ref.read(transactionRepositoryProvider);
        final messenger = ScaffoldMessenger.of(context);
        try {
          await repo.deleteTransaction(uid!, tx.id);
        } catch (e) {
          ref.invalidate(currentMonthTransactionsProvider);
          messenger.showSnackBar(
            SnackBar(content: Text('No se pudo eliminar: $e')),
          );
        }
      },
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: amountColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isExpense
                      ? LucideIcons.arrowDownRight
                      : LucideIcons.arrowUpRight,
                  color: amountColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category?.name ?? (isExpense ? 'Gasto' : 'Ingreso'),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      tx.note ?? tx.dateKey,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$sign ${Money.format(tx.amountCents, currency)}',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _EmptyTransactionsPrompt extends StatelessWidget {
  const _EmptyTransactionsPrompt();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            const Icon(
              LucideIcons.receipt,
              size: 40,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              'Aún no hay movimientos este mes',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Usa el botón central "+" para agregar tu primer gasto o ingreso.',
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
}