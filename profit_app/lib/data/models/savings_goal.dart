import 'package:cloud_firestore/cloud_firestore.dart';

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetCents,
    required this.savedCents,
    required this.currency,
    required this.isPrimary,
    required this.archived,
    required this.createdAt,
    this.deadlineKey,
    this.icon,
    this.colorHex,
  });

  final String id;
  final String name;
  final int targetCents;
  final int savedCents;
  final String currency;
  final String? deadlineKey;
  final bool isPrimary;
  final String? icon;
  final String? colorHex;
  final bool archived;
  final DateTime createdAt;

  double get progress => targetCents <= 0
      ? 0
      : (savedCents / targetCents).clamp(0.0, 1.0).toDouble();

  factory SavingsGoal.fromFirestore(Map<String, dynamic> data, String id) {
    return SavingsGoal(
      id: id,
      name: data['name'] as String,
      targetCents: (data['targetCents'] as num).toInt(),
      savedCents: (data['savedCents'] as num?)?.toInt() ?? 0,
      currency: data['currency'] as String? ?? 'HNL',
      deadlineKey: data['deadlineKey'] as String?,
      isPrimary: data['isPrimary'] as bool? ?? false,
      icon: data['icon'] as String?,
      colorHex: data['colorHex'] as String?,
      archived: data['archived'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'targetCents': targetCents,
    'savedCents': savedCents,
    'currency': currency,
    if (deadlineKey != null) 'deadlineKey': deadlineKey,
    'isPrimary': isPrimary,
    if (icon != null) 'icon': icon,
    if (colorHex != null) 'colorHex': colorHex,
    'archived': archived,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class SavingsPlan {
  const SavingsPlan({
    required this.weeksRemaining,
    required this.weeklyCents,
    required this.status,
  });

  final int weeksRemaining;
  final int weeklyCents;
  final String status;
}

SavingsPlan? savingsPlanFor(SavingsGoal goal, DateTime today) {
  final deadlineKey = goal.deadlineKey;
  if (deadlineKey == null) return null;

  final deadlineParts = deadlineKey.split('-').map(int.parse).toList();
  final deadline = DateTime.utc(
    deadlineParts[0],
    deadlineParts[1],
    deadlineParts[2],
  );
  final todayUtc = DateTime.utc(today.year, today.month, today.day);
  final daysRemaining = deadline.difference(todayUtc).inDays;
  final weeksRemaining = (daysRemaining / 7).ceil().clamp(1, 1000000).toInt();
  final remainingCents = (goal.targetCents - goal.savedCents).clamp(
    0,
    goal.targetCents,
  );

  final start = DateTime.utc(
    goal.createdAt.year,
    goal.createdAt.month,
    goal.createdAt.day,
  );
  final totalDays = deadline.difference(start).inDays;
  final elapsedDays = todayUtc.difference(start).inDays;
  final expectedCents = totalDays <= 0
      ? goal.targetCents
      : (goal.targetCents * (elapsedDays / totalDays))
            .round()
            .clamp(0, goal.targetCents)
            .toInt();
  final status = goal.savedCents > expectedCents
      ? 'Adelantado'
      : goal.savedCents == expectedCents
      ? 'Al día'
      : 'Atrasado';

  return SavingsPlan(
    weeksRemaining: weeksRemaining,
    weeklyCents: (remainingCents / weeksRemaining).ceil(),
    status: status,
  );
}
