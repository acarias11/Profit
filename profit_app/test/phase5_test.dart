import 'package:flutter_test/flutter_test.dart';
import 'package:profit_app/core/services/ai_service.dart';
import 'package:profit_app/core/services/ocr_service.dart';
import 'package:profit_app/core/utils/life_hours.dart';
import 'package:profit_app/core/utils/schedule_rules.dart';
import 'package:profit_app/core/utils/subscription_detector.dart';
import 'package:profit_app/data/models/schedule_model.dart';
import 'package:profit_app/data/models/transaction_model.dart';

void main() {
  group('T25 - AIService JSON parsing', () {
    test('extracts valid JSON wrapped in markdown fences', () {
      const raw = '''
```json
{
  "type": "expense",
  "amountCents": 25000,
  "currency": "HNL",
  "categoryName": "Comida",
  "contextName": "Amigos",
  "date": "2026-11-28",
  "note": "pizza con los panas"
}
```
''';
      final result = AIService.parseResponseText(raw);
      expect(result, isNotNull);
      expect(result!.type, 'expense');
      expect(result.amountCents, 25000);
      expect(result.currency, 'HNL');
      expect(result.categoryName, 'Comida');
      expect(result.contextName, 'Amigos');
      expect(result.date, '2026-11-28');
      expect(result.note, 'pizza con los panas');
    });

    test('returns null on explicit error payload or zero amount', () {
      expect(AIService.parseResponseText('{"error":"monto"}'), isNull);
      expect(
        AIService.parseResponseText(
          '{"type":"expense","amountCents":0,"currency":"HNL","categoryName":"Comida","date":"2026-11-28","note":""}',
        ),
        isNull,
      );
    });
  });

  group('T26 - OcrService receipt parsing', () {
    test('extracts merchant, total (ignoring subtotal), and date', () {
      const receipt = '''
FACTURA
SUPERMERCADOS LA COLONIA
RTN 08019999000123
Fecha: 28/11/2026
SUBTOTAL       L 320.00
ISV 15%        L 48.00
TOTAL A PAGAR  L 368.00
Gracias por su compra
''';
      final parsed = OcrService.parseReceiptText(receipt, todayKey: '2026-11-28');
      expect(parsed.merchant, 'SUPERMERCADOS LA COLONIA');
      expect(parsed.amountCents, 36800);
      expect(parsed.currency, 'HNL');
      expect(parsed.dateKey, '2026-11-28');
    });

    test('detects USD when dollar sign appears', () {
      const receipt = '''
COFFEE SHOP
Date: 2026-11-20
Total: \$12.50
''';
      final parsed = OcrService.parseReceiptText(receipt, todayKey: '2026-11-28');
      expect(parsed.currency, 'USD');
      expect(parsed.amountCents, 1250);
      expect(parsed.dateKey, '2026-11-20');
    });
  });

  group('T27 - LifeHours calculation', () {
    test('computes hourly rate and expense hours accurately', () {
      // 20,000 HNL/month, 40 hours/week -> 20000 / (40 * 4.33) = 115.4734 HNL/h
      // Expense of 1,154.73 HNL ≈ 10 h
      final rate = LifeHours.hourlyRateCents(
        monthlyIncomeCents: 2000000,
        workHoursPerWeek: 40,
      );
      expect(rate, isNotNull);
      expect(rate!, closeTo(11547.34, 0.5));

      final hours = LifeHours.expenseWorkHours(
        expenseCents: 23095,
        monthlyIncomeCents: 2000000,
        workHoursPerWeek: 40,
      );
      expect(hours, closeTo(2.0, 0.05));
      expect(
        LifeHours.formatExpenseHours(
          expenseCents: 23095,
          monthlyIncomeCents: 2000000,
          workHoursPerWeek: 40,
        ),
        '≈ 2 h de trabajo',
      );
    });

    test('changing workHoursPerWeek changes result', () {
      final h40 = LifeHours.expenseWorkHours(
        expenseCents: 50000,
        monthlyIncomeCents: 2000000,
        workHoursPerWeek: 40,
      )!;
      final h20 = LifeHours.expenseWorkHours(
        expenseCents: 50000,
        monthlyIncomeCents: 2000000,
        workHoursPerWeek: 20,
      )!;
      expect(h40, closeTo(h20 * 2, 0.01));
    });
  });

  group('T28 - Forgotten subscriptions detector', () {
    test('flags active subscription unused for 60 days with accumulated total', () {
      final now = DateTime(2026, 11, 28, 12);
      final oldDate = now.subtract(const Duration(days: 60));
      final recentDate = now.subtract(const Duration(days: 10));

      final subOld = ScheduleModel(
        id: 'sub_netflix',
        type: 'subscription',
        name: 'Netflix',
        amountCents: 25000,
        currency: 'HNL',
        rule: const ScheduleRule(type: 'monthly', days: [15]),
        startDate: '2026-08-01',
        nextDate: DateTime(2026, 12, 15),
        nextDateKey: '2026-12-15',
        active: true,
        lastUsedAt: oldDate,
        createdAt: oldDate,
        updatedAt: oldDate,
      );

      final subRecent = ScheduleModel(
        id: 'sub_spotify',
        type: 'subscription',
        name: 'Spotify',
        amountCents: 15000,
        currency: 'HNL',
        rule: const ScheduleRule(type: 'monthly', days: [1]),
        startDate: '2026-08-01',
        nextDate: DateTime(2026, 12, 1),
        nextDateKey: '2026-12-01',
        active: true,
        lastUsedAt: recentDate,
        createdAt: oldDate,
        updatedAt: recentDate,
      );

      final txs = [
        TransactionModel.create(
          id: 't1',
          type: 'expense',
          amountCents: 25000,
          currency: 'HNL',
          categoryId: 'subs',
          scheduleId: 'sub_netflix',
          source: 'schedule',
        ),
        TransactionModel.create(
          id: 't2',
          type: 'expense',
          amountCents: 25000,
          currency: 'HNL',
          categoryId: 'subs',
          scheduleId: 'sub_netflix',
          source: 'schedule',
        ),
      ];

      final forgotten = SubscriptionDetector.detectForgotten(
        [subOld, subRecent],
        txs,
        now: now,
      );

      expect(forgotten.length, 1);
      expect(forgotten.first.schedule.id, 'sub_netflix');
      expect(forgotten.first.daysSinceLastUse, 60);
      expect(forgotten.first.totalPaidCents, 50000);
    });
  });
}
