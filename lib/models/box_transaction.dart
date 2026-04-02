// lib/models/box_transaction.dart

class BoxTransaction {
  final String id;
  final DateTime date;
  final String type;
  final double amount;
  final String source;
  final String? referenceId;
  final String? note;
  final String? partyName;
  final String accountId; // ✅ الحقل الجديد (اسم الخزنة أو البنك)

  BoxTransaction({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.source,
    this.referenceId,
    this.note,
    this.partyName,
    this.accountId = 'main_cash', // قيمة افتراضية عشان لو نسينا نمرره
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
    'accountId': accountId, // حفظ الحقل الجديد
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
    // ✅ لو الداتا قديمة ومفيهاش الحقل ده، هيعتبرها الخزينة الرئيسية أوتوماتيك
    accountId: json['accountId'] as String? ?? 'main_cash', 
  );
}