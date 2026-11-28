import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/date_keys.dart';

/// Modelo de Transacción (Gasto o Ingreso).
/// Colección: users/{uid}/transactions/{txId}
class TransactionModel {
  final String id;
  final String type; // "expense" | "income"
  final int amountCents; // Siempre int centavos (ej: L 250.00 = 25000)
  final String currency; // "HNL" | "USD"
  final String categoryId;
  final String? contextId;
  final String? note;
  final DateTime date;
  final String dateKey; // "YYYY-MM-DD"
  final String monthKey; // "YYYY-MM"
  final String weekKey; // "YYYY-Www"
  final String source; // "manual" | "ai" | "ocr" | "schedule"
  final String status; // "confirmed" | "pending"
  final String? scheduleId;
  final String? receiptPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.currency,
    required this.categoryId,
    this.contextId,
    this.note,
    required this.date,
    required this.dateKey,
    required this.monthKey,
    required this.weekKey,
    this.source = 'manual',
    this.status = 'confirmed',
    this.scheduleId,
    this.receiptPath,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TransactionModel.create({
    required String id,
    required String type,
    required int amountCents,
    required String currency,
    required String categoryId,
    String? contextId,
    String? note,
    DateTime? date,
    String source = 'manual',
    String status = 'confirmed',
    String? scheduleId,
    String? receiptPath,
  }) {
    final now = DateTime.now();
    final txDate = date ?? now;
    return TransactionModel(
      id: id,
      type: type,
      amountCents: amountCents,
      currency: currency,
      categoryId: categoryId,
      contextId: contextId,
      note: note,
      date: txDate,
      dateKey: DateKeys.dateKey(txDate),
      monthKey: DateKeys.monthKey(txDate),
      weekKey: DateKeys.weekKey(txDate),
      source: source,
      status: status,
      scheduleId: scheduleId,
      receiptPath: receiptPath,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory TransactionModel.fromFirestore(Map<String, dynamic> data, String id) {
    final dateTs = data['date'] as Timestamp?;
    final date = dateTs?.toDate() ?? DateTime.now();
    final dateKey = (data['dateKey'] as String?) ?? DateKeys.dateKey(date);
    final monthKey = (data['monthKey'] as String?) ?? DateKeys.monthKey(date);
    final weekKey = (data['weekKey'] as String?) ?? DateKeys.weekKey(date);

    return TransactionModel(
      id: id,
      type: (data['type'] as String?) ?? 'expense',
      amountCents: (data['amountCents'] as num?)?.toInt() ?? 0,
      currency: (data['currency'] as String?) ?? 'HNL',
      categoryId: (data['categoryId'] as String?) ?? '',
      contextId: data['contextId'] as String?,
      note: data['note'] as String?,
      date: date,
      dateKey: dateKey,
      monthKey: monthKey,
      weekKey: weekKey,
      source: (data['source'] as String?) ?? 'manual',
      status: (data['status'] as String?) ?? 'confirmed',
      scheduleId: data['scheduleId'] as String?,
      receiptPath: data['receiptPath'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'type': type,
      'amountCents': amountCents,
      'currency': currency,
      'categoryId': categoryId,
      if (contextId != null) 'contextId': contextId,
      if (note != null && note!.isNotEmpty) 'note': note,
      'date': Timestamp.fromDate(date),
      'dateKey': dateKey,
      'monthKey': monthKey,
      'weekKey': weekKey,
      'source': source,
      'status': status,
      if (scheduleId != null) 'scheduleId': scheduleId,
      if (receiptPath != null) 'receiptPath': receiptPath,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
