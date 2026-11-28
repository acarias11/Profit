import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/data/subscription_brands.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/schedule_rules.dart';
import '../../data/models/schedule_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/schedule_providers.dart';

class AddSubscriptionPage extends ConsumerStatefulWidget {
  const AddSubscriptionPage({super.key});

  @override
  ConsumerState<AddSubscriptionPage> createState() => _AddSubscriptionPageState();
}

class _AddSubscriptionPageState extends ConsumerState<AddSubscriptionPage> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  int _billingDay = 15;
  int _reminderDaysBefore = 1;
  String? _selectedCategoryId = 'cat_suscripciones';
  String _cycle = 'monthly'; // 'monthly', 'biweekly', 'weekly'
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).valueOrNull;
    final profile = ref.read(userProfileProvider).valueOrNull;
    final name = _nameCtrl.text.trim();
    final amountDouble = double.tryParse(_amountCtrl.text.replaceAll(',', '').trim()) ?? 0;
    final amountCents = (amountDouble * 100).round();

    if (user == null || name.isEmpty || amountCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un nombre y monto válido.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final currency = profile?.baseCurrency ?? 'HNL';
      final rule = ScheduleRule(
        type: _cycle,
        days: [_billingDay],
        adjust: 'none',
      );

      final schedule = ScheduleModel.create(
        id: '',
        type: 'subscription',
        name: name,
        amountCents: amountCents,
        currency: currency,
        categoryId: _selectedCategoryId,
        rule: rule,
        reminderDaysBefore: _reminderDaysBefore,
        startDate: DateKeys.todayKey(),
      );

      await ref.read(scheduleRepositoryProvider).createSchedule(user.uid, schedule);

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.income,
            content: Text(
              '¡Suscripción a $name registrada!',
              style: const TextStyle(
                color: AppColors.background,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar suscripción: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final categories = categoriesAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Nueva Suscripción',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Guardar',
                    style: GoogleFonts.inter(
                      color: AppColors.income,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selector rápido de marcas comunes (JSON)
            Text(
              'Servicios populares',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: SubscriptionBrandCatalog.brands.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final brand = SubscriptionBrandCatalog.brands[idx];
                  final isSelected = _nameCtrl.text.trim().toLowerCase() ==
                      brand.name.toLowerCase();
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _nameCtrl.text = brand.name;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? brand.color.withValues(alpha: 0.2)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? brand.color : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SubscriptionBrandAvatar(
                            name: brand.name,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            brand.name,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),

            // Nombre de la suscripción
            Text(
              'Nombre del servicio',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SubscriptionBrandAvatar(
                  name: _nameCtrl.text,
                  size: 48,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Ej. Netflix, Crunchyroll, Spotify',
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Monto
            Text(
              'Monto por periodo',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
              decoration: const InputDecoration(
                hintText: '0.00',
                prefixIcon: Icon(LucideIcons.dollarSign, size: 20),
              ),
            ),

            const SizedBox(height: 20),

            // Ciclo de cobro
            Text(
              'Ciclo de facturación',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _CycleOption(
                    label: 'Mensual',
                    isSelected: _cycle == 'monthly',
                    onTap: () => setState(() => _cycle = 'monthly'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CycleOption(
                    label: 'Quincenal',
                    isSelected: _cycle == 'biweekly',
                    onTap: () => setState(() => _cycle = 'biweekly'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CycleOption(
                    label: 'Semanal',
                    isSelected: _cycle == 'weekly',
                    onTap: () => setState(() => _cycle = 'weekly'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Día del mes para cobro (si es mensual)
            if (_cycle == 'monthly') ...[
              Text(
                'Día de cobro cada mes (Día $_billingDay)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Slider(
                value: _billingDay.toDouble(),
                min: 1,
                max: 31,
                divisions: 30,
                activeColor: AppColors.income,
                inactiveColor: AppColors.borderStrong,
                label: 'Día $_billingDay',
                onChanged: (val) => setState(() => _billingDay = val.round()),
              ),
              const SizedBox(height: 12),
            ],

            // Recordatorio de aviso previo
            Text(
              'Avisarme antes del cobro',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [1, 2, 3].map((days) {
                final isSelected = _reminderDaysBefore == days;
                return ChoiceChip(
                  label: Text('$days ${days == 1 ? "día" : "días"} antes'),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _reminderDaysBefore = days),
                  selectedColor: AppColors.warning.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: isSelected ? AppColors.warning : AppColors.border,
                  ),
                  labelStyle: GoogleFonts.inter(
                    fontSize: 12,
                    color: isSelected ? AppColors.warning : AppColors.textMuted,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Categoría
            Text(
              'Categoría',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: categories.any((c) => c.id == _selectedCategoryId)
                  ? _selectedCategoryId
                  : null,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
              decoration: const InputDecoration(
                prefixIcon: Icon(LucideIcons.tag, size: 20),
              ),
              items: categories
                  .where((c) => c.type == 'expense' || c.type == 'both')
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleOption extends StatelessWidget {
  const _CycleOption({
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.income.withValues(alpha: 0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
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
