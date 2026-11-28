import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/money.dart';
import '../../core/utils/schedule_rules.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/schedule_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/schedule_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final user = ref.watch(authStateProvider).valueOrNull;
    final incomesAsync = ref.watch(activeIncomeSchedulesProvider);
    final currency = profile?.baseCurrency ?? 'HNL';
    final displayName = profile?.displayName.isNotEmpty == true
        ? profile!.displayName
        : 'Usuario';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Perfil y ajustes',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.surfaceAlt,
                  backgroundImage: profile?.photoUrl == null
                      ? null
                      : NetworkImage(profile!.photoUrl!),
                  child: profile?.photoUrl == null
                      ? Text(
                          displayName.substring(0, 1).toUpperCase(),
                          style: GoogleFonts.inter(
                            color: AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile?.email ?? user?.email ?? '',
                        style: GoogleFonts.inter(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'General',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                _ProfileRow(
                  icon: LucideIcons.coins,
                  label: 'Moneda',
                  value: currency,
                  onTap: user == null
                      ? null
                      : () => _editCurrency(
                            context,
                            ref,
                            user.uid,
                            currency,
                          ),
                ),
                const Divider(color: AppColors.border),
                _ProfileRow(
                  icon: LucideIcons.clock,
                  label: 'Horas de trabajo por semana',
                  value: profile?.workHoursPerWeek != null
                      ? '${profile!.workHoursPerWeek} h/sem'
                      : 'Sin configurar',
                  onTap: user == null
                      ? null
                      : () => _editWorkHours(
                            context,
                            ref,
                            user.uid,
                            profile?.workHoursPerWeek,
                          ),
                ),
                const Divider(color: AppColors.border),
                _ProfileRow(
                  icon: LucideIcons.globe,
                  label: 'Zona horaria',
                  value: profile?.timezone ?? 'America/Tegucigalpa',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Pagos e ingresos programados',
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (user != null)
                TextButton.icon(
                  onPressed: () => _openIncomeScheduleModal(
                    context,
                    ref,
                    user.uid,
                    currency,
                  ),
                  icon: const Icon(LucideIcons.plus, size: 16, color: AppColors.income),
                  label: Text(
                    'Agregar',
                    style: GoogleFonts.inter(
                      color: AppColors.income,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          incomesAsync.when(
            data: (incomes) {
              if (incomes.isEmpty) {
                return AppCard(
                  onTap: user == null
                      ? null
                      : () => _openIncomeScheduleModal(
                            context,
                            ref,
                            user.uid,
                            currency,
                          ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.income.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          LucideIcons.calendarPlus,
                          color: AppColors.income,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Configurar fechas de pago',
                              style: GoogleFonts.inter(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Define pagos quincenales, mensuales o fechas personalizadas y cuánto recibes.',
                              style: GoogleFonts.inter(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        LucideIcons.chevronRight,
                        color: AppColors.textMuted,
                        size: 18,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: incomes.map((inc) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: user == null
                          ? null
                          : () => _openIncomeScheduleModal(
                                context,
                                ref,
                                user.uid,
                                currency,
                                existing: inc,
                              ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.income.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              LucideIcons.banknote,
                              color: AppColors.income,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  inc.name,
                                  style: GoogleFonts.inter(
                                    color: AppColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_describeRule(inc.rule)} • Próx: ${inc.nextDateKey}',
                                  style: GoogleFonts.inter(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Money.format(inc.amountCents, currency),
                            style: GoogleFonts.inter(
                              color: AppColors.income,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            LucideIcons.chevronRight,
                            color: AppColors.textMuted,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
          ),
          const SizedBox(height: 24),
          Text(
            'Datos y cuenta',
            style: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                await ref.read(authServiceProvider).signOut();
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('No se pudo cerrar sesión: $error')),
                );
              }
            },
            icon: const Icon(LucideIcons.logOut, color: AppColors.expense),
            label: Text(
              'Cerrar sesión',
              style: GoogleFonts.inter(color: AppColors.expense),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(color: AppColors.borderStrong),
            ),
          ),
        ],
      ),
    );
  }

  static String _describeRule(ScheduleRule rule) {
    final days = rule.days ?? const <int>[];
    switch (rule.type) {
      case 'weekly':
        return 'Semanal';
      case 'biweekly':
        return 'Quincenal';
      case 'monthly':
        return 'Mensual (día ${days.isNotEmpty ? days.first : 1})';
      case 'monthly_days':
        return 'Días ${days.join(", ")}';
      default:
        return rule.type;
    }
  }

  Future<void> _editCurrency(
    BuildContext context,
    WidgetRef ref,
    String uid,
    String current,
  ) async {
    final next = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                title: const Text('Lempiras (HNL)'),
                trailing: current == 'HNL'
                    ? const Icon(LucideIcons.check, color: AppColors.income)
                    : null,
                onTap: () => Navigator.pop(ctx, 'HNL'),
              ),
              ListTile(
                title: const Text('Dólares (USD)'),
                trailing: current == 'USD'
                    ? const Icon(LucideIcons.check, color: AppColors.income)
                    : null,
                onTap: () => Navigator.pop(ctx, 'USD'),
              ),
            ],
          ),
        ),
      ),
    );
    if (next != null && next != current) {
      await ref.read(userRepositoryProvider).updateProfile(uid, {
        'baseCurrency': next,
      });
    }
  }

  Future<void> _editWorkHours(
    BuildContext context,
    WidgetRef ref,
    String uid,
    int? currentHours,
  ) async {
    final ctrl = TextEditingController(
      text: (currentHours ?? 40).toString(),
    );
    final saved = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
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
              'Horas de trabajo por semana',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: GoogleFonts.inter(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Ej. 40',
                suffixText: 'h/sem',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final parsed = int.tryParse(ctrl.text.trim());
                if (parsed != null && parsed > 0 && parsed <= 168) {
                  Navigator.pop(ctx, parsed);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      await ref.read(userRepositoryProvider).updateProfile(uid, {
        'workHoursPerWeek': saved,
      });
    }
  }

  Future<void> _openIncomeScheduleModal(
    BuildContext context,
    WidgetRef ref,
    String uid,
    String currency, {
    ScheduleModel? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _IncomeScheduleSheet(
        uid: uid,
        currency: currency,
        existing: existing,
        ref: ref,
      ),
    );
  }
}

class _IncomeScheduleSheet extends StatefulWidget {
  const _IncomeScheduleSheet({
    required this.uid,
    required this.currency,
    required this.ref,
    this.existing,
  });

  final String uid;
  final String currency;
  final WidgetRef ref;
  final ScheduleModel? existing;

  @override
  State<_IncomeScheduleSheet> createState() => _IncomeScheduleSheetState();
}

class _IncomeScheduleSheetState extends State<_IncomeScheduleSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late String _ruleType; // 'biweekly' | 'monthly' | 'monthly_days' | 'weekly'
  late List<int> _selectedDays;
  late String _adjust; // 'none' | 'previous_business_day' | 'next_business_day'
  late String _mode; // 'fixed' | 'variable'
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? 'Salario');
    _amountCtrl = TextEditingController(
      text: e != null && e.amountCents > 0
          ? (e.amountCents / 100).toStringAsFixed(2)
          : '',
    );
    _ruleType = e?.rule.type ?? 'monthly_days';
    _selectedDays = List<int>.from(e?.rule.days ?? [15, 30]);
    if (_selectedDays.isEmpty) _selectedDays = [15];
    _adjust = e?.rule.adjust ?? 'previous_business_day';
    _mode = e?.mode ?? 'fixed';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateToAddDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      if (_ruleType == 'monthly') {
        _selectedDays = [picked.day];
      } else {
        if (!_selectedDays.contains(picked.day)) {
          _selectedDays = [..._selectedDays, picked.day]..sort();
        }
      }
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final amountDouble =
        double.tryParse(_amountCtrl.text.replaceAll(',', '').trim()) ?? 0;
    final amountCents = (amountDouble * 100).round();

    if (name.isEmpty || amountCents <= 0 || _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa nombre, monto y al menos un día de pago.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final days = List<int>.from(_selectedDays)..sort();
      final rule = ScheduleRule(
        type: _ruleType,
        days: _ruleType == 'monthly' ? [days.first] : days,
        adjust: _adjust,
      );
      final today = DateKeys.todayKey();
      final nextKey = ScheduleRules.nextOccurrence(
        rule,
        ScheduleRules.addDays(today, -1),
      );
      final nextDt = DateKeys.noonLocal(nextKey);
      final repo = widget.ref.read(scheduleRepositoryProvider);

      if (widget.existing == null) {
        final schedule = ScheduleModel.create(
          id: '',
          type: 'income',
          name: name,
          amountCents: amountCents,
          currency: widget.currency,
          mode: _mode,
          categoryId: 'cat_salario',
          rule: rule,
          startDate: today,
        );
        await repo.createSchedule(widget.uid, schedule);
      } else {
        await repo.updateSchedule(widget.uid, widget.existing!.id, {
          'name': name,
          'amountCents': amountCents,
          'mode': _mode,
          'rule': rule.toMap(),
          'nextDateKey': nextKey,
          'nextDate': Timestamp.fromDate(nextDt),
        });
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar pago: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
              widget.existing == null
                  ? 'Agregar pago / ingreso'
                  : 'Editar pago / ingreso',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              style: GoogleFonts.inter(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Nombre del ingreso',
                hintText: 'Ej. Salario, Freelance',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: 'Cantidad a recibir (${widget.currency})',
                hintText: '0.00',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Frecuencia de pago',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _choice('Quincenal', 'biweekly'),
                _choice('Mensual', 'monthly'),
                _choice('Personalizado', 'monthly_days'),
                _choice('Semanal', 'weekly'),
              ],
            ),
            if (_ruleType == 'monthly' || _ruleType == 'monthly_days') ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _ruleType == 'monthly_days'
                          ? 'Días del mes que recibes pago'
                          : 'Día del mes que recibes pago',
                      style: GoogleFonts.inter(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickDateToAddDay,
                    icon: const Icon(LucideIcons.calendar, size: 15),
                    label: const Text('Elegir fecha'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(31, (i) => i + 1).map((day) {
                  final selected = _selectedDays.contains(day);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_ruleType == 'monthly') {
                          _selectedDays = [day];
                        } else {
                          if (selected && _selectedDays.length > 1) {
                            _selectedDays = _selectedDays
                                .where((d) => d != day)
                                .toList();
                          } else if (!selected) {
                            _selectedDays = [..._selectedDays, day]..sort();
                          }
                        }
                      });
                    },
                    child: Container(
                      width: 36,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.income.withValues(alpha: 0.2)
                            : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? AppColors.income
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        '$day',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? AppColors.income
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _adjust,
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(
                labelText: 'Si cae fin de semana',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'previous_business_day',
                  child: Text('Mover al día hábil anterior'),
                ),
                DropdownMenuItem(
                  value: 'next_business_day',
                  child: Text('Mover al siguiente día hábil'),
                ),
                DropdownMenuItem(
                  value: 'none',
                  child: Text('Dejar fecha exacta'),
                ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _adjust = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _mode,
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(labelText: 'Tipo de monto'),
              items: const [
                DropdownMenuItem(value: 'fixed', child: Text('Monto fijo')),
                DropdownMenuItem(
                  value: 'variable',
                  child: Text('Variable (confirmar cada vez)'),
                ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _mode = v);
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Guardando...' : 'Guardar pago'),
            ),
            if (widget.existing != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final nav = Navigator.of(context);
                        await widget.ref
                            .read(scheduleRepositoryProvider)
                            .setActive(widget.uid, widget.existing!.id, false);
                        if (mounted) nav.pop();
                      },
                child: Text(
                  'Desactivar este pago',
                  style: GoogleFonts.inter(color: AppColors.expense),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _choice(String label, String value) {
    final selected = _ruleType == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _ruleType = value),
      selectedColor: AppColors.income.withValues(alpha: 0.2),
      side: BorderSide(
        color: selected ? AppColors.income : AppColors.border,
      ),
      labelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? AppColors.income : AppColors.textMuted,
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textMuted, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              value,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(
                LucideIcons.chevronRight,
                color: AppColors.textMuted,
                size: 16,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
