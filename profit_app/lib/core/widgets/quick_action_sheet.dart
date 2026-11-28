import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/app_colors.dart';

/// Bottom Sheet que se abre al tocar el botón central "+" de la barra de navegación.
/// Opciones según Diseno.md §4.5.
class QuickActionSheet extends StatelessWidget {
  const QuickActionSheet({
    super.key,
    this.onRegisterWithAi,
    this.onScanReceipt,
    this.onAddExpense,
    this.onAddIncome,
  });

  final VoidCallback? onRegisterWithAi;
  final VoidCallback? onScanReceipt;
  final VoidCallback? onAddExpense;
  final VoidCallback? onAddIncome;

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onRegisterWithAi,
    VoidCallback? onScanReceipt,
    VoidCallback? onAddExpense,
    VoidCallback? onAddIncome,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => QuickActionSheet(
        onRegisterWithAi: onRegisterWithAi,
        onScanReceipt: onScanReceipt,
        onAddExpense: onAddExpense,
        onAddIncome: onAddIncome,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.borderStrong, width: 1.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pill indicador superior
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '¿Qué deseas registrar?',
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _ActionTile(
              icon: LucideIcons.sparkles,
              iconColor: Colors.white,
              bgColor: AppColors.aiBg,
              title: 'Hablar o escribir con IA',
              subtitle: 'Registra un movimiento con lenguaje natural',
              onTap: () {
                Navigator.of(context).pop();
                onRegisterWithAi?.call();
              },
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: LucideIcons.scanLine,
              iconColor: AppColors.ai,
              bgColor: AppColors.aiBg,
              title: 'Escanear recibo',
              subtitle: 'Extrae los datos de un recibo',
              onTap: () {
                Navigator.of(context).pop();
                onScanReceipt?.call();
              },
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: LucideIcons.arrowDownRight,
              iconColor: AppColors.expense,
              bgColor: AppColors.expenseBg,
              title: 'Gasto',
              subtitle: 'Registra una compra o salida',
              onTap: () {
                Navigator.of(context).pop();
                onAddExpense?.call();
              },
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: LucideIcons.arrowUpRight,
              iconColor: AppColors.income,
              bgColor: AppColors.income.withOpacity(0.12),
              title: 'Ingreso',
              subtitle: 'Registra un ingreso',
              onTap: () {
                Navigator.of(context).pop();
                onAddIncome?.call();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
        ),
      ),
    );
  }
}
