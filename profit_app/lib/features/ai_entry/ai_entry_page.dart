import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/ai_service.dart';
import '../../core/utils/date_keys.dart';
import '../../data/providers/category_providers.dart';
import 'ai_confirmation_page.dart';

/// Pantalla de registro con IA: el usuario escribe una frase y la IA
/// propone una transacción que luego se confirma en [AIConfirmationPage].
class AIEntryPage extends ConsumerStatefulWidget {
  const AIEntryPage({super.key});

  @override
  ConsumerState<AIEntryPage> createState() => _AIEntryPageState();
}

class _AIEntryPageState extends ConsumerState<AIEntryPage> {
  final _phraseCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phraseCtrl.dispose();
    super.dispose();
  }

  Future<void> _process() async {
    final phrase = _phraseCtrl.text.trim();
    if (phrase.isEmpty) return;

    final categoriesAsync = ref.read(categoriesStreamProvider);
    final categories = categoriesAsync.valueOrNull ?? [];
    final categoryNames = categories.map((c) => c.name).toList();
    final contexts = ref.read(contextsStreamProvider).valueOrNull ?? [];
    final contextNames = contexts.map((c) => c.name).toList();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await AIService.instance.extractTransaction(
        phrase: phrase,
        categoryNames: categoryNames,
        contextNames: contextNames,
        todayKey: DateKeys.todayKey(),
      );

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _error = 'No pude entender la transacción. Intenta decir el monto y qué compraste.';
        });
        return;
      }

      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AIConfirmationPage(result: result),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error al procesar con IA: $e';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Registrar con IA',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dime qué gastaste o ingresaste',
                    style: GoogleFonts.inter(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ejemplo: "gasté 250 en pizza con los panas" o "recibí 5000 de salario"',
                    style: GoogleFonts.inter(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _phraseCtrl,
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Escribe aquí...',
                    hintStyle: GoogleFonts.inter(
                      color: AppColors.textMuted,
                      fontSize: 18,
                    ),
                    border: InputBorder.none,
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    contentPadding: const EdgeInsets.all(20),
                  ),
                  maxLines: null,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _process(),
                ),
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.expenseBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: GoogleFonts.inter(
                      color: AppColors.expense,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _process,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ai,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.background,
                          ),
                        )
                      : Text(
                          'Procesar con IA',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.background,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}