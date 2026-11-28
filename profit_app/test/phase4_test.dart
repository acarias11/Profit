import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profit_app/core/widgets/liquid_tank.dart';
import 'package:profit_app/data/models/savings_goal.dart';

void main() {
  group('Savings plan', () {
    final goal = SavingsGoal(
      id: 'goal',
      name: 'Fondo',
      targetCents: 10000,
      savedCents: 250,
      currency: 'HNL',
      deadlineKey: '2026-01-15',
      isPrimary: true,
      archived: false,
      createdAt: DateTime(2025, 12, 18),
    );

    test('calculates remaining weeks and weekly contribution', () {
      final plan = savingsPlanFor(goal, DateTime(2026, 1, 1));

      expect(plan?.weeksRemaining, 2);
      expect(plan?.weeklyCents, 4875);
      expect(plan?.status, 'Atrasado');
    });

    test('reports ahead when saved amount exceeds the expected progress', () {
      final ahead = SavingsGoal(
        id: goal.id,
        name: goal.name,
        targetCents: goal.targetCents,
        savedCents: 6000,
        currency: goal.currency,
        deadlineKey: goal.deadlineKey,
        isPrimary: goal.isPrimary,
        archived: goal.archived,
        createdAt: goal.createdAt,
      );

      expect(savingsPlanFor(ahead, DateTime(2026, 1, 1))?.status, 'Adelantado');
    });

    test('progress stays within the tank range', () {
      expect(goal.progress, 0.025);
      final completed = SavingsGoal(
        id: goal.id,
        name: goal.name,
        targetCents: goal.targetCents,
        savedCents: 12000,
        currency: goal.currency,
        isPrimary: goal.isPrimary,
        archived: goal.archived,
        createdAt: goal.createdAt,
      );

      expect(completed.progress, 1);
    });

    test('does not divide by zero after the deadline', () {
      final plan = savingsPlanFor(goal, DateTime(2026, 1, 16));

      expect(plan?.weeksRemaining, 1);
      expect(plan?.weeklyCents, 9750);
    });
  });

  testWidgets('liquid tank renders the current goal percentage', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: LiquidTank(progress: 0.65))),
      ),
    );

    expect(find.text('65%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
