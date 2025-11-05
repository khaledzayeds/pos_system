// lib/models/payment.dart

/// نموذج قيد مالي (سند قبض/صرف) يُخزن في Hive عبر Adapter يدوي.
/// يدعم ربط القيد بفاتورة اختيارياً، وبطرف (عميل/مورد) أو عام بدون طرف.
class Payment {
  /// معرّف فريد (يفضل uuid).
  final String id;

  /// تاريخ القيد.
  final DateTime date;

  /// نوع القيد: 'receipt' (سند قبض) أو 'payment' (سند صرف).
  final String type;

  /// نوع الطرف: 'customer' | 'supplier' | 'general'.
  final String partyType;

  /// معرّف الطرف (اختياري عند 'general').
  final String? partyId;

  /// طريقة الدفع: 'cash' | 'bank'.
  final String method;

  /// المبلغ (موجب دائماً).
  final double amount;

  /// ملاحظة اختيارية.
  final String? note;

  /// ربط اختياري بفاتورة.
  final String? invoiceId;

  Payment({
    required this.id,
    required this.date,
    required this.type,
    required this.partyType,
    this.partyId,
    required this.method,
    required this.amount,
    this.note,
    this.invoiceId,
  }) {
    _validate();
  }

  /// ثوابت آمنة للاستخدام بدلاً من النصوص السائبة.
  static const String typeReceipt = 'receipt'; // سند قبض
  static const String typePayment = 'payment'; // سند صرف

  static const String partyCustomer = 'customer';
  static const String partySupplier = 'supplier';
  static const String partyGeneral = 'general';

  static const String methodCash = 'cash';
  static const String methodBank = 'bank';

  /// تحقق أساسي لضمان سلامة البيانات.
  void _validate() {
    if (amount.isNaN || amount.isInfinite || amount <= 0) {
      throw ArgumentError('Payment.amount must be > 0');
    }
    if (type != typeReceipt && type != typePayment) {
      throw ArgumentError("Payment.type must be 'receipt' or 'payment'");
    }
    if (partyType != partyCustomer &&
        partyType != partySupplier &&
        partyType != partyGeneral) {
      throw ArgumentError("Payment.partyType must be 'customer'|'supplier'|'general'");
    }
    if (method != methodCash && method != methodBank) {
      throw ArgumentError("Payment.method must be 'cash' or 'bank'");
    }
    if (partyType == partyGeneral && partyId != null && partyId!.isNotEmpty == true) {
      // عام لا يحتاج partyId، لكن نسمح بالقيمة الفارغة فقط.
    }
    if (partyType != partyGeneral && (partyId == null || partyId!.isEmpty)) {
      throw ArgumentError('Payment.partyId is required for customer/supplier');
    }
  }

  /// نسخ مع تعديل حقول محددة.
  Payment copyWith({
    String? id,
    DateTime? date,
    String? type,
    String? partyType,
    String? partyId,
    String? method,
    double? amount,
    String? note,
    String? invoiceId,
  }) {
    return Payment(
      id: id ?? this.id,
      date: date ?? this.date,
      type: type ?? this.type,
      partyType: partyType ?? this.partyType,
      partyId: partyId ?? this.partyId,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      invoiceId: invoiceId ?? this.invoiceId,
    );
  }

  /// تحويل إلى خريطة (مفيد للتصدير/التقارير).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'type': type,
      'partyType': partyType,
      'partyId': partyId,
      'method': method,
      'amount': amount,
      'note': note,
      'invoiceId': invoiceId,
    };
  }

  /// إنشاء من خريطة.
  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as String,
      date: DateTime.parse(map['date'] as String),
      type: map['type'] as String,
      partyType: map['partyType'] as String,
      partyId: map['partyId'] as String?,
      method: map['method'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      invoiceId: map['invoiceId'] as String?,
    );
  }
}
