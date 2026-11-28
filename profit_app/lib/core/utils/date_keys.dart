import 'package:intl/intl.dart';

/// Manejo de llaves de fecha y tiempo para Profit.
/// Zona horaria objetivo: America/Tegucigalpa (UTC-6).
class DateKeys {
  DateKeys._();

  /// Desplazamiento UTC-6 para Honduras en horas.
  static const int timezoneOffsetHours = -6;

  /// Convierte cualquier DateTime a la hora local de Tegucigalpa (UTC-6).
  static DateTime toLocalTegucigalpa(DateTime dt) {
    // Si ya está en UTC o local, convertimos a UTC y restamos 6 horas fijas
    final utc = dt.toUtc();
    return utc.add(const Duration(hours: timezoneOffsetHours));
  }

  /// Retorna la fecha en formato YYYY-MM-DD (ej: "2026-11-28")
  static String dateKey(DateTime dt) {
    final local = toLocalTegucigalpa(dt);
    return DateFormat('yyyy-MM-dd').format(local);
  }

  /// Retorna el mes en formato YYYY-MM (ej: "2026-11")
  static String monthKey(DateTime dt) {
    final local = toLocalTegucigalpa(dt);
    return DateFormat('yyyy-MM').format(local);
  }

  /// Retorna la semana ISO 8601 (lunes a domingo) en formato YYYY-Www (ej: "2026-W48")
  static String weekKey(DateTime dt) {
    final local = toLocalTegucigalpa(dt);
    final d = DateTime.utc(local.year, local.month, local.day);
    // En ISO 8601, el jueves determina el año de la semana
    final dayOfWeek = d.weekday; // 1 = Lunes, 7 = Domingo
    final thursday = d.add(Duration(days: 4 - dayOfWeek));
    final year = thursday.year;
    final firstDayOfYear = DateTime.utc(year, 1, 1);
    final daysDiff = thursday.difference(firstDayOfYear).inDays;
    final weekNumber = (daysDiff / 7).floor() + 1;
    final weekStr = weekNumber.toString().padLeft(2, '0');
    return '$year-W$weekStr';
  }

  /// Convierte una llave "2026-11-28" en el DateTime correspondiente a las 12:00 del mediodía local.
  static DateTime noonLocal(String dateKey) {
    final parts = dateKey.split('-').map(int.parse).toList();
    // 12:00 UTC-6 equivale a 18:00 UTC
    return DateTime.utc(parts[0], parts[1], parts[2], 18, 0, 0);
  }

  /// Retorna la llave de la fecha actual de hoy en Tegucigalpa
  static String todayKey() => dateKey(DateTime.now());

  /// Retorna la llave del mes actual de hoy en Tegucigalpa
  static String currentMonthKey() => monthKey(DateTime.now());

  /// Suma o resta días a una llave de fecha "YYYY-MM-DD"
  static String addDays(String dateKey, int days) {
    final parts = dateKey.split('-').map(int.parse).toList();
    final dt = DateTime.utc(parts[0], parts[1], parts[2]).add(Duration(days: days));
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
