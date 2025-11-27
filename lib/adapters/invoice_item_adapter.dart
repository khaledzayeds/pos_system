// lib/adapters/invoice_item_adapter.dart
import 'package:hive/hive.dart';
import '../models/invoice_item.dart';

class InvoiceItemAdapter extends TypeAdapter<InvoiceItem> {
  @override
  final int typeId = 4; // لازم يطابق الموديل

  @override
  InvoiceItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    // معالجة آمنة للـ costPrice
    double costPrice = 0.0;
    if (fields[7] != null) {
      final value = fields[7];
      if (value is double) {
        costPrice = value;
      } else if (value is int) {
        costPrice = value.toDouble();
      } else {
        costPrice = double.tryParse(value.toString()) ?? 0.0;
      }
    }

    return InvoiceItem(
      id: fields[0] as String,
      invoiceId: fields[1] as String,
      productId: fields[2] as String,
      productName: fields[3] as String?,
      quantity: fields[4] as int,
      price: fields[5] as double,
      amount: fields[6] as double,
      costPrice: costPrice,
    );
  }

  @override
  void write(BinaryWriter writer, InvoiceItem obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.invoiceId)
      ..writeByte(2)
      ..write(obj.productId)
      ..writeByte(3)
      ..write(obj.productName)
      ..writeByte(4)
      ..write(obj.quantity)
      ..writeByte(5)
      ..write(obj.price)
      ..writeByte(6)
      ..write(obj.amount)
      ..writeByte(7)
      ..write(obj.costPrice);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
