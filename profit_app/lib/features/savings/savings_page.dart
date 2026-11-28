import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/liquid_tank.dart';
import '../../data/models/budget_envelope.dart';
import '../../data/models/category_model.dart';
import '../../data/models/savings_goal.dart';
import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/savings_providers.dart';

class SavingsPage extends ConsumerWidget {
  const SavingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    final currency =
        ref.watch(userProfileProvider).valueOrNull?.baseCurrency ?? 'HNL';
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final envelopesAsync = ref.watch(currentMonthEnvelopesProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final transactionsAsync = ref.watch(savingsMonthTransactionsProvider);
    final goals = goalsAsync.valueOrNull ?? const <SavingsGoal>[];
    final envelopes = envelopesAsync.valueOrNull ?? const <BudgetEnvelope>[];
    final categories = categoriesAsync.valueOrNull ?? const <CategoryModel>[];
    final categoryById = {
      for (final category in categories) category.id: category,
    };
    final transactions =
        transactionsAsync.valueOrNull ?? const <TransactionModel>[];
    final spentByCategory = <String, int>{};
    for (final transaction in transactions) {
      if (transaction.type == 'expense' && transaction.status == 'confirmed') {
        spentByCategory.update(
          transaction.categoryId,
          (amount) => amount + transaction.amountCents,
          ifAbsent: () => transaction.amountCents,
        );
      }
    }

    final primaryGoals = goals.where((goal) => goal.isPrimary).toList();
    final primaryGoal = primaryGoals.isEmpty ? null : primaryGoals.first;
    final otherGoals = goals
        .where((goal) => goal.id != primaryGoal?.id)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Ahorro',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _SectionHeading(
            title: 'Meta principal',
            action: TextButton.icon(
              onPressed: uid == null
                  ? null
                  : () => _showGoalDialog(
                      context,
                      ref,
                      uid,
                      currency,
                      null,
                      makePrimary: primaryGoal == null,
                    ),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Nueva meta'),
            ),
          ),
          if (goalsAsync.hasError)
            _LoadError(
              message: 'No se pudieron cargar las metas: ${goalsAsync.error}',
            )
          else if (goalsAsync.isLoading && goals.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (primaryGoal == null)
            AppCard(
              child: Column(
                children: [
                  const Icon(
                    LucideIcons.target,
                    size: 40,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Crea una meta para empezar a ahorrar.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: uid == null
                        ? null
                        : () => _showGoalDialog(
                            context,
                            ref,
                            uid,
                            currency,
                            null,
                            makePrimary: true,
                          ),
                    child: const Text('Crear meta principal'),
                  ),
                ],
              ),
            )
          else
            _PrimaryGoalCard(
              goal: primaryGoal,
              onEdit: uid == null
                  ? null
                  : () => _showGoalDialog(
                      context,
                      ref,
                      uid,
                      currency,
                      primaryGoal,
                    ),
              onContribute: uid == null
                  ? null
                  : () => _showContributionDialog(
                      context,
                      ref,
                      uid,
                      primaryGoal,
                      withdrawal: false,
                    ),
              onWithdraw: uid == null || primaryGoal.savedCents <= 0
                  ? null
                  : () => _showContributionDialog(
                      context,
                      ref,
                      uid,
                      primaryGoal,
                      withdrawal: true,
                    ),
              onArchive: uid == null
                  ? null
                  : () => _archiveGoal(context, ref, uid, primaryGoal),
            ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Otras metas',
            action: IconButton(
              tooltip: 'Agregar meta',
              onPressed: uid == null
                  ? null
                  : () => _showGoalDialog(
                      context,
                      ref,
                      uid,
                      currency,
                      null,
                      makePrimary: primaryGoal == null && otherGoals.isEmpty,
                    ),
              icon: const Icon(LucideIcons.plus, color: AppColors.income),
            ),
          ),
          if (otherGoals.isEmpty)
            Text(
              'Tus otras metas aparecerán aquí.',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            )
          else
            ...otherGoals.map(
              (goal) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OtherGoalCard(
                  goal: goal,
                  onEdit: uid == null
                      ? null
                      : () =>
                            _showGoalDialog(context, ref, uid, currency, goal),
                  onContribute: uid == null
                      ? null
                      : () => _showContributionDialog(
                          context,
                          ref,
                          uid,
                          goal,
                          withdrawal: false,
                        ),
                  onWithdraw: uid == null || goal.savedCents <= 0
                      ? null
                      : () => _showContributionDialog(
                          context,
                          ref,
                          uid,
                          goal,
                          withdrawal: true,
                        ),
                  onArchive: uid == null
                      ? null
                      : () => _archiveGoal(context, ref, uid, goal),
                ),
              ),
            ),
          const SizedBox(height: 22),
          _SectionHeading(
            title: 'Límites para gastos de este mes',
            action: IconButton(
              tooltip: 'Agregar sobre',
              onPressed: uid == null
                  ? null
                  : () => _showEnvelopeDialog(
                      context,
                      ref,
                      uid,
                      currency,
                      categories
                          .where((category) => category.type != 'income')
                          .toList(),
                      null,
                    ),
              icon: const Icon(LucideIcons.plus, color: AppColors.income),
            ),
          ),
          if (envelopesAsync.hasError)
            _LoadError(
              message:
                  'No se pudieron cargar los sobres: ${envelopesAsync.error}',
            )
          else if (envelopesAsync.isLoading && envelopes.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (envelopes.isEmpty)
            Text(
              'Define un límite mensual por categoría para controlar tus gastos.',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            )
          else
            ...envelopes.map((envelope) {
              final category = categoryById[envelope.categoryId];
              final spent = spentByCategory[envelope.categoryId] ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EnvelopeCard(
                  envelope: envelope,
                  categoryName: category?.name ?? 'Categoría',
                  spentCents: spent,
                  onEdit: uid == null
                      ? null
                      : () => _showEnvelopeDialog(
                          context,
                          ref,
                          uid,
                          currency,
                          categories
                              .where((category) => category.type != 'income')
                              .toList(),
                          envelope,
                        ),
                  onDelete: uid == null
                      ? null
                      : () => _deleteEnvelope(context, ref, uid, envelope),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _PrimaryGoalCard extends StatelessWidget {
  const _PrimaryGoalCard({
    required this.goal,
    required this.onEdit,
    required this.onContribute,
    required this.onWithdraw,
    required this.onArchive,
  });

  final SavingsGoal goal;
  final VoidCallback? onEdit;
  final VoidCallback? onContribute;
  final VoidCallback? onWithdraw;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final plan = savingsPlanFor(goal, DateTime.now());
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.name,
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') onEdit?.call();
                  if (value == 'archive') onArchive?.call();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(value: 'archive', child: Text('Archivar')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          LiquidTank(progress: goal.progress),
          const SizedBox(height: 8),
          Text(
            '${Money.format(goal.savedCents, goal.currency)} de ${Money.format(goal.targetCents, goal.currency)}',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (plan != null) ...[
            const SizedBox(height: 18),
            AppInnerCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.calendarDays,
                    color: AppColors.income,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Para el ${goal.deadlineKey}, aparta ${Money.format(plan.weeklyCents, goal.currency)} por semana',
                          style: GoogleFonts.inter(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          plan.status,
                          style: GoogleFonts.inter(
                            color: plan.status == 'Atrasado'
                                ? AppColors.warning
                                : AppColors.income,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onContribute,
                icon: const Icon(LucideIcons.plus, size: 17),
                label: const Text('Aportar'),
              ),
              OutlinedButton.icon(
                onPressed: onWithdraw,
                icon: const Icon(LucideIcons.minus, size: 17),
                label: const Text('Retirar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OtherGoalCard extends StatelessWidget {
  const _OtherGoalCard({
    required this.goal,
    required this.onEdit,
    required this.onContribute,
    required this.onWithdraw,
    required this.onArchive,
  });

  final SavingsGoal goal;
  final VoidCallback? onEdit;
  final VoidCallback? onContribute;
  final VoidCallback? onWithdraw;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.name,
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Aportar',
                visualDensity: VisualDensity.compact,
                onPressed: onContribute,
                icon: const Icon(LucideIcons.plus, size: 18),
              ),
              IconButton(
                tooltip: 'Retirar',
                visualDensity: VisualDensity.compact,
                onPressed: onWithdraw,
                icon: const Icon(LucideIcons.minus, size: 18),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') onEdit?.call();
                  if (value == 'archive') onArchive?.call();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(value: 'archive', child: Text('Archivar')),
                ],
              ),
            ],
          ),
          LinearProgressIndicator(
            value: goal.progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: AppColors.borderStrong,
            color: AppColors.income,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  Money.format(goal.savedCents, goal.currency),
                  style: GoogleFonts.inter(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                Money.format(goal.targetCents, goal.currency),
                style: GoogleFonts.inter(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EnvelopeCard extends StatelessWidget {
  const _EnvelopeCard({
    required this.envelope,
    required this.categoryName,
    required this.spentCents,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetEnvelope envelope;
  final String categoryName;
  final int spentCents;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final fraction = envelope.limitCents <= 0
        ? 0.0
        : (spentCents / envelope.limitCents).clamp(0.0, 1.0).toDouble();
    final exceeded = spentCents >= envelope.limitCents;
    final warning = spentCents >= (envelope.limitCents * 0.8).ceil();
    final remaining = (envelope.limitCents - spentCents).clamp(
      0,
      envelope.limitCents,
    );

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              categoryName,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              LiquidTank(
                progress: 1 - fraction,
                size: 68,
                waterColor: exceeded
                    ? AppColors.expense
                    : warning
                    ? AppColors.warning
                    : AppColors.income,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Money.format(spentCents, envelope.currency)} de ${Money.format(envelope.limitCents, envelope.currency)}',
                      style: GoogleFonts.inter(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      exceeded
                          ? 'Límite superado'
                          : warning
                          ? 'Límite alcanzado al 80 %'
                          : 'Quedan ${Money.format(remaining, envelope.currency)}',
                      style: GoogleFonts.inter(
                        color: exceeded
                            ? AppColors.expense
                            : warning
                            ? AppColors.warning
                            : AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: warning ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar sobre',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(LucideIcons.pencil, size: 17),
              ),
              IconButton(
                tooltip: 'Eliminar sobre',
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(LucideIcons.trash2, size: 17),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          action,
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: GoogleFonts.inter(color: AppColors.expense, fontSize: 13),
  );
}

Future<void> _showGoalDialog(
  BuildContext context,
  WidgetRef ref,
  String uid,
  String currency,
  SavingsGoal? goal, {
  bool makePrimary = false,
}) async {
  final nameController = TextEditingController(text: goal?.name ?? '');
  final targetController = TextEditingController(
    text: goal == null ? '' : (goal.targetCents / 100).toStringAsFixed(2),
  );
  DateTime? deadline = goal?.deadlineKey == null
      ? null
      : DateTime.tryParse(goal!.deadlineKey!);
  var isPrimary = goal?.isPrimary ?? makePrimary;
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) => StatefulBuilder(
      builder: (context, setDialogState) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                goal == null ? 'Nueva meta' : 'Editar meta',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Monto objetivo'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        deadline ??
                        DateTime.now().add(const Duration(days: 90)),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => deadline = picked);
                },
                icon: const Icon(LucideIcons.calendarDays, size: 17),
                label: Text(
                  deadline == null
                      ? 'Agregar fecha límite'
                      : 'Fecha límite: ${_pickerDateKey(deadline!)}',
                ),
              ),
              if (!(goal?.isPrimary ?? false) && !makePrimary)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isPrimary,
                  title: const Text('Meta principal'),
                  onChanged: (value) =>
                      setDialogState(() => isPrimary = value ?? false),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(modalContext, false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (nameController.text.trim().isEmpty ||
                            (Money.parse(targetController.text) ?? 0) <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Ingresa un nombre y un objetivo válido.',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(modalContext, true);
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (result == true) {
    try {
      // Solo puede haber una meta principal: la anterior pasa a "Otras metas".
      final current =
          ref.read(savingsGoalsProvider).valueOrNull ?? const <SavingsGoal>[];
      // Datos más recientes de la meta editada (conserva su avance).
      final latest = goal == null
          ? null
          : current.where((g) => g.id == goal.id).firstOrNull;
      if (isPrimary) {
        for (final other in current) {
          if (other.isPrimary && other.id != (goal?.id ?? '')) {
            await ref
                .read(savingsRepositoryProvider)
                .saveGoal(
                  uid,
                  SavingsGoal(
                    id: other.id,
                    name: other.name,
                    targetCents: other.targetCents,
                    savedCents: other.savedCents,
                    currency: other.currency,
                    deadlineKey: other.deadlineKey,
                    isPrimary: false,
                    icon: other.icon,
                    colorHex: other.colorHex,
                    archived: other.archived,
                    createdAt: other.createdAt,
                  ),
                );
          }
        }
      }
      await ref
          .read(savingsRepositoryProvider)
          .saveGoal(
            uid,
            SavingsGoal(
              id: goal?.id ?? '',
              name: nameController.text.trim(),
              targetCents: Money.parse(targetController.text)!,
              savedCents: latest?.savedCents ?? goal?.savedCents ?? 0,
              currency: currency,
              deadlineKey: deadline == null ? null : _pickerDateKey(deadline!),
              isPrimary: isPrimary,
              icon: goal?.icon,
              colorHex: goal?.colorHex,
              archived: false,
              createdAt: goal?.createdAt ?? DateTime.now(),
            ),
          );
    } catch (error) {
      _showError(context, 'No se pudo guardar la meta: $error');
    }
  }
  nameController.dispose();
  targetController.dispose();
}

Future<void> _showContributionDialog(
  BuildContext context,
  WidgetRef ref,
  String uid,
  SavingsGoal goal, {
  required bool withdrawal,
}) async {
  final amountController = TextEditingController();
  final noteController = TextEditingController();
  final amount = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(modalContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              withdrawal ? 'Retirar de ${goal.name}' : 'Aportar a ${goal.name}',
              style: Theme.of(modalContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monto'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(modalContext),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final parsed = Money.parse(amountController.text);
                      if (parsed == null ||
                          parsed <= 0 ||
                          (withdrawal && parsed > goal.savedCents)) {
                        ScaffoldMessenger.of(modalContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              withdrawal
                                  ? 'El retiro debe ser mayor a cero y no superar lo ahorrado.'
                                  : 'Ingresa un monto válido.',
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(modalContext, parsed);
                    },
                    child: Text(withdrawal ? 'Retirar' : 'Aportar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  if (amount != null) {
    try {
      await ref
          .read(savingsRepositoryProvider)
          .addContribution(
            uid,
            goal.id,
            amountCents: withdrawal ? -amount : amount,
            dateKey: DateKeys.todayKey(),
            note: noteController.text.trim(),
          );
    } catch (error) {
      _showError(context, 'No se pudo registrar el movimiento: $error');
    }
  }
  amountController.dispose();
  noteController.dispose();
}

Future<void> _archiveGoal(
  BuildContext context,
  WidgetRef ref,
  String uid,
  SavingsGoal goal,
) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '¿Archivar meta?',
              style: Theme.of(modalContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('“${goal.name}” dejará de mostrarse en tus metas activas.'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(modalContext, false),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(modalContext, true),
                    child: const Text('Archivar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (confirmed != true) return;
  try {
    await ref.read(savingsRepositoryProvider).archiveGoal(uid, goal.id);
  } catch (error) {
    _showError(context, 'No se pudo archivar la meta: $error');
  }
}

Future<void> _showEnvelopeDialog(
  BuildContext context,
  WidgetRef ref,
  String uid,
  String currency,
  List<CategoryModel> categories,
  BudgetEnvelope? envelope,
) async {
  if (categories.isEmpty) {
    _showError(context, 'No hay categorías de gastos disponibles.');
    return;
  }
  final amountController = TextEditingController(
    text: envelope == null
        ? ''
        : (envelope.limitCents / 100).toStringAsFixed(2),
  );
  var categoryId = envelope?.categoryId ?? categories.first.id;
  final amountCents = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) => StatefulBuilder(
      builder: (context, setDialogState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                envelope == null ? 'Nuevo sobre' : 'Editar sobre',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => categoryId = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Límite mensual'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(modalContext),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final amount = Money.parse(amountController.text);
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Ingresa un límite válido.'),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(modalContext, amount);
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (amountCents != null) {
    try {
      await ref
          .read(savingsRepositoryProvider)
          .saveEnvelope(
            uid,
            BudgetEnvelope(
              id: envelope?.id ?? '',
              categoryId: categoryId,
              monthKey: DateKeys.currentMonthKey(),
              limitCents: amountCents,
              currency: currency,
            ),
          );
    } catch (error) {
      _showError(context, 'No se pudo guardar el sobre: $error');
    }
  }
  amountController.dispose();
}

Future<void> _deleteEnvelope(
  BuildContext context,
  WidgetRef ref,
  String uid,
  BudgetEnvelope envelope,
) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '¿Eliminar sobre?',
              style: Theme.of(modalContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text('Se eliminará el límite de esta categoría para el mes.'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(modalContext, false),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(modalContext, true),
                    child: const Text('Eliminar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (confirmed != true) return;
  try {
    await ref.read(savingsRepositoryProvider).deleteEnvelope(uid, envelope.id);
  } catch (error) {
    _showError(context, 'No se pudo eliminar el sobre: $error');
  }
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String _pickerDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';