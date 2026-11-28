class BudgetEnvelope {
  const BudgetEnvelope({
    required this.id,
    required this.categoryId,
    required this.monthKey,
    required this.limitCents,
    required this.currency,
  });

  final String id;
  final String categoryId;
  final String monthKey;
  final int limitCents;
  final String currency;

  factory BudgetEnvelope.fromFirestore(Map<String, dynamic> data, String id) {
    return BudgetEnvelope(
      id: id,
      categoryId: data['categoryId'] as String,
      monthKey: data['monthKey'] as String,
      limitCents: (data['limitCents'] as num).toInt(),
      currency: data['currency'] as String? ?? 'HNL',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'categoryId': categoryId,
    'monthKey': monthKey,
    'limitCents': limitCents,
    'currency': currency,
  };
}
