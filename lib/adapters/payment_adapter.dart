// lib/adapters/payment_adapter.dart
import 'package:hive/hive.dart';
import '../models/payment.dart';

class PaymentAdapter extends TypeAdapter<Payment> {
  @override
  final int typeId = 5;

  @override
  Payment read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Payment(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      personId: fields[2] as String,
      personName: fields[3] as String,
      type: fields[4] as String,
      amount: fields[5] as double,
      paymentMethod: fields[6] as String,
      notes: fields[7] as String?,
      createdAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Payment obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.date)
      ..writeByte(2)..write(obj.personId)
      ..writeByte(3)..write(obj.personName)
      ..writeByte(4)..write(obj.type)
      ..writeByte(5)..write(obj.amount)
      ..writeByte(6)..write(obj.paymentMethod)
      ..writeByte(7)..write(obj.notes)
      ..writeByte(8)..write(obj.createdAt);
  }
}
