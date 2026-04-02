import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/product.dart';
import '../models/customer.dart';
import '../models/supplier.dart';
import '../models/invoice.dart';
import '../models/expense.dart';
import '../models/asset.dart';
import '../models/payment.dart';
import '../models/partner.dart';
import '../models/invoice_item.dart';
import '../models/accounting_models.dart'; 

class BackupService {
  static const List<String> boxNames = [
    'products',
    'customers',
    'suppliers',
    'invoices',
    'invoiceitems',
    'expenses',
    'box',
    'partners',
    'partnercapitallog',
    'payments',
    'assets',
    'settings',
    'accounts',         
    'journal_entries',  
  ];

  static Future<Box> _getBoxSafe(String boxName) async {
    if (Hive.isBoxOpen(boxName)) {
      switch (boxName) {
        case 'accounts': return Hive.box<Account>(boxName);
        case 'journal_entries': return Hive.box<JournalEntry>(boxName);
        case 'assets': return Hive.box<Asset>(boxName);
        case 'payments': return Hive.box<Payment>(boxName);
        case 'expenses': return Hive.box<Expense>(boxName);
        default: return Hive.box(boxName);
      }
    } else {
      switch (boxName) {
        case 'accounts': return await Hive.openBox<Account>(boxName);
        case 'journal_entries': return await Hive.openBox<JournalEntry>(boxName);
        case 'assets': return await Hive.openBox<Asset>(boxName);
        case 'payments': return await Hive.openBox<Payment>(boxName);
        case 'expenses': return await Hive.openBox<Expense>(boxName);
        default: return await Hive.openBox(boxName);
      }
    }
  }

  static Future<String?> createBackup() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${appDir.path}/backups');

      if (!backupDir.existsSync()) {
        backupDir.createSync(recursive: true);
      }

