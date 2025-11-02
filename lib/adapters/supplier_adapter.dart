// lib/adapters/supplier_adapter.dart
import 'package:hive/hive.dart';
import '../models/supplier.dart';

class SupplierAdapter extends TypeAdapter<Supplier> {
  @override
  final int typeId = 4;

  @override
  Supplier read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Supplier(
      id: fields[0] as String,
      name: fields[1] as String,
      phone: fields[2] as String?,
      email: fields[3] as String?,
      address: fields[4] as String?,
      balance: fields[5] as double? ?? 0,
      notes: fields[6] as String?,
      createdAt: fields[7] as DateTime?,
      updatedAt: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Supplier obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.name)
      ..writeByte(2)..write(obj.phone)
      ..writeByte(3)..write(obj.email)
      ..writeByte(4)..write(obj.address)
      ..writeByte(5)..write(obj.balance)
      ..writeByte(6)..write(obj.notes)
      ..writeByte(7)..write(obj.createdAt)
      ..writeByte(8)..write(obj.updatedAt);
  }
}
