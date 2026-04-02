import 'package:hive/hive.dart';
import '../models/product.dart';

class ProductAdapter extends TypeAdapter<Product> {
  @override
  final int typeId = 0;

  @override
  Product read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    
    return Product(
      id: fields[0] as String? ?? '',
      name: fields[1] as String? ?? '',
      barcode: fields[2] as String?,
      category: fields[3] as String?,
      quantity: fields[4] as int? ?? 0,
      purchasePrice: (fields[5] as num?)?.toDouble() ?? 0.0,
      salePrice: (fields[6] as num?)?.toDouble() ?? 0.0,
      wholesalePrice: (fields[7] as num?)?.toDouble() ?? 0.0,
      unit: fields[8] as String?,
      minStock: fields[9] as int? ?? 5,
      notes: fields[10] as String?,
      createdAt: fields[11] as DateTime?,
      updatedAt: fields[12] as DateTime?,
      type: fields[13] as String? ?? 'inventory',
      isAutoBarcode: fields[14] as bool? ?? false,
      imagePath: fields[15] as String?,
      linkedAccountId: fields[16] as String?, // 🔴 قراءة الحقل الجديد
    );
  }

  @override
  void write(BinaryWriter writer, Product obj) {
    writer
      ..writeByte(17) // 🔴 زيادة عدد الحقول لـ 17
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.name)
      ..writeByte(2)..write(obj.barcode)
      ..writeByte(3)..write(obj.category)
      ..writeByte(4)..write(obj.quantity)
      ..writeByte(5)..write(obj.purchasePrice)
      ..writeByte(6)..write(obj.salePrice)
      ..writeByte(7)..write(obj.wholesalePrice)
      ..writeByte(8)..write(obj.unit)
      ..writeByte(9)..write(obj.minStock)
      ..writeByte(10)..write(obj.notes)
      ..writeByte(11)..write(obj.createdAt)
      ..writeByte(12)..write(obj.updatedAt)
      ..writeByte(13)..write(obj.type)
      ..writeByte(14)..write(obj.isAutoBarcode)
      ..writeByte(15)..write(obj.imagePath)
      ..writeByte(16)..write(obj.linkedAccountId); // 🔴 كتابة الحقل الجديد
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}