      final backupData = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'app': 'Meezan',
        'version': '2.1',
      };

      for (final boxName in boxNames) {
        try {
          final box = await _getBoxSafe(boxName);
          final items = <dynamic>[];

          for (final key in box.keys) {
            final value = box.get(key);
            final serialized = _serializeObject(value, key.toString());
            if (serialized != null) items.add(serialized);
          }

          backupData[boxName] = items;
        } catch (e) {
          debugPrint('Backup error in $boxName: $e');
          backupData[boxName] = [];
        }
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFile = File('${backupDir.path}/meezan_backup_$timestamp.json');
      await backupFile.writeAsString(jsonEncode(backupData), encoding: utf8);

      return backupFile.path;
    } catch (e) {
      debugPrint('createBackup error: $e');
      return null;
    }
  }

  static Future<bool> restoreBackup({String? filePath}) async {
    try {
      String? path = filePath;

      if (path == null) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
          dialogTitle: 'اختر ملف النسخة الاحتياطية',
        );
        if (result == null || result.files.single.path == null) return false;
        path = result.files.single.path!;
      }

      final backupFile = File(path);
      if (!backupFile.existsSync()) return false;

      final fileContent = await backupFile.readAsString();
      final backupData = jsonDecode(fileContent);

      if (backupData is! Map) return false;

      // مسح الصناديق
      for (final boxName in boxNames) {
        try {
          final box = await _getBoxSafe(boxName);
          await box.clear();
        } catch (e) {
          debugPrint('Clear error in $boxName: $e');
        }
      }

      // استعادة البيانات
      for (final entry in backupData.entries) {
        final boxName = entry.key.toString();
        if (!boxNames.contains(boxName)) continue;

        try {
          final box = await _getBoxSafe(boxName);
          final data = entry.value;
          if (data is! List) continue;

          for (final rawItem in data) {
            if (rawItem is! Map) continue;
            await _restoreItem(box, boxName, Map<String, dynamic>.from(rawItem));
          }
          await box.flush();
        } catch (e) {
          debugPrint('Restore error in $boxName: $e');
        }
      }
      return true;
    } catch (e) {
      debugPrint('restoreBackup error: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getBackupsListWithDetails() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${appDir.path}/backups');
      if (!backupDir.existsSync()) return [];

      final files = backupDir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      return files.map((file) {
        final stat = file.statSync();
        return <String, dynamic>{
          'path': file.path,
          'name': file.path.split(Platform.pathSeparator).last,
          'date': stat.modified,
          'size': (stat.size / 1024).toStringAsFixed(2),
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> shareBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return;
      await Share.shareXFiles([XFile(filePath, mimeType: 'application/json', name: file.path.split(Platform.pathSeparator).last)], subject: 'نسخة احتياطية - Meezan');
    } catch (e) {
      debugPrint('Share error: $e');
    }
  }

  static dynamic _serializeObject(dynamic obj, String key) {
    if (obj == null) return null;

    if (obj is String || obj is num || obj is bool) return { 'key': key, '_raw': obj };
    if (obj is DateTime) return { 'key': key, '_dateTime': obj.toIso8601String() };

    if (obj is Account) {
      return {
        'key': key, 'id': obj.id, 'name': obj.name, 'type': obj.type, 'isSystem': obj.isSystem, // <-- تم التعديل هنا
      };
    }
    if (obj is JournalEntry) {
      return {
        'key': key, 'id': obj.id, 'date': obj.date.toIso8601String(),
        'referenceType': obj.referenceType, 'referenceId': obj.referenceId, 'description': obj.description,
        'lines': obj.lines.map((l) => { 'accountId': l.accountId, 'debit': l.debit, 'credit': l.credit, 'partyId': l.partyId, 'note': l.note }).toList(),
      };
    }

    if (obj is Product) {
      return { 'key': key, 'id': obj.id, 'name': obj.name, 'barcode': obj.barcode, 'category': obj.category, 'quantity': obj.quantity, 'purchasePrice': obj.purchasePrice, 'salePrice': obj.salePrice, 'wholesalePrice': obj.wholesalePrice, 'unit': obj.unit, 'minStock': obj.minStock, 'notes': obj.notes, 'createdAt': obj.createdAt?.toIso8601String(), 'updatedAt': obj.updatedAt?.toIso8601String() };
    }
    if (obj is Customer) {
      return { 'key': key, 'id': obj.id, 'name': obj.name, 'phone': obj.phone, 'email': obj.email, 'address': obj.address, 'balance': obj.balance, 'notes': obj.notes, 'createdAt': obj.createdAt.toIso8601String(), 'updatedAt': obj.updatedAt?.toIso8601String() };
    }
    if (obj is Supplier) {
      return { 'key': key, 'id': obj.id, 'name': obj.name, 'phone': obj.phone, 'email': obj.email, 'address': obj.address, 'balance': obj.balance, 'notes': obj.notes, 'createdAt': obj.createdAt.toIso8601String(), 'updatedAt': obj.updatedAt?.toIso8601String() };
    }
    if (obj is Invoice) {
      return { 'key': key, 'id': obj.id, 'invoiceNo': obj.invoiceNo, 'date': obj.date.toIso8601String(), 'customerId': obj.customerId, 'customerName': obj.customerName, 'type': obj.type, 'subtotal': obj.subtotal, 'discount': obj.discount, 'tax': obj.tax, 'total': obj.total, 'notes': obj.notes, 'createdAt': obj.createdAt.toIso8601String() };
    }
    if (obj is InvoiceItem) {
      return { 'key': key, 'id': obj.id, 'invoiceId': obj.invoiceId, 'productId': obj.productId, 'productName': obj.productName, 'quantity': obj.quantity, 'price': obj.price, 'amount': obj.amount, 'costPrice': obj.costPrice, 'description': obj.description };
    }
    if (obj is Expense) {
      return { 'key': key, 'id': obj.id, 'date': obj.date.toIso8601String(), 'category': obj.category, 'amount': obj.amount, 'note': obj.note };
    }
    if (obj is Payment) {
      return { 'key': key, 'id': obj.id, 'date': obj.date.toIso8601String(), 'type': obj.type, 'partyType': obj.partyType, 'partyId': obj.partyId, 'method': obj.method, 'amount': obj.amount, 'note': obj.note, 'invoiceId': obj.invoiceId };
    }
    if (obj is Asset) {
      return { 'key': key, 'id': obj.id, 'name': obj.name, 'cost': obj.cost, 'usefulLifeMonths': obj.usefulLifeMonths, 'purchaseDate': obj.purchaseDate.toIso8601String(), 'notes': obj.notes, 'category': obj.category };
    }
    if (obj is Partner) { return { 'key': key, ...obj.toJson() }; }
    if (obj is Map) { final map = <String, dynamic>{}; obj.forEach((k, v) { map[k.toString()] = _serializeNested(v); }); if (!map.containsKey('key')) { map['key'] = key; } return map; }
    if (obj is List) { return { 'key': key, '_list': obj.map(_serializeNested).toList() }; }

    return { 'key': key, '_raw': obj.toString() };
  }

  static dynamic _serializeNested(dynamic value) {
    if (value == null) return null;
    if (value is String || value is num || value is bool) return value;
    if (value is DateTime) return value.toIso8601String();
    if (value is Map) { final map = <String, dynamic>{}; value.forEach((k, v) { map[k.toString()] = _serializeNested(v); }); return map; }
    if (value is List) return value.map(_serializeNested).toList();
    return value.toString();
  }

  static Future<void> _restoreItem(Box box, String boxName, Map<String, dynamic> item) async {
    final key = item['key']?.toString() ?? item['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString();

    try {
      if (item.containsKey('_raw')) { await box.put(key, item['_raw']); return; }
      if (item.containsKey('_dateTime')) { await box.put(key, DateTime.tryParse(item['_dateTime']?.toString() ?? '') ?? DateTime.now()); return; }
      if (item.containsKey('_list')) { await box.put(key, List.from(item['_list'] as List)); return; }

      switch (boxName) {
        case 'accounts':
          final obj = Account(
            id: item['id'].toString(), name: item['name'].toString(),
            type: item['type']?.toString() ?? '', isSystem: item['isSystem'] as bool? ?? false, // <-- تم التعديل هنا
          );
          await box.put(obj.id, obj);
          break;
        case 'journal_entries':
          final linesList = item['lines'] as List<dynamic>? ?? [];
          final lines = linesList.map((l) => JournalEntryLine(
            accountId: l['accountId'].toString(), debit: (l['debit'] as num?)?.toDouble() ?? 0.0, credit: (l['credit'] as num?)?.toDouble() ?? 0.0, partyId: l['partyId']?.toString(), note: l['note']?.toString(),
          )).toList();
          final obj = JournalEntry(
            id: item['id'].toString(), date: DateTime.tryParse(item['date']?.toString() ?? '') ?? DateTime.now(),
            referenceType: item['referenceType']?.toString() ?? '', referenceId: item['referenceId']?.toString() ?? '', description: item['description']?.toString() ?? '', lines: lines, // <-- تم التعديل هنا
          );
          await box.put(obj.id, obj);
          break;

        case 'customers':
          final obj = Customer( id: item['id'].toString().trim(), name: item['name'] as String? ?? '', phone: item['phone'] as String?, email: item['email'] as String?, address: item['address'] as String?, balance: (item['balance'] as num?)?.toDouble() ?? 0.0, notes: item['notes'] as String?, createdAt: DateTime.tryParse(item['createdAt']?.toString() ?? '') ?? DateTime.now(), updatedAt: item['updatedAt'] != null ? DateTime.tryParse(item['updatedAt'].toString()) : null ); await box.put(obj.id, obj); break;
        case 'suppliers':
          final obj = Supplier( id: item['id'].toString().trim(), name: item['name'] as String? ?? '', phone: item['phone'] as String?, email: item['email'] as String?, address: item['address'] as String?, balance: (item['balance'] as num?)?.toDouble() ?? 0.0, notes: item['notes'] as String?, createdAt: DateTime.tryParse(item['createdAt']?.toString() ?? '') ?? DateTime.now(), updatedAt: item['updatedAt'] != null ? DateTime.tryParse(item['updatedAt'].toString()) : null ); await box.put(obj.id, obj); break;
        case 'products':
          final obj = Product( id: item['id'].toString().trim(), name: item['name'] as String? ?? '', barcode: item['barcode'] as String? ?? '', category: item['category'] as String? ?? '', quantity: (item['quantity'] as num?)?.toInt() ?? 0, purchasePrice: (item['purchasePrice'] as num?)?.toDouble() ?? 0.0, salePrice: (item['salePrice'] as num?)?.toDouble() ?? 0.0, wholesalePrice: (item['wholesalePrice'] as num?)?.toDouble() ?? 0.0, unit: item['unit'] as String?, minStock: (item['minStock'] as num?)?.toInt() ?? 0, notes: item['notes'] as String?, createdAt: item['createdAt'] != null ? DateTime.tryParse(item['createdAt'].toString()) : null, updatedAt: item['updatedAt'] != null ? DateTime.tryParse(item['updatedAt'].toString()) : null ); await box.put(obj.id, obj); break;
        case 'invoices':
          final obj = Invoice( id: item['id'].toString().trim(), invoiceNo: item['invoiceNo'], date: DateTime.tryParse(item['date']?.toString() ?? '') ?? DateTime.now(), customerId: item['customerId'] as String? ?? '', customerName: item['customerName'] as String?, type: item['type'] as String? ?? '', subtotal: (item['subtotal'] as num?)?.toDouble() ?? 0.0, discount: (item['discount'] as num?)?.toDouble() ?? 0.0, tax: (item['tax'] as num?)?.toDouble() ?? 0.0, total: (item['total'] as num?)?.toDouble() ?? 0.0, notes: item['notes'] as String?, createdAt: DateTime.tryParse(item['createdAt']?.toString() ?? '') ?? DateTime.now() ); await box.put(obj.id, obj); break;
        case 'expenses':
          final obj = Expense( id: item['id'].toString().trim(), date: item['date'] != null ? (DateTime.tryParse(item['date'].toString()) ?? DateTime.now()) : DateTime.now(), category: item['category'] as String? ?? '', amount: (item['amount'] as num?)?.toDouble() ?? 0.0, note: item['note'] as String? ); await box.put(obj.id, obj); break;
        case 'payments':
          final obj = Payment( id: item['id']?.toString() ?? '', date: item['date'] != null ? (DateTime.tryParse(item['date'].toString()) ?? DateTime.now()) : DateTime.now(), type: item['type']?.toString() ?? Payment.typeReceipt, partyType: item['partyType']?.toString() ?? Payment.partyGeneral, partyId: item['partyId']?.toString(), method: item['method']?.toString() ?? Payment.methodCash, amount: (item['amount'] as num?)?.toDouble() ?? 0.0, note: item['note']?.toString(), invoiceId: item['invoiceId']?.toString() ); await box.put(obj.id, obj); break;
        case 'assets':
          final obj = Asset( id: item['id'].toString().trim(), name: item['name'] as String? ?? '', cost: (item['cost'] as num?)?.toDouble() ?? 0.0, usefulLifeMonths: (item['usefulLifeMonths'] as num?)?.toInt() ?? 12, purchaseDate: item['purchaseDate'] != null ? (DateTime.tryParse(item['purchaseDate'].toString()) ?? DateTime.now()) : DateTime.now(), notes: item['notes'] as String?, category: item['category'] as String? ); await box.put(obj.id, obj); break;
        
        case 'partners': final cleanPartner = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, jsonEncode(cleanPartner)); break;
        case 'partnercapitallog': final cleanLog = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, jsonEncode(cleanLog)); break;
        case 'box': final cleanBox = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, cleanBox); break;
        case 'invoiceitems': final cleanItem = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, cleanItem); break;
        case 'settings': final cleanSettings = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, cleanSettings); break;
        default: final cleanItem = Map<String, dynamic>.from(item)..remove('key'); await box.put(key, cleanItem); break;
      }
    } catch (e) {
      debugPrint('restore item error in $boxName: $e');
    }
  }
}