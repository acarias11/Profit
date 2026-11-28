import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/repositories/user_repository.dart';

// ─── Estado del onboarding ───────────────────────────────────────────────────

class OnboardingState {
  final int page;
  final String currency;       // 'HNL' | 'USD'
  final String paymentMode;    // 'biweekly' | 'monthly' | 'custom'
  final List<int> paymentDays; // días del mes
  final bool notificationsEnabled;
  final bool isSubmitting;

  const OnboardingState({
    this.page = 0,
    this.currency = 'HNL',
    this.paymentMode = 'biweekly',
    this.paymentDays = const [15, 30],
    this.notificationsEnabled = true,
    this.isSubmitting = false,
  });

  OnboardingState copyWith({
    int? page,
    String? currency,
    String? paymentMode,
    List<int>? paymentDays,
    bool? notificationsEnabled,
    bool? isSubmitting,
  }) =>
      OnboardingState(
        page: page ?? this.page,
        currency: currency ?? this.currency,
        paymentMode: paymentMode ?? this.paymentMode,
        paymentDays: paymentDays ?? this.paymentDays,
        notificationsEnabled:
            notificationsEnabled ?? this.notificationsEnabled,
        isSubmitting: isSubmitting ?? this.isSubmitting,
      );
}

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(const OnboardingState());

  void nextPage() => state = state.copyWith(page: state.page + 1);
  void prevPage() => state = state.copyWith(page: state.page - 1);
  void setCurrency(String c) => state = state.copyWith(currency: c);
  void setPaymentMode(String m) =>
      state = state.copyWith(paymentMode: m);
  void setNotifications(bool v) =>
      state = state.copyWith(notificationsEnabled: v);
  void setSubmitting(bool v) =>
      state = state.copyWith(isSubmitting: v);
}

final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingState>(
  (_) => OnboardingNotifier(),
);

// ─── Página ──────────────────────────────────────────────────────────────────

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);

    final pages = [
      _CurrencyStep(state: state, notifier: notifier),
      _PaymentStep(state: state, notifier: notifier),
      _NotificationsStep(state: state, notifier: notifier),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Row(
                children: List.generate(3, (i) {
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 3,
                      margin:
                          EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: i <= state.page
                            ? AppColors.income
                            : AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Contenido de la página actual
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.1, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(state.page),
                  child: pages[state.page],
                ),
              ),
            ),

            // Botones de navegación
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Row(
                children: [
                  if (state.page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: notifier.prevPage,
                        child: const Text('Atrás'),
                      ),
                    ),
                  if (state.page > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: state.isSubmitting
                          ? null
                          : (state.page < 2
                              ? notifier.nextPage
                              : () => _finish(context, ref)),
                      child: state.isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.background,
                              ),
                            )
                          : Text(state.page < 2 ? 'Siguiente' : 'Comenzar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).valueOrNull;
    final state = ref.read(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);

    if (user == null) {
      context.go('/auth');
      return;
    }

    notifier.setSubmitting(true);
    try {
      await UserRepository.instance.markOnboardingDone(
        user.uid,
        currency: state.currency,
      );
      if (context.mounted) {
        context.go('/home');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.expense,
            content: Text('Error al finalizar configuración: $e'),
          ),
        );
      }
    } finally {
      notifier.setSubmitting(false);
    }
  }
}

// ─── Step 1: Moneda ──────────────────────────────────────────────────────────

class _CurrencyStep extends StatelessWidget {
  const _CurrencyStep(
      {required this.state, required this.notifier});
  final OnboardingState state;
  final OnboardingNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _StepIcon(icon: Icons.attach_money_rounded, color: AppColors.income),
          const SizedBox(height: 28),
          Text('¿Con qué moneda\ntrabajás?',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.2,
              )),
          const SizedBox(height: 10),
          Text(
            'La podés cambiar después en Ajustes.',
            style: GoogleFonts.inter(
                color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 40),
          _CurrencyOption(
            label: 'Lempiras',
            sublabel: 'HNL — L',
            selected: state.currency == 'HNL',
            onTap: () => notifier.setCurrency('HNL'),
          ),
          const SizedBox(height: 12),
          _CurrencyOption(
            label: 'Dólares',
            sublabel: 'USD — \$',
            selected: state.currency == 'USD',
            onTap: () => notifier.setCurrency('USD'),
          ),
        ],
      ),
    );
  }
}

