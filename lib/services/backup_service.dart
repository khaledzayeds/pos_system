import 'dart:convert';
import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import 'package:zokaa_pos/models/product.dart';
import 'package:zokaa_pos/models/customer.dart';
import 'package:zokaa_pos/models/supplier.dart';
import 'package:zokaa_pos/models/invoice.dart';
import 'package:zokaa_pos/models/expense.dart';
// تأكد من استيراد InvoiceItem إذا كان لديك موديل منفصل له
// import 'package:zokaa_pos/models/invoice_item.dart';

class BackupService {
  // =============================
  // إنشاء النسخة الاحتياطية
  // =============================
  static Future<String?> createBackup() async {
    try {
      print('🔵 [Backup] بدء عملية النسخ الاحتياطي...');

      final appDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${appDir.path}/backups');

      if (!backupDir.existsSync()) {
        backupDir.createSync(recursive: true);
      }

      final backupData = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'version': '1.0',
      };

      final boxNames = [
        'products',
        'customers',
        'suppliers',
        'invoices',
        'invoiceitems',
        'expenses',
        'expense_categories',
        'box',
      ];

      for (final boxName in boxNames) {
        try {
          Box box;
          if (Hive.isBoxOpen(boxName)) {
            box = Hive.box(boxName);
          } else {
            // محاولة فتح الصندوق إذا كان مغلقاً (للحماية)
            box = await Hive.openBox(boxName);
          }

          final convertedData = _convertBoxToSerializable(box);
          backupData[boxName] = convertedData;

          int count = 0;
          if (convertedData is List) count = convertedData.length;
          if (convertedData is Map) count = convertedData.length;
          print('✅ [Backup] $boxName: $count items');
        } catch (e) {
          print('⚠️ [Backup] خطأ في أو تخطي $boxName: $e');
          backupData[boxName] = [];
        }
      }

      final jsonString = jsonEncode(backupData);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final backupFile =
          File('${backupDir.path}/prosto_backup_$timestamp.json');

      await backupFile.writeAsString(jsonString, encoding: utf8);
      print('✅ [Backup] تم حفظ النسخة بنجاح! ${backupFile.path}');
      return backupFile.path;
    } catch (e, stackTrace) {
      print('❌ [Backup] خطأ: $e');
      print('❌ [Backup] Stack: $stackTrace');
      return null;
    }
  }

  static dynamic _convertBoxToSerializable(Box box) {
    final items = [];
    for (var value in box.values) {
      try {
        final item = _serializeObject(value);
        items.add(item);
      } catch (e) {
        print('⚠️ [Serialize] Skip item: $e');
        items.add({'error': e.toString()});
      }
    }
    return items;
  }

  static dynamic _serializeObject(dynamic obj) {
    try {
      if (obj is String ||
          obj is num ||
          obj is bool ||
          obj is DateTime ||
          obj is Map) {
        if (obj is DateTime) return obj.toIso8601String();
        if (obj is DateTime?) return obj?.toIso8601String();
        return obj;
      }

      if (obj is Product) {
        return {
          'id': obj.id,
          'name': obj.name,
          'barcode': obj.barcode,
          'category': obj.category,
          'quantity': obj.quantity,
          'purchasePrice': obj.purchasePrice,
          'salePrice': obj.salePrice,
          'wholesalePrice': obj.wholesalePrice,
          'unit': obj.unit,
          'minStock': obj.minStock,
          'notes': obj.notes,
          'createdAt': obj.createdAt?.toIso8601String(),
          'updatedAt': obj.updatedAt?.toIso8601String(),
        };
      } else if (obj is Customer) {
        return {
          'id': obj.id,
          'name': obj.name,
          'phone': obj.phone,
          'email': obj.email,
          'address': obj.address,
          'balance': obj.balance,
          'notes': obj.notes,
          'createdAt': obj.createdAt.toIso8601String(),
          'updatedAt': obj.updatedAt?.toIso8601String(),
        };
      } else if (obj is Supplier) {
        return {
          'id': obj.id,
          'name': obj.name,
          'phone': obj.phone,
          'email': obj.email,
          'address': obj.address,
          'balance': obj.balance,
          'notes': obj.notes,
          'createdAt': obj.createdAt.toIso8601String(),
          'updatedAt': obj.updatedAt?.toIso8601String(),
        };
      } else if (obj is Invoice) {
        return {
          'id': obj.id,
          'invoiceNo': obj.invoiceNo,
          'date': obj.date.toIso8601String(),
          'customerId': obj.customerId,
          'customerName': obj.customerName,
          'type': obj.type,
          'subtotal': obj.subtotal,
          'discount': obj.discount,
          'tax': obj.tax,
          'total': obj.total,
          'notes': obj.notes,
          'createdAt': obj.createdAt.toIso8601String(),
        };
      } else if (obj is Expense) {
        return {
          'id': obj.id,
          'date': obj.date?.toIso8601String(),
          'category': obj.category,
          'amount': obj.amount,
          'note': obj.note,
        };
      }
      // يمكنك إضافة InvoiceItem هنا إذا كان له كلاس منفصل

      return obj.toString();
    } catch (e) {
      print('⚠️ [SerializeObject] Error: $e');
      return {'error': e.toString()};
    }
  }

  // =============================
  // استعادة النسخة الاحتياطية
  // =============================
  static Future<bool> restoreBackup({String? filePath}) async {
    try {
      print('🔵 [Restore] بدء عملية الاستعادة...');

      String? backupFilePath = filePath;

      // لو مفيش مسار → افتح FilePicker
      if (backupFilePath == null) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
          dialogTitle: 'اختر ملف النسخة الاحتياطية',
        );

        if (result == null || result.files.single.path == null) {
          print('❌ [Restore] لم يتم اختيار ملف');
          return false;
        }

        backupFilePath = result.files.single.path!;
      }

      print('📂 [Restore] الملف: $backupFilePath');

      final backupFile = File(backupFilePath);
      if (!backupFile.existsSync()) {
        print('❌ [Restore] الملف غير موجود');
        return false;
      }

      print('🔵 [Restore] قراءة الملف...');
      final jsonString = await backupFile.readAsString();
      final backupData = jsonDecode(jsonString) as Map;
      print('✅ [Restore] تم قراءة الملف بنجاح');

      final boxNames = [
        'products',
        'customers',
        'suppliers',
        'invoices',
        'invoiceitems',
        'expenses',
        'expense_categories',
        'box',
      ];

      // مسح البيانات القديمة
      print('🔵 [Restore] مسح البيانات القديمة...');
      for (final boxName in boxNames) {
        try {
          Box box;
          if (Hive.isBoxOpen(boxName)) {
            box = Hive.box(boxName);
          } else {
             // نفتح الصندوق للتأكد من القدرة على مسحه
             box = await Hive.openBox(boxName);
          }
          await box.clear();
          print('✅ [Restore] تم مسح $boxName');
        } catch (e) {
          print('⚠️ [Restore] خطأ في مسح $boxName: $e');
        }
      }

      // استعادة البيانات مع تحويل Map إلى موديل
      print('🔵 [Restore] استعادة البيانات...');
      for (final entry in backupData.entries) {
        final boxName = entry.key;
        if (boxName == 'timestamp' || boxName == 'version') continue;

        try {
          // التأكد من فتح الصندوق
          Box box;
          if (Hive.isBoxOpen(boxName)) {
             box = Hive.box(boxName);
          } else {
             box = await Hive.openBox(boxName);
          }

          final data = entry.value;

          // customers
          if (boxName == 'customers' && data is List) {
            for (final item in data) {
              if (item is Map) {
                final customer = Customer(
                  id: (item['id'] as String).trim(), // Trim ID
                  name: item['name'] as String? ?? '',
                  phone: item['phone'] as String?,
                  email: item['email'] as String?,
                  address: item['address'] as String?,
                  balance: (item['balance'] as num?)?.toDouble() ?? 0.0,
                  notes: item['notes'] as String?,
                  createdAt: DateTime.tryParse(item['createdAt'] ?? '') ??
                      DateTime.now(),
                  updatedAt: item['updatedAt'] != null
                      ? DateTime.tryParse(item['updatedAt'])
                      : null,
                );
                await box.put(customer.id, customer);
              }
            }

          // suppliers
          } else if (boxName == 'suppliers' && data is List) {
            for (final item in data) {
              if (item is Map) {
                final supplier = Supplier(
                  id: (item['id'] as String).trim(),
                  name: item['name'] as String? ?? '',
                  phone: item['phone'] as String?,
                  email: item['email'] as String?,
                  address: item['address'] as String?,
                  balance: (item['balance'] as num?)?.toDouble() ?? 0.0,
                  notes: item['notes'] as String?,
                  createdAt: DateTime.tryParse(item['createdAt'] ?? '') ??
                      DateTime.now(),
                  updatedAt: item['updatedAt'] != null
                      ? DateTime.tryParse(item['updatedAt'])
                      : null,
                );
                await box.put(supplier.id, supplier);
              }
            }

          // products
          } else if (boxName == 'products' && data is List) {
            for (final item in data) {
              if (item is Map) {
                final product = Product(
                  id: (item['id'] as String).trim(),
                  name: item['name'] as String? ?? '',
                  barcode: item['barcode'] as String? ?? '',
                  category: item['category'] as String? ?? '',
                  quantity: (item['quantity'] as num?)?.toInt() ?? 0,
                  purchasePrice:
                      (item['purchasePrice'] as num?)?.toDouble() ?? 0.0,
                  salePrice: (item['salePrice'] as num?)?.toDouble() ?? 0.0,
                  wholesalePrice:
                      (item['wholesalePrice'] as num?)?.toDouble() ?? 0.0,
                  unit: item['unit'] as String?,
                  minStock: (item['minStock'] as num?)?.toInt() ?? 0,
                  notes: item['notes'] as String?,
                  createdAt: item['createdAt'] != null
                      ? DateTime.tryParse(item['createdAt'])
                      : null,
                  updatedAt: item['updatedAt'] != null
                      ? DateTime.tryParse(item['updatedAt'])
                      : null,
                );
                await box.put(product.id, product);
              }
            }

          // invoices
          } else if (boxName == 'invoices' && data is List) {
            for (final item in data) {
              if (item is Map) {
                final invoice = Invoice(
                  id: (item['id'] as String).trim(),
                  invoiceNo: item['invoiceNo'], // تأكد من النوع (int/String) حسب الموديل
                  date: DateTime.tryParse(item['date']) ?? DateTime.now(),
                  customerId: (item['customerId'] as String? ?? '').trim(), // Trim
                  customerName: item['customerName'] as String?,
                  type: item['type'] as String? ?? '',
                  subtotal: (item['subtotal'] as num?)?.toDouble() ?? 0.0,
                  discount: (item['discount'] as num?)?.toDouble() ?? 0.0,
                  tax: (item['tax'] as num?)?.toDouble() ?? 0.0,
                  total: (item['total'] as num?)?.toDouble() ?? 0.0,
                  notes: item['notes'] as String?,
                  createdAt: DateTime.tryParse(item['createdAt'] ?? '') ??
                      DateTime.now(),
                );
                await box.put(invoice.id, invoice);
              }
            }

          // expenses
          } else if (boxName == 'expenses' && data is List) {
            for (final item in data) {
              if (item is Map) {
                final expense = Expense(
                  id: (item['id'] as String).trim(),
                  date: item['date'] != null
                      ? DateTime.tryParse(item['date']) ?? DateTime.now()
                      : DateTime.now(),
                  category: item['category'] as String? ?? '',
                  amount: (item['amount'] as num?)?.toDouble() ?? 0.0,
                  note: item['note'] as String?,
                );
                await box.put(expense.id, expense);
              }
            }

          // باقي الصناديق (invoiceitems, box, expense_categories, ...)
          // يفضل أيضاً تحويلها لموديلات إذا أمكن، وإلا تحفظ كما هي
          } else {
            if (data is List) {
              for (int i = 0; i < data.length; i++) {
                await box.put(i, data[i]);
              }
            } else if (data is Map) {
              for (final item in (data as Map).entries) {
                await box.put(item.key, item.value);
              }
            }
          }

          int count = 0;
          if (data is List) count = data.length;
          if (data is Map) count = (data as Map).length;
          print('✅ [Restore] استعادة $boxName: $count items');
        } catch (e) {
          print('⚠️ [Restore] خطأ في استعادة $boxName: $e');
        }
      }

      print('✅ [Restore] اكتملت الاستعادة بنجاح!');
      return true;
    } catch (e, stackTrace) {
      print('❌ [Restore] خطأ: $e');
      print('❌ [Restore] Stack: $stackTrace');
      return false;
    }
  }

  // ... باقي الدوال (getBackupsListWithDetails, shareBackup) كما هي ...
  // =============================
  // قائمة النسخ الداخلية
  // =============================
  static Future<List<Map<String, dynamic>>> getBackupsListWithDetails() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${appDir.path}/backups');

      if (!backupDir.existsSync()) {
        return [];
      }

      final files = backupDir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList();

      files.sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      final backupsList = <Map<String, dynamic>>[];

      for (var file in files) {
        try {
          final stat = file.statSync();
          final size = (stat.size / 1024).toStringAsFixed(2);
          final date = stat.modified;
          backupsList.add({
            'path': file.path,
            'name': file.path.split('/').last.split('\\').last,
            'date': date,
            'size': size,
          });
        } catch (e) {
          print('⚠️ Error reading backup file: $e');
        }
      }

      return backupsList;
    } catch (e) {
      print('❌ [BackupsList] خطأ: $e');
      return [];
    }
  }

  static Future<void> shareBackup(String filePath) async {
    try {
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'نسخة احتياطية من تطبيق الفواتير',
      );
    } catch (e) {
      print('❌ [Share] خطأ: $e');
    }
  }
}
