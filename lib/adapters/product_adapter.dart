import 'package:hive/hive.dart';
import '../models/product.dart';

class ProductAdapter extends TypeAdapter<Product> {
  @override
  final int typeId = 0;

  @override
  Product read(BinaryReader reader) {
    final map = reader.readMap();
    return Product.fromMap(Map<String, dynamic>.from(map));
  }

  @override
  void write(BinaryWriter writer, Product obj) {
    writer.writeMap(obj.toMap());
  }
}
