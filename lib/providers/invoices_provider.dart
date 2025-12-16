import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../database/hive_service.dart';
import 'box_provider.dart';

class InvoicesProvider extends ChangeNotifier {
  late Box invoicesBox;
  late Box itemsBox;

  List<Invoice> _invoices = [];
  List<InvoiceItem> _invoiceItems = [];

  bool _isLoading = false;
  BoxProvider? boxProvider;

  InvoicesProvider() {
    invoicesBox = HiveService.getBox(HiveService.invoicesBox);
    itemsBox = HiveService.getBox(HiveService.invoiceItemsBox);
    loadInvoices();
  }

  void setBoxProvider(BoxProvider provider) {
    boxProvider = provider;
  }

  List<Invoice> get invoices => _invoices;
  List<InvoiceItem> get invoiceItems => _invoiceItems;
  bool get isLoading => _isLoading;
  int get invoicesCount => _invoices.length;

  // =========================================================
  // دالة التحميل (تقرأ سواء كان مخزن كـ Object أو كـ Map)
  // =========================================================
  void loadInvoices() {
    _isLoading = true;
    try {
      final List<Invoice> convertedInvoices = [];
      final List<InvoiceItem> convertedItems = [];

      // 1. تحميل الفواتير
      if (invoicesBox.isNotEmpty) {
        for (var value in invoicesBox.values) {
          try {
            if (value is Invoice) {
              convertedInvoices.add(value);
            } else if (value is Map) {
              final map = Map<String, dynamic>.from(value);
              convertedInvoices.add(_mapToInvoice(map));
            }
          } catch (e) {
            debugPrint('⚠️ تخطي فاتورة تالفة: $e');
          }
        }
      }

      // 2. تحميل المنتجات (الأهم هنا)
      if (itemsBox.isNotEmpty) {
        for (var value in itemsBox.values) {
          try {
            if (value is InvoiceItem) {
              // لو اتخزنت بالطريقة القديمة (لو الـ adapter اشتغل صدفة)
              convertedItems.add(value);
            } else if (value is Map) {
              // ✅ هذا الجزء اللي هيشتغل دلوقتي (قراءة الـ Map)
              final map = Map<String, dynamic>.from(value);
              convertedItems.add(_mapToInvoiceItem(map));
            }
          } catch (e) {
            debugPrint('⚠️ تخطي منتج تالف: $e');
          }
        }
      }

      _invoices = convertedInvoices;
      _invoiceItems = convertedItems;
      
      debugPrint('✅ تم تحميل ${_invoices.length} فاتورة و ${_invoiceItems.length} صنف بنجاح.');
      
    } catch (e) {
      debugPrint('❌ خطأ في تحميل البيانات: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // =========================================================
  // دالة البحث عن منتجات الفاتورة
  // =========================================================
  List<InvoiceItem> getInvoiceItems(String invoiceId) {
    // لو الميموري فاضية، حاول تحمل تاني من البوكس للتأكيد
    if (_invoiceItems.isEmpty && itemsBox.isNotEmpty) {
       loadInvoices(); // إعادة تحميل سريعة
    }

    final items = _invoiceItems.where((item) {
      return item.invoiceId.toString().trim() == invoiceId.toString().trim();
    }).toList();

    debugPrint("📦 فاتورة $invoiceId: تم العثور على ${items.length} منتج.");
    return items;
  }

  // Map -> Invoice
  static Invoice _mapToInvoice(Map<String, dynamic> map) {
    return Invoice(
      id: map['id']?.toString() ?? '',
      invoiceNo: _toInt(map['invoiceNo']),
      date: _toDateTime(map['date']),
      customerId: map['customerId']?.toString() ?? '',
      customerName: map['customerName']?.toString(),
      type: map['type']?.toString() ?? 'sale',
      subtotal: _toDouble(map['subtotal']),
      discount: _toDouble(map['discount']),
      tax: _toDouble(map['tax']),
      total: _toDouble(map['total']),
      notes: map['notes']?.toString(),
      createdAt: _toDateTime(map['createdAt']),
    );
  }

  // Map -> InvoiceItem
  static InvoiceItem _mapToInvoiceItem(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id']?.toString() ?? '',
      invoiceId: map['invoiceId']?.toString() ?? '',
      productId: map['productId']?.toString() ?? '',
      productName: map['productName']?.toString(),
      quantity: _toInt(map['quantity']),
      price: _toDouble(map['price']),
      amount: _toDouble(map['amount']),
      costPrice: _toDouble(map['costPrice']),
    );
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try { return DateTime.parse(value); } catch (_) { return DateTime.now(); }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return DateTime.now();
  }

  int generateInvoiceNo() {
    if (_invoices.isEmpty) return 1001;
    final maxNo = _invoices.map((inv) => inv.invoiceNo).reduce((a, b) => a > b ? a : b);
    return maxNo + 1;
  }

  // =========================================================
  // ✅ دالة الحفظ المعدلة (تحفظ Items كـ Map لتفادي الخطأ)
  // =========================================================
  Future<Map<String, dynamic>> saveInvoice({
    required String customerId,
    required String customerName,
    required String type,
    required List<Map<String, dynamic>> items,
    double discount = 0,
    double tax = 0,
    double shipping = 0,
    String? notes,
    String? paymentMethod,
    double? paidAmount,
  }) async {
    try {
      if (customerId.isEmpty || customerName.isEmpty) {
        return {'success': false, 'message': 'بيانات العميل غير صحيحة'};
      }
      if (items.isEmpty) {
        return {'success': false, 'message': 'لا توجد أصناف في الفاتورة'};
      }

      // حساب الإجمالي
      double subtotal = 0;
      for (var item in items) {
        double amount = 0;
        if (item['amount'] != null) amount = _toDouble(item['amount']);
        subtotal += amount;
      }
      double total = subtotal - discount + tax + shipping;

      if (total <= 0) {
        return {'success': false, 'message': 'الإجمالي يجب أن يكون أكبر من صفر'};
      }

      final invoiceId = const Uuid().v4();
      
      // 1. حفظ الفاتورة (Invoice)
      final invoice = Invoice(
        id: invoiceId,
        invoiceNo: generateInvoiceNo(),
        date: DateTime.now(),
        customerId: customerId,
        customerName: customerName,
        type: type,
        subtotal: subtotal,
        discount: discount,
        tax: tax,
        total: total,
        notes: notes,
      );
      await invoicesBox.put(invoice.id, invoice);
      _invoices.add(invoice);

      // 2. حفظ الأصناف (كـ Map/JSON عشان نتفادى خطأ الـ Adapter)
      for (var item in items) {
        final itemId = const Uuid().v4();
        
        // تجهيز الـ Map للحفظ
        final itemMap = {
          'id': itemId,
          'invoiceId': invoiceId,
          'productId': item['productId']?.toString() ?? '',
          'productName': item['productName']?.toString(),
          'quantity': _toInt(item['quantity']),
          'price': _toDouble(item['price']),
          'amount': _toDouble(item['amount']),
          'costPrice': _toDouble(item['costPrice']),
        };

        // الحفظ في Hive كـ Map (مش هيطلب Adapter)
        await itemsBox.put(itemId, itemMap);

        // إنشاء Object وإضافته للميموري عشان يظهر في الشاشة حالاً
        final invoiceItemObj = _mapToInvoiceItem(itemMap);
        _invoiceItems.add(invoiceItemObj);
      }

      // تسجيل حركة الصندوق (لو كاش)
      if (boxProvider != null && paymentMethod == 'cash' && paidAmount != null && paidAmount > 0) {
        final isSale = !type.startsWith('شراء');
        await boxProvider!.addTransaction(
          type: isSale ? 'in' : 'out',
          amount: paidAmount,
          source: isSale ? 'sale' : 'purchase',
          referenceId: invoiceId,
          note: isSale ? 'فاتورة مبيعات #${invoice.invoiceNo}' : 'فاتورة شراء #${invoice.invoiceNo}',
          partyName: customerName,
        );
      }

      notifyListeners();
      return {
        'success': true,
        'message': 'تم الحفظ بنجاح',
        'invoiceId': invoiceId,
        'invoiceNo': invoice.invoiceNo,
      };
    } catch (e) {
      debugPrint('❌ Error saving invoice: $e');
      return {'success': false, 'message': '$e'};
    }
  }

  Future<bool> deleteInvoice(String invoiceId) async {
    try {
      if (boxProvider != null) {
        await boxProvider!.deleteByReference(invoiceId);
      }

      await invoicesBox.delete(invoiceId);
      _invoices.removeWhere((inv) => inv.id == invoiceId);

      // حذف الأصناف المرتبطة
      final itemsToDelete = _invoiceItems.where((item) => item.invoiceId == invoiceId).toList();
      for (var item in itemsToDelete) {
         if (itemsBox.containsKey(item.id)) {
            await itemsBox.delete(item.id);
         }
      }
      _invoiceItems.removeWhere((item) => item.invoiceId == invoiceId);
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting invoice: $e');
      return false;
    }
  }

  String generateId() {
    return const Uuid().v4();
  }

  Invoice? getInvoiceById(String id) {
    try {
      return invoicesBox.get(id);
    } catch (_) {
      return null;
    }
  }
}
