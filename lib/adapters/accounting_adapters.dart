// lib/adapters/accounting_adapters.dart
import 'package:hive/hive.dart';
import '../models/accounting_models.dart';

// ─── Adapter for Account ───
class AccountAdapter extends TypeAdapter<Account> {
  @override
  final int typeId = 20;

  @override
  Account read(BinaryReader reader) {
    final fields = <int, dynamic>{};
    final numOfFields = reader.readByte();
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return Account(
      id: fields[0] as String,
      name: fields[1] as String,
      type: fields[2] as String,
      isSystem: fields[3] as bool? ?? false,
      parentId: fields[4] as String?,
      notes: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Account obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.name)
      ..writeByte(2)..write(obj.type)
      ..writeByte(3)..write(obj.isSystem)
      ..writeByte(4)..write(obj.parentId)
      ..writeByte(5)..write(obj.notes);
  }
}

// ─── Adapter for JournalEntryLine ───
class JournalEntryLineAdapter extends TypeAdapter<JournalEntryLine> {
  @override
  final int typeId = 21;

  @override
  JournalEntryLine read(BinaryReader reader) {
    final fields = <int, dynamic>{};
    final numOfFields = reader.readByte();
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return JournalEntryLine(
      accountId: fields[0] as String,
      debit: fields[1] as double? ?? 0.0,
      credit: fields[2] as double? ?? 0.0,
      partyId: fields[3] as String?,
      note: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, JournalEntryLine obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)..write(obj.accountId)
      ..writeByte(1)..write(obj.debit)
      ..writeByte(2)..write(obj.credit)
      ..writeByte(3)..write(obj.partyId)
      ..writeByte(4)..write(obj.note);
  }
}

// ─── Adapter for JournalEntry ───
class JournalEntryAdapter extends TypeAdapter<JournalEntry> {
  @override
  final int typeId = 22;

  @override
  JournalEntry read(BinaryReader reader) {
    final fields = <int, dynamic>{};
    final numOfFields = reader.readByte();
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return JournalEntry(
      id: fields[0] as String,
      date: DateTime.fromMillisecondsSinceEpoch(fields[1] as int),
      referenceType: fields[2] as String,
      referenceId: fields[3] as String,
      description: fields[4] as String,
      lines: (fields[5] as List).cast<JournalEntryLine>(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[6] as int),
    );
  }

  @override
  void write(BinaryWriter writer, JournalEntry obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.date.millisecondsSinceEpoch)
      ..writeByte(2)..write(obj.referenceType)
      ..writeByte(3)..write(obj.referenceId)
      ..writeByte(4)..write(obj.description)
      ..writeByte(5)..write(obj.lines)
      ..writeByte(6)..write(obj.createdAt.millisecondsSinceEpoch);
  }
}