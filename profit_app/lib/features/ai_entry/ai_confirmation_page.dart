import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category_model.dart';
import '../../data/models/context_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../data/providers/category_providers.dart';
import '../../data/providers/transaction_providers.dart';

/// Pantalla de confirmación de la transacción propuesta por IA o OCR.
/// Todo es editable; nada se guarda hasta tocar Guardar.
class AIConfirmationPage extends ConsumerStatefulWidget {
  final AITransactionResult result;
  final String source; // 'ai' | 'ocr'
  final File? receiptImageFile;

  const AIConfirmationPage({
    super.key,
    required this.result,
    this.source = 'ai',
    this.receiptImageFile,
  });

  @override
  ConsumerState<AIConfirmationPage> createState() => _AIConfirmationPageState();
}

class _AIConfirmationPageState extends ConsumerState<AIConfirmationPage> {
  late String _type;
  late int _amountCents;
  late String _currency;
  String? _categoryId;
  String? _contextId;
  late DateTime _date;
  late final TextEditingController _amountCtrl;
  final _noteCtrl = TextEditingController();
  bool _saveReceiptPhoto = false;
  bool _saving = false;
  bool _defaultsApplied = false;

  @override
  void initState() {
    super.initState();
    _type = widget.result.type;
    _amountCents = widget.result.amountCents;
    _currency = widget.result.currency;
    _date = _parseDate(widget.result.date);
    _amountCtrl = TextEditingController(
      text: _amountCents > 0 ? (_amountCents / 100).toStringAsFixed(2) : '',
    );
    _noteCtrl.text = widget.result.note;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  DateTime _parseDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return DateTime.now();
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return DateTime.now();
    }
  }

  Future<void> _save() async {
    final user = ref.read(authStateProvider).valueOrNull;
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (user == null || _amountCents <= 0 || _categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una categoría y un monto válido.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final currency = profile?.baseCurrency ?? _currency;
      final txId = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .doc()
          .id;

      String? receiptPath;
      if (_saveReceiptPhoto && widget.receiptImageFile != null) {
        final storagePath = 'receipts/${user.uid}/$txId.jpg';
        final refStorage = FirebaseStorage.instance.ref(storagePath);
        await refStorage.putFile(widget.receiptImageFile!);
        receiptPath = storagePath;
      }

      final tx = TransactionModel.create(
        id: txId,
        type: _type,
        amountCents: _amountCents,
        currency: currency,
        categoryId: _categoryId!,
        contextId: _contextId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        date: _date,
        source: widget.source,
        receiptPath: receiptPath,
      );

      await ref.read(transactionRepositoryProvider).createTransaction(user.uid, tx);

      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.income,
            content: Text(
              _type == 'income'
                  ? '¡Ingreso registrado!'
                  : 'Gasto registrado correctamente.',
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
    final currency =
        ref.watch(userProfileProvider).valueOrNull?.baseCurrency ?? 'HNL';

    final categories = categoriesAsync.valueOrNull ?? const <CategoryModel>[];
    final contexts = contextsAsync.valueOrNull ?? const <ContextModel>[];

    final filteredCategories = categories
        .where((c) => c.type == _type || c.type == 'both')
        .toList();

    if (!_defaultsApplied && categories.isNotEmpty) {
      _defaultsApplied = true;
      final catPool = filteredCategories.isNotEmpty ? filteredCategories : categories;
      final catMatch = catPool.firstWhere(
        (c) => c.name.toLowerCase() == widget.result.categoryName.toLowerCase(),
        orElse: () => catPool.first,
      );
      _categoryId = catMatch.id;

      final ctxName = widget.result.contextName?.trim();
      if (ctxName != null && ctxName.isNotEmpty && contexts.isNotEmpty) {
        final ctxMatches = contexts.where(
          (c) => c.name.toLowerCase() == ctxName.toLowerCase(),
        );
        _contextId = ctxMatches.isNotEmpty ? ctxMatches.first.id : null;
      }
    }

    final validCategoryId = filteredCategories.any((c) => c.id == _categoryId)
        ? _categoryId
        : (filteredCategories.isNotEmpty ? filteredCategories.first.id : null);

    final validContextId = contexts.any((c) => c.id == _contextId)
        ? _contextId
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.source == 'ocr'
              ? 'Confirmar recibo'
              : 'Confirmar transacción',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.receiptImageFile != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        widget.receiptImageFile!,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Guardar foto del recibo en la nube',
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Solo se sube si lo activas',
                        style: GoogleFonts.inter(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      value: _saveReceiptPhoto,
                      activeThumbColor: AppColors.ai,
                      onChanged: (val) =>
                          setState(() => _saveReceiptPhoto = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Expanded(
                  child: _TypeChip(
                    label: 'Gasto',
                    isSelected: _type == 'expense',
                    color: AppColors.expense,
                    onTap: () {
                      setState(() {
                        _type = 'expense';
                        final nextCats = categories
                            .where((c) => c.type == 'expense' || c.type == 'both')
                            .toList();
                        _categoryId =
                            nextCats.isNotEmpty ? nextCats.first.id : null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TypeChip(
                    label: 'Ingreso',
                    isSelected: _type == 'income',
                    color: AppColors.income,
                    onTap: () {
                      setState(() {
                        _type = 'income';
                        final nextCats = categories
                            .where((c) => c.type == 'income' || c.type == 'both')
                            .toList();
                        _categoryId =
                            nextCats.isNotEmpty ? nextCats.first.id : null;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Text(
              'Monto',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                prefixText: currency == 'HNL' ? 'L ' : '\$ ',
                prefixStyle: GoogleFonts.inter(
                  color: AppColors.textMuted,
                  fontSize: 20,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.ai, width: 1.5),
                ),
              ),
              onChanged: (val) {
                final parsed = double.tryParse(val.replaceAll(',', '')) ?? 0;
                setState(() => _amountCents = (parsed * 100).round());
              },
            ),
            const SizedBox(height: 24),

            Text(
              'Categoría',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: validCategoryId,
              dropdownColor: AppColors.surface,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: filteredCategories
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Row(
                          children: [
                            Icon(
                              _lucideIcon(c.icon),
                              color: AppColors.textMuted,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _categoryId = val),
            ),
            const SizedBox(height: 24),

            Text(
              'Contexto (opcional)',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: validContextId,
              dropdownColor: AppColors.surface,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Sin contexto'),
                ),
                ...contexts.map((c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Row(
                        children: [
                          Icon(
                            _lucideIcon(c.icon),
                            color: AppColors.ai,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(c.name),
                        ],
                      ),
                    )),
              ],
              onChanged: (val) => setState(() => _contextId = val),
            ),
            const SizedBox(height: 24),

            Text(
              'Fecha',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        prefixIcon: const Icon(
                          LucideIcons.calendarDays,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      ),
                      child: Text(
                        DateFormat('yyyy-MM-dd').format(_date),
                        style: GoogleFonts.inter(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Text(
              'Nota',
              style: GoogleFonts.inter(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Nota opcional...',
                hintStyle: GoogleFonts.inter(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip de tipo Gasto / Ingreso
class _TypeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.18) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? color : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

IconData _lucideIcon(String? iconName) {
  switch (iconName) {
    case 'utensils':
      return LucideIcons.utensils;
    case 'car':
      return LucideIcons.car;
    case 'repeat':
      return LucideIcons.repeat;
    case 'home':
      return LucideIcons.home;
    case 'heart':
      return LucideIcons.heart;
    case 'film':
      return LucideIcons.film;
    case 'book':
      return LucideIcons.book;
    case 'shopping-bag':
      return LucideIcons.shoppingBag;
    case 'tag':
      return LucideIcons.tag;
    case 'briefcase':
      return LucideIcons.briefcase;
    case 'laptop':
      return LucideIcons.laptop;
    case 'plus-circle':
      return LucideIcons.plusCircle;
    case 'user':
      return LucideIcons.user;
    case 'users':
      return LucideIcons.users;
    default:
      return LucideIcons.circle;
  }
}
