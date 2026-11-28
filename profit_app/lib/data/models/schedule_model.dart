import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/schedule_rules.dart';

/// Modelo para transacciones recurrentes y suscripciones: users/{uid}/schedules/{scheduleId}
/// Especificación exacta: Arquitectura_Firebase.md §3.5
class ScheduleModel {
  final String id;
  final String type; // 'income' | 'expense' | 'subscription'
  final String name; // Ej: "Netflix", "Salario"
  final int amountCents;
  final String currency;
  final String mode; // 'fixed' | 'variable'
  final String? categoryId;
  final String? contextId;
  final ScheduleRule rule;
  final String startDate; // dateKey "YYYY-MM-DD"
  final String? endDate;
  final DateTime nextDate; // Timestamp a las 12:00 local
  final String nextDateKey; // "YYYY-MM-DD"
  final bool active;
  final int? reminderDaysBefore; // 1 a 3. Solo para subscription
  final String? lastReminderForKey;
  final DateTime? lastUsedAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScheduleModel({
    required this.id,
    required this.type,
    required this.name,
    required this.amountCents,
    required this.currency,
    this.mode = 'fixed',
    this.categoryId,
    this.contextId,
    required this.rule,
    required this.startDate,
    this.endDate,
    required this.nextDate,
    required this.nextDateKey,
    this.active = true,
    this.reminderDaysBefore,
    this.lastReminderForKey,
    this.lastUsedAt,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScheduleModel.create({
    required String id,
    required String type,
    required String name,
    required int amountCents,
    required String currency,
    String mode = 'fixed',
    String? categoryId,
    String? contextId,
    required ScheduleRule rule,
    String? startDate,
    String? endDate,
    int? reminderDaysBefore,
    String? note,
  }) {
    final now = DateTime.now();
    final start = startDate ?? DateKeys.todayKey();
    final nextKey = ScheduleRules.nextOccurrence(rule, ScheduleRules.addDays(start, -1));
    final nextDateTime = DateKeys.noonLocal(nextKey);

    return ScheduleModel(
      id: id,
      type: type,
      name: name,
      amountCents: amountCents,
      currency: currency,
      mode: mode,
      categoryId: categoryId,
      contextId: contextId,
      rule: rule,
      startDate: start,
      endDate: endDate,
      nextDate: nextDateTime,
      nextDateKey: nextKey,
      active: true,
      reminderDaysBefore: reminderDaysBefore,
      note: note,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory ScheduleModel.fromFirestore(Map<String, dynamic> data, String id) {
    final nextDateTs = data['nextDate'] as Timestamp?;
    final nextDateKey = (data['nextDateKey'] as String?) ?? DateKeys.todayKey();

    return ScheduleModel(
      id: id,
      type: (data['type'] as String?) ?? 'subscription',
      name: (data['name'] as String?) ?? '',
      amountCents: (data['amountCents'] as num?)?.toInt() ?? 0,
      currency: (data['currency'] as String?) ?? 'HNL',
      mode: (data['mode'] as String?) ?? 'fixed',
      categoryId: data['categoryId'] as String?,
      contextId: data['contextId'] as String?,
      rule: ScheduleRule.fromMap(
        (data['rule'] as Map<String, dynamic>?) ?? {'type': 'monthly', 'days': [1]},
      ),
      startDate: (data['startDate'] as String?) ?? nextDateKey,
      endDate: data['endDate'] as String?,
      nextDate: nextDateTs?.toDate() ?? DateKeys.noonLocal(nextDateKey),
      nextDateKey: nextDateKey,
      active: (data['active'] as bool?) ?? true,
      reminderDaysBefore: (data['reminderDaysBefore'] as num?)?.toInt(),
      lastReminderForKey: data['lastReminderForKey'] as String?,
      lastUsedAt: (data['lastUsedAt'] as Timestamp?)?.toDate(),
      note: data['note'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'type': type,
      'name': name,
      'amountCents': amountCents,
      'currency': currency,
      'mode': mode,
      if (categoryId != null) 'categoryId': categoryId,
      if (contextId != null) 'contextId': contextId,
      'rule': rule.toMap(),
      'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
      'nextDate': Timestamp.fromDate(nextDate),
      'nextDateKey': nextDateKey,
      'active': active,
      if (reminderDaysBefore != null) 'reminderDaysBefore': reminderDaysBefore,
      if (lastReminderForKey != null) 'lastReminderForKey': lastReminderForKey,
      if (lastUsedAt != null) 'lastUsedAt': Timestamp.fromDate(lastUsedAt!),
      if (note != null && note!.isNotEmpty) 'note': note,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  ScheduleModel copyWith({
    String? name,
    int? amountCents,
    bool? active,
    String? nextDateKey,
    DateTime? nextDate,
  }) {
    return ScheduleModel(
      id: id,
      type: type,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      currency: currency,
      mode: mode,
      categoryId: categoryId,
      contextId: contextId,
      rule: rule,
      startDate: startDate,
      endDate: endDate,
      nextDate: nextDate ?? this.nextDate,
      nextDateKey: nextDateKey ?? this.nextDateKey,
      active: active ?? this.active,
      reminderDaysBefore: reminderDaysBefore,
      lastReminderForKey: lastReminderForKey,
      lastUsedAt: lastUsedAt,
      note: note,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
