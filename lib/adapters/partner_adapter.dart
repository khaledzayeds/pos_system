import 'package:hive/hive.dart';
import '../models/partner.dart';

class PartnerAdapter extends TypeAdapter<Partner> {
  @override
  final int typeId = 10;

  @override
  Partner read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Partner(
      id:                   fields[0]?.toString() ?? '',
      name:                 fields[1]?.toString() ?? '',
      managementPercent:    _toDouble(fields[2]),
      profitPercent:        _toDouble(fields[3]),
      isManager:            fields[4] == true,
      createdAt: fields[5] is DateTime
          ? fields[5] as DateTime
          : DateTime.tryParse(fields[5]?.toString() ?? '') ?? DateTime.now(),
      capitalBalance:      fields.containsKey(6) ? _toDouble(fields[6]) : 0.0,
      accumulatedProfit:   fields.containsKey(7) ? _toDouble(fields[7]) : 0.0, // ← جديد
    );
  }

  @override
  void write(BinaryWriter writer, Partner obj) {
    writer.writeByte(8); // ← عدد الـ fields أصبح 8
    writer
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.managementPercent)
      ..writeByte(3)
      ..write(obj.profitPercent)
      ..writeByte(4)
      ..write(obj.isManager)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.capitalBalance)
      ..writeByte(7)
      ..write(obj.accumulatedProfit); // ← جديد
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }
}
