// lib/adapters/invoice_adapter.dart
import 'package:hive/hive.dart';
import '../models/invoice.dart';

class InvoiceAdapter extends TypeAdapter<Invoice> {
  @override
  final int typeId = 2;

  @override
  Invoice read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Invoice(
      id: fields[0] as String,
      invoiceNo: fields[1] as int,
      date: fields[2] as DateTime,
      customerId: fields[3] as String,
      customerName: fields[4] as String?,
      type: fields[5] as String,
      subtotal: fields[6] as double,
      discount: fields[7] as double? ?? 0,
      tax: fields[8] as double? ?? 0,
      total: fields[9] as double,
      notes: fields[10] as String?,
      createdAt: fields[11] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Invoice obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.invoiceNo)
      ..writeByte(2)..write(obj.date)
      ..writeByte(3)..write(obj.customerId)
      ..writeByte(4)..write(obj.customerName)
      ..writeByte(5)..write(obj.type)
      ..writeByte(6)..write(obj.subtotal)
      ..writeByte(7)..write(obj.discount)
      ..writeByte(8)..write(obj.tax)
      ..writeByte(9)..write(obj.total)
      ..writeByte(10)..write(obj.notes)
      ..writeByte(11)..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
