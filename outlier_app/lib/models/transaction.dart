class Transaction {
  final String id;
  final String accountId;
  final double amount;
  final DateTime timestamp;
  const Transaction({
    required this.id,
    required this.accountId,
    required this.amount,
    required this.timestamp,
  });

  factory Transaction.fromJson(Map<String, dynamic> j) => Transaction(
        id: '${j['id']}',
        accountId: '${j['account_id']}',
        amount: (j['amount'] as num).toDouble(),
        timestamp: DateTime.parse('${j['timestamp']}'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'account_id': accountId,
        'amount': amount,
        'timestamp': timestamp.toIso8601String(),
      };
}
