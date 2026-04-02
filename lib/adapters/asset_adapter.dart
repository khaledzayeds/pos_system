// lib/models/asset_adapter.dart
import 'package:hive/hive.dart';
import '../models/asset.dart';

class AssetAdapter extends TypeAdapter<Asset> {
  @override
  final int typeId = 11;

  @override
  Asset read(BinaryReader reader) {
    return Asset(
      id:               reader.readString(),
      name:             reader.readString(),
      cost:             reader.readDouble(),
      usefulLifeMonths: reader.readInt(),
      purchaseDate:     DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      notes:            reader.read() as String?,
      category:         reader.read() as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Asset obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeDouble(obj.cost);
    writer.writeInt(obj.usefulLifeMonths);
    writer.writeInt(obj.purchaseDate.millisecondsSinceEpoch);
    writer.write(obj.notes);
    writer.write(obj.category);
  }
}
