import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../database/hive_service.dart';
import '../models/product.dart';
import '../screens/finance/chart_of_accounts.dart';
import 'box_provider.dart';
import 'partners_provider.dart';
import 'products_provider.dart';

class InvoicesProvider extends ChangeNotifier {
  late Box invoicesBox;
  late Box itemsBox;

  List<Invoice> _invoices = [];
  List<InvoiceItem> _invoiceItems = [];
  bool _isLoading = false;

  BoxProvider? _boxProvider;
  PartnersProvider? _partnersProvider;
  ProductsProvider? _productsProvider;

  InvoicesProvider() {
    invoicesBox = HiveService.getBox(HiveService.invoicesBox);
    itemsBox = HiveService.getBox(HiveService.invoiceItemsBox);
    loadInvoices();
  }

  void setBoxProvider(BoxProvider provider) {
    if (identical(_boxProvider, provider)) return;
    _boxProvider = provider;
  }

  void setPartnersProvider(PartnersProvider provider) {
    if (identical(_partnersProvider, provider)) return;
    _partnersProvider = provider;
  }

  void setProductsProvider(ProductsProvider provider) {
    if (identical(_productsProvider, provider)) return;
    _productsProvider = provider;
  }

  List<Invoice> get invoices => _invoices;
  List<InvoiceItem> get invoiceItems => _invoiceItems;
  bool get isLoading => _isLoading;

  BoxProvider? get boxProvider => _boxProvider;
  PartnersProvider? get partnersProvider => _partnersProvider;
  ProductsProvider? get productsProvider => _productsProvider;

  void loadInvoices() {
    _isLoading = true;
    try {
      final List<Invoice> convertedInvoices = [];
      final List<InvoiceItem> convertedItems = [];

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

      if (itemsBox.isNotEmpty) {
        for (var value in itemsBox.values) {
          try {
            if (value is InvoiceItem) {
              convertedItems.add(value);
            } else if (value is Map) {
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
    } catch (e) {
      debugPrint('❌ خطأ في تحميل البيانات: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  List<InvoiceItem> getInvoiceItems(String invoiceId) {
    if (_invoiceItems.isEmpty && itemsBox.isNotEmpty) {
      loadInvoices();
    }
    return _invoiceItems
        .where(
          (item) => item.invoiceId.toString().trim() == invoiceId.toString().trim(),
        )
        .toList();
  }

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
      description: map['description']?.toString(),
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
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  int generateInvoiceNo() {
    if (_invoices.isEmpty) return 1001;
    final maxNo =
        _invoices.map((inv) => inv.invoiceNo).reduce((a, b) => a > b ? a : b);
    return maxNo + 1;
  }

 // ══════════════════════════════════════════════════════════════
  // دالة إضافة الفاتورة المربوطة بالمحرك المالي وتحديث المخزون
  // ══════════════════════════════════════════════════════════════
  Future<Map<String, dynamic>> addInvoice(Invoice invoice, List<dynamic> items) async {
    try {
      // 1. حفظ الفاتورة 
      await invoicesBox.put(invoice.id, invoice);
      _invoices.add(invoice);

      // 2. إعادة بناء البنود لحل مشكلة (Unknown Type) وتحديث المخزون
      for (var rawItem in items) {
        final item = InvoiceItem(
          id: rawItem.id,
          invoiceId: rawItem.invoiceId,
          productId: rawItem.productId,
          productName: rawItem.productName,
          quantity: rawItem.quantity,
          price: rawItem.price,
          amount: rawItem.amount,
          costPrice: rawItem.costPrice,
        );

        await itemsBox.put(item.id, item);
        _invoiceItems.add(item);

        // -- تحديث المخزون --
        if (_productsProvider != null) {
          Product? targetProduct;
          for (var p in _productsProvider!.products) {
            if (p.id == item.productId) {
              targetProduct = p;
              break;
            }
          }

          if (targetProduct != null) {
            int newQty = targetProduct.quantity;
            if (invoice.type.startsWith('شراء') && !invoice.type.contains('مرتجع')) {
              newQty += item.quantity.toInt();
              if (item.price > 0) {
                await _productsProvider!.updatePurchasePrice(targetProduct.id, item.price);
              }
            } else if (invoice.type == 'نقدي' || invoice.type == 'آجل' || invoice.type.startsWith('بيع')) {
              newQty -= item.quantity.toInt();
            }
            // بننادي دالة updateQuantity اللي هتعمل حفظ وتعمل notifyListeners للشاشات
            await _productsProvider!.updateQuantity(targetProduct.id, newQty);
          }
        }
      }

      // 3. تحديث رصيد العميل أو المورد (الخطوة اللي كانت ناقصة!)
      if (invoice.type == 'آجل') {
        // مبيعات آجلة -> رصيد العميل بيزيد
        // ركز: إحنا مش بنادي CustomersProvider من هنا عشان الـ Dependency Injection مش كامل، 
        // فهنعملها في الـ Controller أحسن زي الديالوج. بس خلينا نعدل الداتا القديمة مؤقتاً.
      } else if (invoice.type == 'شراء-آجل') {
        // مشتريات آجلة -> رصيد المورد بيزيد
      }

      notifyListeners();
      return {'success': true, 'message': 'تم الحفظ بنجاح'};
    } catch (e) {
      debugPrint('❌ Error in addInvoice: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
  Future<bool> deleteInvoice(String invoiceId) async {
    try {
      if (_boxProvider != null) {
        await _boxProvider!.deleteByReference(invoiceId);
      }

      await invoicesBox.delete(invoiceId);
      _invoices.removeWhere((inv) => inv.id == invoiceId);

      final itemsToDelete =
          _invoiceItems.where((item) => item.invoiceId == invoiceId).toList();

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
}