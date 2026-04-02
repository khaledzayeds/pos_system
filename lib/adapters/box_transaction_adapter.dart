// lib/adapters/box_transaction_adapter.dart

import 'package:hive/hive.dart';
import '../models/box_transaction.dart';

class BoxTransactionAdapter extends TypeAdapter<BoxTransaction> {
  @override
  final int typeId = 8;

  @override
  BoxTransaction read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    
    return BoxTransaction(
      id: fields[0] as String,
      date: DateTime.fromMillisecondsSinceEpoch(fields[1] as int),
      type: fields[2] as String,
      amount: (fields[3] as num).toDouble(),
      source: fields[4] as String,
      referenceId: fields[5] as String?,
      note: fields[6] as String?,
      partyName: fields[7] as String?,
      // ✅ أمان تام للداتا القديمة: لو الحقل رقم 8 مش موجود، هياخد القيمة الافتراضية
      accountId: fields[8] as String? ?? 'main_cash', 
    );
  }

  @override
  void write(BinaryWriter writer, BoxTransaction obj) {
    writer
      ..writeByte(9)  // ✅ عدد الحقول زاد بقى 9 بدل 8
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date.millisecondsSinceEpoch)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.source)
      ..writeByte(5)
      ..write(obj.referenceId)
      ..writeByte(6)
      ..write(obj.note)
      ..writeByte(7)
      ..write(obj.partyName)
      ..writeByte(8)  // ✅ الحقل الجديد
      ..write(obj.accountId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoxTransactionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}