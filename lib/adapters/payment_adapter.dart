// lib/adapters/payment_adapter.dart

import 'package:hive/hive.dart';
import '../models/payment.dart';

/// Adapter يدوي لكائن Payment متوافق مع أسلوب Hive المعتمد في المشروع.
class PaymentAdapter extends TypeAdapter<Payment> {
  // اختر رقماً ثابتاً وغير مستخدم لبقية الموديلات.
  @override
  final int typeId = 7;

  @override
  Payment read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      final key = reader.readByte();
      fields[key] = reader.read();
    }
    return Payment(
      id: fields[0] as String,
      date: DateTime.fromMillisecondsSinceEpoch(fields[1] as int),
      type: fields[2] as String,            // 'receipt' | 'payment'
      partyType: fields[3] as String,       // 'customer' | 'supplier' | 'general'
      partyId: fields[4] as String?,        // nullable
      method: fields[5] as String,          // 'cash' | 'bank'
      amount: (fields[6] as num).toDouble(),
      note: fields[7] as String?,           // nullable
      invoiceId: fields[8] as String?,      // nullable
    );
  }

  @override
  void write(BinaryWriter writer, Payment obj) {
    writer
      ..writeByte(9)            // عدد الحقول المكتوبة أدناه
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date.millisecondsSinceEpoch)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.partyType)
      ..writeByte(4)
      ..write(obj.partyId)
      ..writeByte(5)
      ..write(obj.method)
      ..writeByte(6)
      ..write(obj.amount)
      ..writeByte(7)
      ..write(obj.note)
      ..writeByte(8)
      ..write(obj.invoiceId);
  }
}
