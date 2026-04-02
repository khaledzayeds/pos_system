// lib/adapters/expense_adapter.dart
import 'package:hive/hive.dart';
import '../models/expense.dart';

class ExpenseAdapter extends TypeAdapter<Expense> {
  @override
  final int typeId = 7;

  @override
  Expense read(BinaryReader reader) {
    return Expense(
      id: reader.readString(),
      date: DateTime.parse(reader.readString()),
      category: reader.readString(),
      amount: reader.readDouble(),
      note: reader.readString(),
      createdAt: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, Expense obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.date.toIso8601String());
    writer.writeString(obj.category);
    writer.writeDouble(obj.amount);
    writer.writeString(obj.note ?? '');
    writer.writeString(obj.createdAt.toIso8601String());
  }
}
