import 'package:hive/hive.dart';
import '../models/invoice_item.dart';

class InvoiceItemAdapter extends TypeAdapter<InvoiceItem> {
  @override
  final int typeId = 3; // تأكد إن الـ typeId ده فريد ومش مستخدم لأي موديل تاني

  @override
  InvoiceItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }

    // معالجة آمنة للأرقام عشان لو جاية String أو int متعملش كراش
    double toDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    return InvoiceItem(
      id: fields[0] as String? ?? '',
      invoiceId: fields[1] as String? ?? '',
      productId: fields[2] as String? ?? '',
      productName: fields[3] as String?,
      quantity: fields[4] as int? ?? 0,
      price: toDouble(fields[5]),
      amount: toDouble(fields[6]),
      costPrice: toDouble(fields[7]),
      description: fields[8] as String?, // ✅ قراءة الوصف
    );
  }

  @override
  void write(BinaryWriter writer, InvoiceItem obj) {
    writer
      ..writeByte(9) // عدد الحقول أصبح 9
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
      ..write(obj.costPrice)
      ..writeByte(8)
      ..write(obj.description); // ✅ كتابة الوصف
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
