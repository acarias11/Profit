/// Motor de reglas para cálculo de fechas de cobro y pagos recurrentes.
/// Especificación exacta: Arquitectura_Firebase.md §6.1
class ScheduleRule {
  final String type; // 'weekly' | 'biweekly' | 'monthly' | 'monthly_days' | 'every_n_days'
  final List<int>? days; // para monthly y monthly_days
  final int? weekday; // 1 (lunes) a 7 (domingo). Solo weekly
  final int? intervalDays; // solo every_n_days
  final String? anchor; // dateKey de referencia ('YYYY-MM-DD'). Solo biweekly y every_n_days
  final String adjust; // 'none' | 'previous_business_day' | 'next_business_day'

  const ScheduleRule({
    required this.type,
    this.days,
    this.weekday,
    this.intervalDays,
    this.anchor,
    this.adjust = 'none',
  });

  factory ScheduleRule.fromMap(Map<String, dynamic> map) {
    return ScheduleRule(
      type: (map['type'] as String?) ?? 'monthly',
      days: (map['days'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList(),
      weekday: (map['weekday'] as num?)?.toInt(),
      intervalDays: (map['intervalDays'] as num?)?.toInt(),
      anchor: map['anchor'] as String?,
      adjust: (map['adjust'] as String?) ?? 'none',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      if (days != null) 'days': days,
      if (weekday != null) 'weekday': weekday,
      if (intervalDays != null) 'intervalDays': intervalDays,
      if (anchor != null) 'anchor': anchor,
      'adjust': adjust,
    };
  }
}

class ScheduleRules {
  ScheduleRules._();

  static String _pad(int n) => n.toString().padLeft(2, '0');

  static String _key(int y, int m, int d) => '$y-${_pad(m)}-${_pad(d)}';

  static ({int y, int m, int d}) _parse(String k) {
    final parts = k.split('-').map(int.parse).toList();
    return (y: parts[0], m: parts[1], d: parts[2]);
  }

  static int daysInMonth(int y, int m) {
    // Día 0 del mes siguiente da el último día del mes actual
    return DateTime.utc(y, m + 1, 0).day;
  }

  static String addDays(String k, int n) {
    final p = _parse(k);
    final dt = DateTime.utc(p.y, p.m, p.d).add(Duration(days: n));
    return _key(dt.year, dt.month, dt.day);
  }

  static int isoWeekday(String k) {
    final p = _parse(k);
    return DateTime.utc(p.y, p.m, p.d).weekday; // 1 = Lunes, 7 = Domingo
  }

  static String adjustDate(String k, String mode, Set<String> holidays) {
    if (mode == 'none') return k;
    final step = mode == 'previous_business_day' ? -1 : 1;
    var c = k;
    while (isoWeekday(c) >= 6 || holidays.contains(c)) {
      c = addDays(c, step);
    }
    return c;
  }

  static String _nextRaw(ScheduleRule rule, String afterKey) {
    switch (rule.type) {
      case 'weekly':
        var c = addDays(afterKey, 1);
        while (isoWeekday(c) != rule.weekday) {
          c = addDays(c, 1);
        }
        return c;

      case 'biweekly':
      case 'every_n_days':
        final n = rule.type == 'biweekly' ? 14 : (rule.intervalDays ?? 1);
        var c = rule.anchor!;
        while (c.compareTo(afterKey) <= 0) {
          c = addDays(c, n);
        }
        return c;

      default: // monthly y monthly_days
        final days = [...(rule.days ?? [1])];
        days.sort();
        final p = _parse(afterKey);
        var y = p.y;
        var m = p.m;

        for (var i = 0; i < 14; i++) {
          final maxDay = daysInMonth(y, m);
          for (final d in days) {
            final effectiveDay = d > maxDay ? maxDay : d;
            final candidate = _key(y, m, effectiveDay);
            if (candidate.compareTo(afterKey) > 0) {
              return candidate;
            }
          }
          m++;
          if (m > 12) {
            m = 1;
            y++;
          }
        }
        throw Exception('Sin próxima fecha para regla');
    }
  }

  /// Calcula la próxima ocurrencia estrictamente posterior a `fromKey`.
  static String nextOccurrence(
    ScheduleRule rule,
    String fromKey, {
    Set<String> holidays = const {},
  }) {
    var cursor = fromKey;
    for (var i = 0; i < 400; i++) {
      final raw = _nextRaw(rule, cursor);
      final adj = adjustDate(raw, rule.adjust, holidays);
      if (adj.compareTo(fromKey) > 0) {
        return adj;
      }
      cursor = raw;
    }
    throw Exception('Sin próxima fecha válida');
  }
}
