class BoxTransaction {
  final String id;
  final DateTime date;
  final String type;
  final double amount;
  final String source;
  final String? referenceId;
  final String? note;
  final String? partyName;

  BoxTransaction({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.source,
    this.referenceId,
    this.note,
    this.partyName,
  });

  double get netAmount => type == 'in' ? amount : -amount;

  // ✅ تحويل لـ JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.millisecondsSinceEpoch,
    'type': type,
    'amount': amount,
    'source': source,
    'referenceId': referenceId,
    'note': note,
    'partyName': partyName,
  };

  // ✅ استرجاع من JSON
  factory BoxTransaction.fromJson(Map<String, dynamic> json) => BoxTransaction(
    id: json['id'] as String,
    date: DateTime.fromMillisecondsSinceEpoch(json['date'] as int),
    type: json['type'] as String,
    amount: (json['amount'] as num).toDouble(),
    source: json['source'] as String,
    referenceId: json['referenceId'] as String?,
    note: json['note'] as String?,
    partyName: json['partyName'] as String?,
  );
}
