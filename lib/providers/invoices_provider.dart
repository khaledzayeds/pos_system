// lib/providers/invoices_provider.dart
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../database/hive_service.dart';

class InvoicesProvider extends ChangeNotifier {
  late Box _invoicesBox;
  late Box _itemsBox;
  List<Invoice> _invoices = [];
  List<InvoiceItem> _invoiceItems = [];
  bool _isLoading = false;

  InvoicesProvider() {
    _invoicesBox = HiveService.getBox(HiveService.invoicesBox);
    _itemsBox = HiveService.getBox(HiveService.invoiceItemsBox);
    loadInvoices();
  }

  // Getters
  List<Invoice> get invoices => _invoices;
  List<InvoiceItem> get invoiceItems => _invoiceItems;
  bool get isLoading => _isLoading;
  int get invoicesCount => _invoices.length;

  // تحميل الفواتير
  void loadInvoices() {
    _isLoading = true;
    notifyListeners();
    
    try {
      _invoices = _invoicesBox.values.cast<Invoice>().toList();
      _invoiceItems = _itemsBox.values.cast<InvoiceItem>().toList();
    } catch (e) {
      debugPrint('Error loading invoices: $e');
    }
    
    _isLoading = false;
    notifyListeners();
  }

  // توليد رقم فاتورة
  int generateInvoiceNo() {
    if (_invoices.isEmpty) return 1001;
    final maxNo = _invoices.map((inv) => inv.invoiceNo).reduce((a, b) => a > b ? a : b);
    return maxNo + 1;
  }

  // حفظ الفاتورة - الطريقة الآمنة
  Future<Map<String, dynamic>> saveInvoice({
    required String customerId,
    required String customerName,
    required String type,
    required List<Map<String, dynamic>> items,
    double discount = 0,
    double tax = 0,
    double shipping = 0,
    String? notes,
  }) async {
    try {
      // التحقق من البيانات الأساسية
      if (customerId.isEmpty || customerName.isEmpty) {
        return {'success': false, 'message': 'يجب اختيار عميل'};
      }

      if (items.isEmpty) {
        return {'success': false, 'message': 'يجب إضافة منتج واحد على الأقل'};
      }

      // حساب الإجمالي بطريقة آمنة
      double subtotal = 0;
      for (var item in items) {
        // معاملة آمنة للـ amount
        double amount = 0;
        if (item.containsKey('amount') && item['amount'] != null) {
          final val = item['amount'];
          if (val is double) {
            amount = val;
          } else if (val is int) {
            amount = val.toDouble();
          } else {
            amount = double.tryParse(val.toString()) ?? 0;
          }
        }
        subtotal += amount;
      }

      // حساب الخصم والضريبة والشحن
      double discountValue = discount > 0 ? discount : 0;
      double taxValue = tax > 0 ? tax : 0;
      double shippingValue = shipping > 0 ? shipping : 0;

      // حساب الإجمالي النهائي
      double total = subtotal - discountValue + taxValue + shippingValue;

      if (total <= 0) {
        return {'success': false, 'message': 'الإجمالي يجب أن يكون أكبر من صفر'};
      }

      // إنشاء الفاتورة
      final invoiceId = const Uuid().v4();
      final invoice = Invoice(
        id: invoiceId,
        invoiceNo: generateInvoiceNo(),
        date: DateTime.now(),
        customerId: customerId,
        customerName: customerName,
        type: type,
        subtotal: subtotal,
        discount: discountValue,
        tax: taxValue,
        total: total,
        notes: notes,
      );

      // حفظ الفاتورة في قاعدة البيانات
      await _invoicesBox.put(invoice.id, invoice);
      _invoices.add(invoice);

      // حفظ بنود الفاتورة بطريقة آمنة
      for (var item in items) {
        try {
          // معاملة آمنة للـ costPrice
          double costPrice = 0;
          if (item.containsKey('costPrice') && item['costPrice'] != null) {
            final val = item['costPrice'];
            if (val is double) {
              costPrice = val;
            } else if (val is int) {
              costPrice = val.toDouble();
            } else {
              costPrice = double.tryParse(val.toString()) ?? 0;
            }
          }

          // معاملة آمنة للـ price
          double price = 0;
          if (item.containsKey('price') && item['price'] != null) {
            final val = item['price'];
            if (val is double) {
              price = val;
            } else if (val is int) {
              price = val.toDouble();
            } else {
              price = double.tryParse(val.toString()) ?? 0;
            }
          }

          // معاملة آمنة للـ amount
          double amount = 0;
          if (item.containsKey('amount') && item['amount'] != null) {
            final val = item['amount'];
            if (val is double) {
              amount = val;
            } else if (val is int) {
              amount = val.toDouble();
            } else {
              amount = double.tryParse(val.toString()) ?? 0;
            }
          }

          final invoiceItem = InvoiceItem(
            id: const Uuid().v4(),
            invoiceId: invoiceId,
            productId: item['productId'] as String? ?? '',
            productName: item['productName'] as String?,
            //description: item['description'] as String?,
            quantity: item['quantity'] as int? ?? 1,
            price: price,
            amount: amount,
            costPrice: costPrice,
          );

          await _itemsBox.put(invoiceItem.id, invoiceItem);
          _invoiceItems.add(invoiceItem);
        } catch (itemError) {
          debugPrint('Error saving invoice item: $itemError');
          // استمر مع البندود التالية بدل الفشل كامل
        }
      }

      notifyListeners();
      return {
        'success': true,
        'message': 'تم حفظ الفاتورة بنجاح',
        'invoiceId': invoiceId,
        'invoiceNo': invoice.invoiceNo,
      };
    } catch (e) {
      debugPrint('Error saving invoice: $e');
      return {'success': false, 'message': 'حدث خطأ: $e'};
    }
  }

  // الحصول على بنود فاتورة
  List<InvoiceItem> getInvoiceItems(String invoiceId) {
    return _invoiceItems
        .where((item) => item.invoiceId == invoiceId)
        .toList();
  }

  // حذف فاتورة
  Future<bool> deleteInvoice(String invoiceId) async {
    try {
      await _invoicesBox.delete(invoiceId);
      _invoices.removeWhere((inv) => inv.id == invoiceId);
      
      // حذف البنود المرتبطة
      final itemsToDelete = _invoiceItems
          .where((item) => item.invoiceId == invoiceId)
          .toList();
      for (var item in itemsToDelete) {
        await _itemsBox.delete(item.key);
      }
      _invoiceItems.removeWhere((item) => item.invoiceId == invoiceId);
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting invoice: $e');
      return false;
    }
  }

  // توليد ID
  String generateId() => const Uuid().v4();

  // الحصول على فاتورة بـ ID
  Invoice? getInvoiceById(String id) {
    try {
      return _invoicesBox.get(id);
    } catch (e) {
      return null;
    }
  }
}
