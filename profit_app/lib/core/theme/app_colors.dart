import 'package:flutter/material.dart';

/// Paleta de colores de Profit. Fuente de verdad: Diseno.md §1.
class AppColors {
  AppColors._();

  static const Color background   = Color(0xFF0B0F14);
  static const Color surface      = Color(0xFF151B23);
  static const Color surfaceAlt   = Color(0xFF1E2733);
  static const Color border       = Color(0xFF222B36);
  static const Color borderStrong = Color(0xFF2E3945);
  static const Color textPrimary  = Color(0xFFF2F5F8);
  static const Color textMuted    = Color(0xFF9AA6B2);
  static const Color income       = Color(0xFF3DDC97); // primary / verde
  static const Color expense      = Color(0xFFFF6B6B); // coral
  static const Color ai           = Color(0xFF7C5CFF); // violeta IA
  static const Color aiSoft       = Color(0xFFC9BEFF);
  static const Color warning      = Color(0xFFFFB84D);
  static const Color info         = Color(0xFF5AA9FF);

  // Fondos tintados
  static Color warningBg  = warning.withOpacity(0.12);
  static Color warningBorder = warning.withOpacity(0.35);
  static Color aiBg       = ai.withOpacity(0.13);
  static Color aiBorder   = ai.withOpacity(0.50);
  static Color expenseBg  = expense.withOpacity(0.15);
}
