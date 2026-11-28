import 'package:flutter_test/flutter_test.dart';
import 'package:profit_app/core/utils/schedule_rules.dart';
import 'package:profit_app/data/models/schedule_model.dart';

void main() {
  group('Fase 3 - Motor de reglas (T15 Pruebas obligatorias)', () {
    test('monthly_days [11, 26], adjust none, desde 2026-11-28 -> 2026-12-11', () {
      const rule = ScheduleRule(
        type: 'monthly_days',
        days: [11, 26],
        adjust: 'none',
      );
      final next = ScheduleRules.nextOccurrence(rule, '2026-11-28');
      expect(next, '2026-12-11');
    });

    test('monthly_days [31], adjust none, desde 2026-02-01 -> 2026-02-28', () {
      const rule = ScheduleRule(
        type: 'monthly_days',
        days: [31],
        adjust: 'none',
      );
      final next = ScheduleRules.nextOccurrence(rule, '2026-02-01');
      expect(next, '2026-02-28');
    });

    test('11 de octubre 2026 (domingo) con previous_business_day -> viernes 2026-10-09', () {
      const rule = ScheduleRule(
        type: 'monthly_days',
        days: [11],
        adjust: 'previous_business_day',
      );
      // Evaluamos a partir del 1 de octubre
      final next = ScheduleRules.nextOccurrence(rule, '2026-10-01');
      expect(next, '2026-10-09');
    });

    test('26 de agosto 2026 es miércoles -> sin ajuste queda 2026-08-26', () {
      const rule = ScheduleRule(
        type: 'monthly_days',
        days: [26],
        adjust: 'none',
      );
      final next = ScheduleRules.nextOccurrence(rule, '2026-08-01');
      expect(next, '2026-08-26');
    });
  });

  group('Fase 3 - ScheduleModel Tests', () {
    test('ScheduleModel serializes and deserializes properly', () {
      final schedule = ScheduleModel.create(
        id: 'sub_netflix',
        type: 'subscription',
        name: 'Netflix',
        amountCents: 25000,
        currency: 'HNL',
        categoryId: 'cat_suscripciones',
        rule: const ScheduleRule(
          type: 'monthly',
          days: [29],
          adjust: 'none',
        ),
        startDate: '2026-01-29',
        reminderDaysBefore: 1,
      );

      expect(schedule.name, 'Netflix');
      expect(schedule.amountCents, 25000);
      expect(schedule.active, isTrue);

      final map = schedule.toFirestore();
      expect(map['name'], 'Netflix');
      expect(map['amountCents'], 25000);
      expect(map['type'], 'subscription');
      expect(map['active'], isTrue);

      final restored = ScheduleModel.fromFirestore(map, 'sub_netflix');
      expect(restored.name, 'Netflix');
      expect(restored.rule.days, [29]);
    });
  });
}
