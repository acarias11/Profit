import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profit_app/core/utils/money.dart';
import 'package:profit_app/main.dart';

void main() {
  group('Money Utility Tests', () {
    test('format correctly formats HNL cents', () {
      expect(Money.format(25000, 'HNL'), 'L 250.00');
      expect(Money.format(105050, 'HNL'), 'L 1,050.50');
      expect(Money.format(0, 'HNL'), 'L 0.00');
    });

    test('format correctly formats USD cents', () {
      expect(Money.format(1299, 'USD'), '\$ 12.99');
      expect(Money.format(500000, 'USD'), '\$ 5,000.00');
    });

    test('formatCompact formats large numbers', () {
      expect(Money.formatCompact(150000, 'HNL'), 'L 1.5k');
      expect(Money.formatCompact(250000000, 'HNL'), 'L 2.5M');
    });

    test('parse correctly converts string to cents', () {
      expect(Money.parse('250.00'), 25000);
      expect(Money.parse('1,250.50'), 125050);
      expect(Money.parse('invalid'), isNull);
    });
  });

  testWidgets('ProfitApp builds within ProviderScope smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: ProfitApp(),
      ),
    );
    expect(find.byType(ProfitApp), findsOneWidget);
  });
}
