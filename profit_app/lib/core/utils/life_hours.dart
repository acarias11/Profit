/// Cálculo de horas de vida según Plan_Implementacion.md §T27:
/// `valorPorHora = ingresoMensual / (horasPorSemana × 4.33)`
class LifeHours {
  LifeHours._();

  static const double weeksPerMonth = 4.33;

  /// Valor por hora en centavos. Retorna null si faltan datos válidos.
  static double? hourlyRateCents({
    required int monthlyIncomeCents,
    required int? workHoursPerWeek,
  }) {
    if (monthlyIncomeCents <= 0 ||
        workHoursPerWeek == null ||
        workHoursPerWeek <= 0) {
      return null;
    }
    return monthlyIncomeCents / (workHoursPerWeek * weeksPerMonth);
  }

  /// Horas de trabajo equivalentes a un gasto en centavos.
  static double? expenseWorkHours({
    required int expenseCents,
    required int monthlyIncomeCents,
    required int? workHoursPerWeek,
  }) {
    if (expenseCents <= 0) return null;
    final rate = hourlyRateCents(
      monthlyIncomeCents: monthlyIncomeCents,
      workHoursPerWeek: workHoursPerWeek,
    );
    if (rate == null || rate <= 0) return null;
    return expenseCents / rate;
  }

  /// Formatea el equivalente en horas de vida: "≈ X h de trabajo".
  static String? formatExpenseHours({
    required int expenseCents,
    required int monthlyIncomeCents,
    required int? workHoursPerWeek,
  }) {
    final hours = expenseWorkHours(
      expenseCents: expenseCents,
      monthlyIncomeCents: monthlyIncomeCents,
      workHoursPerWeek: workHoursPerWeek,
    );
    if (hours == null) return null;
    return formatHours(hours);
  }

  static String formatHours(double hours) {
    if (hours < 0.1) return '≈ < 0.1 h de trabajo';
    if (hours >= 10) return '≈ ${hours.round()} h de trabajo';
    final formatted = hours.toStringAsFixed(1);
    final clean = formatted.endsWith('.0')
        ? formatted.substring(0, formatted.length - 2)
        : formatted;
    return '≈ $clean h de trabajo';
  }
}
