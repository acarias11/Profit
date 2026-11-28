import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/data/subscription_brands.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/money.dart';
import '../../core/utils/subscription_detector.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/schedule_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/schedule_providers.dart';

class SubscriptionsPage extends ConsumerWidget {
  const SubscriptionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final currency = profile?.baseCurrency ?? 'HNL';
    final summary = ref.watch(subscriptionsSummaryProvider);
    final subsAsync = ref.watch(subscriptionsStreamProvider);
    final forgotten = ref.watch(forgottenSubscriptionsProvider);
    ref.watch(dueSchedulesProcessorProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Suscripciones',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus, color: AppColors.income),
            tooltip: 'Nueva suscripción',
            onPressed: () => context.push('/add-subscription'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dueSchedulesProcessorProvider);
          ref.invalidate(subscriptionsStreamProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tarjeta Resumen: Totales Mensual y Anual
              _SubscriptionsSummaryCard(
                monthlyCents: summary.monthlyTotalCents,
                yearlyCents: summary.yearlyTotalCents,
                currency: currency,
                activeCount: summary.activeCount,
              ),

              if (forgotten.isNotEmpty) ...[
                const SizedBox(height: 20),
                ...forgotten.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ForgottenSubscriptionCard(
                      item: item,
                      currency: currency,
                      onMarkUsed: () {
                        final user = ref.read(authStateProvider).valueOrNull;
                        if (user != null) {
                          ref
                              .read(scheduleRepositoryProvider)
                              .markUsed(user.uid, item.schedule.id);
                        }
                      },
                      onPause: () {
                        final user = ref.read(authStateProvider).valueOrNull;
                        if (user != null) {
                          ref
                              .read(scheduleRepositoryProvider)
                              .setActive(user.uid, item.schedule.id, false);
                        }
                      },
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              Text(
                'Tus pagos fijos y renovaciones',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              subsAsync.when(
                data: (subs) {
                  if (subs.isEmpty) {
                    return _EmptySubscriptionsPrompt();
                  }

                  return Column(
                    children: subs.map((sub) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _SubscriptionTile(
                          sub: sub,
                          currency: currency,
                          onMarkUsed: () {
                            final user = ref.read(authStateProvider).valueOrNull;
                            if (user != null) {
                              ref
                                  .read(scheduleRepositoryProvider)
                                  .markUsed(user.uid, sub.id);
                            }
                          },
                          onToggleActive: (active) {
                            final user = ref.read(authStateProvider).valueOrNull;
                            if (user != null) {
                              ref.read(scheduleRepositoryProvider).setActive(
                                    user.uid,
                                    sub.id,
                                    active,
                                  );
                            }
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubscriptionsSummaryCard extends StatelessWidget {
  const _SubscriptionsSummaryCard({
    required this.monthlyCents,
    required this.yearlyCents,
    required this.currency,
    required this.activeCount,
  });

  final int monthlyCents;
  final int yearlyCents;
  final String currency;
  final int activeCount;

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
                'COMPROMISO MENSUAL',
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
                  color: AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$activeCount activas',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            Money.format(monthlyCents, currency),
            style: GoogleFonts.inter(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Proyección de ${Money.format(yearlyCents, currency)} al año',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgottenSubscriptionCard extends StatelessWidget {
  const _ForgottenSubscriptionCard({
    required this.item,
    required this.currency,
    required this.onMarkUsed,
    required this.onPause,
  });

  final ForgottenSubscription item;
  final String currency;
  final VoidCallback onMarkUsed;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.aiBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ai.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.ai.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.ghost,
                  color: AppColors.ai,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '¿Sigues usando ${item.schedule.name}?',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Llevas ${item.daysSinceLastUse} días sin marcarla como usada. Total pagado acumulado: ${Money.format(item.totalPaidCents, currency)}.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onMarkUsed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(
                      color: AppColors.ai.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('La usé'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onPause,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ai,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Pausar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  const _SubscriptionTile({
    required this.sub,
    required this.currency,
    required this.onToggleActive,
    required this.onMarkUsed,
  });

  final ScheduleModel sub;
  final String currency;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onMarkUsed;

  @override
  Widget build(BuildContext context) {
    final today = DateKeys.todayKey();
    final todayDt = DateTime.parse(today);
    final nextDt = DateTime.parse(sub.nextDateKey);
    final daysRemaining = nextDt.difference(todayDt).inDays;

    final String dueLabel;
    final Color dueColor;

    if (daysRemaining == 0) {
      dueLabel = 'Cobra hoy';
      dueColor = AppColors.expense;
    } else if (daysRemaining == 1) {
      dueLabel = 'Cobra mañana';
      dueColor = AppColors.warning;
    } else if (daysRemaining < 0) {
      dueLabel = 'Vencido';
      dueColor = AppColors.expense;
    } else {
      dueLabel = 'En $daysRemaining días (${sub.nextDateKey})';
      dueColor = AppColors.textMuted;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: sub.active ? AppColors.border : AppColors.border.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          SubscriptionBrandAvatar(
            name: sub.name,
            active: sub.active,
            size: 44,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.name,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: sub.active ? AppColors.textPrimary : AppColors.textMuted,
                  ),
                ),
                Text(
                  dueLabel,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: sub.active ? dueColor : AppColors.textMuted,
                    fontWeight: daysRemaining <= 1 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (sub.active) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onMarkUsed,
                    child: Text(
                      'Marcar "La usé"',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ai,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.format(sub.amountCents, currency),
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: sub.active ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 24,
                child: Switch(
                  value: sub.active,
                  onChanged: onToggleActive,
                  activeThumbColor: AppColors.income,
                  activeTrackColor: AppColors.income.withValues(alpha: 0.3),
                  inactiveThumbColor: AppColors.textMuted,
                  inactiveTrackColor: AppColors.borderStrong,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptySubscriptionsPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          children: [
            const Icon(LucideIcons.repeat, size: 44, color: AppColors.textMuted),
            const SizedBox(height: 14),
            Text(
              'No tienes suscripciones registradas',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Agrega Netflix, Spotify, Internet o tus servicios fijos para prever cobros antes de que ocurran.',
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
