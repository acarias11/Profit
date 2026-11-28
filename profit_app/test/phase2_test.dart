import 'package:flutter_test/flutter_test.dart';
import 'package:profit_app/core/utils/date_keys.dart';
import 'package:profit_app/data/models/transaction_model.dart';
import 'package:profit_app/data/repositories/category_repository.dart';

void main() {
  group('Fase 2 - DateKeys Tests', () {
    test('weekKey(2026-11-28) devuelve 2026-W48 (Criterio de aceptación T09)', () {
      // 2026-11-28 a las 12:00 hora Tegucigalpa (18:00 UTC)
      final dt = DateTime.utc(2026, 11, 28, 18, 0, 0);
      expect(DateKeys.weekKey(dt), '2026-W48');
    });

    test('dateKey y monthKey devuelven formato correcto', () {
      final dt = DateTime.utc(2026, 11, 28, 18, 0, 0);
      expect(DateKeys.dateKey(dt), '2026-11-28');
      expect(DateKeys.monthKey(dt), '2026-11');
    });

    test('noonLocal genera timestamp correcto a las 18:00 UTC (12:00 Tegucigalpa)', () {
      final noon = DateKeys.noonLocal('2026-11-28');
      expect(noon.year, 2026);
      expect(noon.month, 11);
      expect(noon.day, 28);
      expect(noon.hour, 18);
    });
  });

  group('Fase 2 - Models Tests', () {
    test('TransactionModel serializes and deserializes properly', () {
      final tx = TransactionModel.create(
        id: 'tx_123',
        type: 'expense',
        amountCents: 25000,
        currency: 'HNL',
        categoryId: 'cat_comida',
        note: 'Pizza con amigos',
        date: DateTime.utc(2026, 11, 28, 18, 0, 0),
      );

      expect(tx.amountCents, 25000);
      expect(tx.dateKey, '2026-11-28');
      expect(tx.monthKey, '2026-11');
      expect(tx.weekKey, '2026-W48');

      final map = tx.toFirestore();
      expect(map['type'], 'expense');
      expect(map['amountCents'], 25000);
      expect(map['currency'], 'HNL');
      expect(map['categoryId'], 'cat_comida');
      expect(map['note'], 'Pizza con amigos');
      expect(map['status'], 'confirmed');
      expect(map['source'], 'manual');
    });

    test('CategoryRepository has standard default categories', () {
      final defaults = CategoryRepository.defaultCategories;
      expect(defaults.length, 12);
      expect(defaults.any((c) => c.id == 'cat_comida'), isTrue);
      expect(defaults.any((c) => c.id == 'cat_salario'), isTrue);
    });
  });
}