class _CurrencyOption extends StatelessWidget {
  const _CurrencyOption({
    required this.label,
    required this.sublabel,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String sublabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color:
              selected ? AppColors.income.withOpacity(0.1) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.income : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.inter(
                        color: selected
                            ? AppColors.textPrimary
                            : AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      )),
                  Text(sublabel,
                      style: GoogleFonts.inter(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      )),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.income : Colors.transparent,
                border: Border.all(
                  color:
                      selected ? AppColors.income : AppColors.borderStrong,
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check,
                      color: AppColors.background, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Forma de pago ───────────────────────────────────────────────────

class _PaymentStep extends StatelessWidget {
  const _PaymentStep(
      {required this.state, required this.notifier});
  final OnboardingState state;
  final OnboardingNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final options = [
      _PayOption('biweekly', 'Quincenal', 'Días 15 y 30 de cada mes',
          Icons.calendar_month_outlined),
      _PayOption('monthly', 'Mensual', 'Un día fijo al mes',
          Icons.event_outlined),
      _PayOption('custom', 'Personalizado', 'Días específicos',
          Icons.tune_outlined),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _StepIcon(
              icon: Icons.payments_outlined, color: AppColors.income),
          const SizedBox(height: 28),
          Text('¿Cómo te pagan?',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 10),
          Text(
            'Lo usamos para calcular tu dinero disponible por día.',
            style: GoogleFonts.inter(
                color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 32),
          ...options.map((opt) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PaymentOption(
                  option: opt,
                  selected: state.paymentMode == opt.key,
                  onTap: () => notifier.setPaymentMode(opt.key),
                ),
              )),
        ],
      ),
    );
  }
}

class _PayOption {
  final String key;
  final String label;
  final String sublabel;
  final IconData icon;
  const _PayOption(this.key, this.label, this.sublabel, this.icon);
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption(
      {required this.option, required this.selected, required this.onTap});
  final _PayOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              selected ? AppColors.income.withOpacity(0.1) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.income : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.income.withOpacity(0.15)
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(option.icon,
                  color: selected ? AppColors.income : AppColors.textMuted,
                  size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label,
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      )),
                  Text(option.sublabel,
                      style: GoogleFonts.inter(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      )),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.income, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─── Step 3: Notificaciones ──────────────────────────────────────────────────

class _NotificationsStep extends StatelessWidget {
  const _NotificationsStep(
      {required this.state, required this.notifier});
  final OnboardingState state;
  final OnboardingNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _StepIcon(
              icon: Icons.notifications_outlined, color: AppColors.warning),
          const SizedBox(height: 28),
          Text('¿Querés recordatorios?',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.2,
              )),
          const SizedBox(height: 10),
          Text(
            'Te avisamos antes de que te cobren una suscripción para que no te agarre desprevenido.',
            style: GoogleFonts.inter(
                color: AppColors.textMuted, fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 40),

          // Toggle card
          GestureDetector(
            onTap: () =>
                notifier.setNotifications(!state.notificationsEnabled),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: state.notificationsEnabled
                    ? AppColors.warning.withOpacity(0.1)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: state.notificationsEnabled
                      ? AppColors.warning.withOpacity(0.4)
                      : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    state.notificationsEnabled
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: state.notificationsEnabled
                        ? AppColors.warning
                        : AppColors.textMuted,
                    size: 28,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      state.notificationsEnabled
                          ? 'Notificaciones activadas'
                          : 'Notificaciones desactivadas',
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch(
                    value: state.notificationsEnabled,
                    onChanged: notifier.setNotifications,
                    activeColor: AppColors.warning,
                    activeTrackColor: AppColors.warning.withOpacity(0.3),
                    inactiveThumbColor: AppColors.textMuted,
                    inactiveTrackColor: AppColors.borderStrong,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline,
                    color: AppColors.textMuted, size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Solo te enviamos notificaciones de tus propias suscripciones. Sin spam.',
                    style: GoogleFonts.inter(
                        color: AppColors.textMuted, fontSize: 12, height: 1.4),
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

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _StepIcon extends StatelessWidget {
  const _StepIcon({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Icon(icon, color: color, size: 28),
    );
  }
}
