import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/transaction_providers.dart';

class AddTransactionPage extends ConsumerStatefulWidget {
  const AddTransactionPage({
    super.key,
    this.initialType = 'expense',
    this.existingTx,
  });

  final String initialType; // "expense" o "income"
  final TransactionModel? existingTx;

  @override
  ConsumerState<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends ConsumerState<AddTransactionPage> {
  late String _type; // "expense" o "income"
  String _amountString = '0';
  String? _selectedCategoryId;
  String? _selectedContextId;
  DateTime _selectedDate = DateTime.now();
  final _noteCtrl = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.existingTx != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTx;
    if (existing != null) {
      _type = existing.type;
      _amountString = existing.amountCents > 0
          ? existing.amountCents.toString()
          : '0';
      _selectedCategoryId = existing.categoryId;
      _selectedContextId = existing.contextId;
      _selectedDate = existing.date;
      _noteCtrl.text = existing.note ?? '';
    } else {
      _type = widget.initialType;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _amountCents {
    final parsed = int.tryParse(_amountString) ?? 0;
    return parsed;
  }

  void _onKeypadTap(String value) {
    setState(() {
      if (value == 'backspace') {
        if (_amountString.length > 1) {
          _amountString = _amountString.substring(0, _amountString.length - 1);
        } else {
          _amountString = '0';
        }
      } else if (value == '00') {
        if (_amountString != '0' && _amountString.length <= 8) {
          _amountString += '00';
        }
      } else {
        if (_amountString == '0') {
          _amountString = value;
        } else if (_amountString.length <= 9) {
          _amountString += value;
        }
      }
    });
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).valueOrNull;
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (user == null || _amountCents <= 0 || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa un monto mayor a cero y selecciona una categoría.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final currency = profile?.baseCurrency ?? 'HNL';
      final existing = widget.existingTx;
      final tx = TransactionModel.create(
        id: existing?.id ?? '',
        type: _type,
        amountCents: _amountCents,
        currency: currency,
        categoryId: _selectedCategoryId!,
        contextId: _selectedContextId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        date: _selectedDate,
        source: existing?.source ?? 'manual',
        status: existing?.status ?? 'confirmed',
        scheduleId: existing?.scheduleId,
        receiptPath: existing?.receiptPath,
      );

      final repo = ref.read(transactionRepositoryProvider);
      if (_isEditing) {
        await repo.updateTransaction(user.uid, tx);
      } else {
        await repo.createTransaction(user.uid, tx);
      }

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _type == 'income' ? AppColors.income : AppColors.surfaceAlt,
            content: Text(
              _isEditing
                  ? 'Movimiento actualizado.'
                  : (_type == 'income' ? '¡Ingreso registrado!' : 'Gasto registrado correctamente.'),
              style: TextStyle(
                color: _type == 'income' ? AppColors.background : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final contextsAsync = ref.watch(contextsStreamProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final currency = profile?.baseCurrency ?? 'HNL';

    final categories = (categoriesAsync.valueOrNull ?? [])
        .where((c) => c.type == _type || c.type == 'both')
        .toList();

    // Si aún no hay categoría seleccionada y ya cargaron las categorías, seleccionamos la primera
    if (_selectedCategoryId == null && categories.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedCategoryId == null) {
          setState(() => _selectedCategoryId = categories.first.id);
        }
      });
    }

    final isExpense = _type == 'expense';
    final primaryColor = isExpense ? AppColors.expense : AppColors.income;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Editar Movimiento'
              : (isExpense ? 'Nuevo Gasto' : 'Nuevo Ingreso'),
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
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Selector Gasto / Ingreso
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TypeTab(
                      label: 'Gasto',
                      icon: LucideIcons.arrowDownRight,
                      isSelected: isExpense,
                      activeColor: AppColors.expense,
                      onTap: () {
                        setState(() {
                          _type = 'expense';
                          _selectedCategoryId = null;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: _TypeTab(
                      label: 'Ingreso',
                      icon: LucideIcons.arrowUpRight,
                      isSelected: !isExpense,
                      activeColor: AppColors.income,
                      onTap: () {
                        setState(() {
                          _type = 'income';
                          _selectedCategoryId = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Visor de Monto
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text(
                    Money.format(_amountCents, currency),
                    style: GoogleFonts.inter(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: _amountCents > 0 ? primaryColor : AppColors.textMuted,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    isExpense ? 'Monto a descontar' : 'Monto a ingresar',
                    style: GoogleFonts.inter(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Selectores rápidos (Categoría, Contexto, Fecha, Nota)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Categorías chips
                    Text(
                      'Categoría',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final cat = categories[index];
                          final isSelected = cat.id == _selectedCategoryId;
                          return ChoiceChip(
                            label: Text(cat.name),
                            selected: isSelected,
                            onSelected: (_) =>
                                setState(() => _selectedCategoryId = cat.id),
                            selectedColor: primaryColor.withValues(alpha: 0.18),
                            side: BorderSide(
                              color: isSelected ? primaryColor : AppColors.border,
                            ),
                            labelStyle: GoogleFonts.inter(
                              color: isSelected ? primaryColor : AppColors.textPrimary,
                              fontWeight:
                                  isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Contexto (opcional)
                    Text(
                      'Contexto (opcional)',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    contextsAsync.when(
                      data: (contexts) => SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: contexts.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final ctx = contexts[index];
                            final isSelected = ctx.id == _selectedContextId;
                            return ChoiceChip(
                              label: Text(ctx.name),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedContextId = selected ? ctx.id : null;
                                });
                              },
                              selectedColor: AppColors.ai.withValues(alpha: 0.2),
                              side: BorderSide(
                                color: isSelected ? AppColors.ai : AppColors.border,
                              ),
                              labelStyle: GoogleFonts.inter(
                                fontSize: 12,
                                color: isSelected ? AppColors.aiSoft : AppColors.textMuted,
                              ),
                            );
                          },
                        ),
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 16),

                    // Campo de Nota
                    TextField(
                      controller: _noteCtrl,
                      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Nota o concepto (ej. Almuerzo con clientes)',
                        prefixIcon: const Icon(LucideIcons.fileText, size: 18),
                        fillColor: AppColors.surface,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Teclado numérico integrado para rapidez
            _NumericKeypad(
              onTap: _onKeypadTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? activeColor : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['00', '0', 'backspace'],
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: keys.map((row) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: row.map((key) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: () => onTap(key),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: key == 'backspace'
                            ? const Icon(
                                LucideIcons.delete,
                                color: AppColors.textPrimary,
                                size: 20,
                              )
                            : Text(
                                key,
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}
