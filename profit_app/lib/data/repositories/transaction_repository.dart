import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';

class TransactionRepository {
  TransactionRepository._();
  static final TransactionRepository instance = TransactionRepository._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _db.collection('users').doc(uid).collection('transactions');

  /// Registra una nueva transacción en Firestore y retorna su ID.
  Future<String> createTransaction(String uid, TransactionModel tx) async {
    final docRef = tx.id.isNotEmpty
        ? _collection(uid).doc(tx.id)
        : _collection(uid).doc();

    await docRef.set(tx.toFirestore());
    return docRef.id;
  }

  /// Escucha las transacciones de un mes determinado (ej: "2026-11").
  /// Ordenadas por fecha descendente.
  Stream<List<TransactionModel>> watchTransactionsByMonth(
    String uid,
    String monthKey,
  ) {
    return _collection(
      uid,
    ).where('monthKey', isEqualTo: monthKey).snapshots().map((snap) {
      final transactions = snap.docs
          .map((d) => TransactionModel.fromFirestore(d.data(), d.id))
          .toList();
      transactions.sort((a, b) => b.dateKey.compareTo(a.dateKey));
      return transactions;
    });
  }

  /// Escucha transacciones entre un rango de fechas.
  Stream<List<TransactionModel>> watchTransactionsByRange(
    String uid,
    DateTime start,
    DateTime end,
  ) {
    return _collection(uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TransactionModel.fromFirestore(d.data(), d.id))
              .toList(),
        );
  }

  /// Escucha transacciones generadas por programaciones/suscripciones (para total acumulado T28).
  Stream<List<TransactionModel>> watchScheduledTransactions(String uid) {
    return _collection(uid)
        .where('scheduleId', isNull: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => TransactionModel.fromFirestore(d.data(), d.id))
            .toList());
  }

  /// Actualiza una transacción existente.
  Future<void> updateTransaction(String uid, TransactionModel tx) async {
    await _collection(uid).doc(tx.id).update({
      'type': tx.type,
      'amountCents': tx.amountCents,
      'currency': tx.currency,
      'categoryId': tx.categoryId,
      'contextId': tx.contextId,
      'note': tx.note,
      'date': Timestamp.fromDate(tx.date),
      'dateKey': tx.dateKey,
      'monthKey': tx.monthKey,
      'weekKey': tx.weekKey,
      'status': tx.status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Elimina una transacción.
  Future<void> deleteTransaction(String uid, String txId) async {
    await _collection(uid).doc(txId).delete();
  }
}
