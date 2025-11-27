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

  // تحميل الفواتير والعناصر (يدعم Invoice/Map قديم)
  void loadInvoices() {
    _isLoading = true;
    notifyListeners();

    try {
      final List<Invoice> convertedInvoices = [];
      final List<InvoiceItem> convertedItems = [];

      for (var value in invoicesBox.values) {
        try {
          if (value is Invoice) {
            convertedInvoices.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value as Map);
            convertedInvoices.add(_mapToInvoice(map));
          }
        } catch (e) {
          print('⚠️ Skip invoice: $e');
        }
      }

      for (var value in itemsBox.values) {
        try {
          if (value is InvoiceItem) {
            convertedItems.add(value);
          } else if (value is Map) {
            final map = Map<String, dynamic>.from(value as Map);
            convertedItems.add(_mapToInvoiceItem(map));
          }
        } catch (e) {
          print('⚠️ Skip invoice item: $e');
        }
      }

      _invoices = convertedInvoices;
      _invoiceItems = convertedItems;
      print('✅ Loaded ${_invoices.length} invoices and ${_invoiceItems.length} items');
    } catch (e) {
      print('❌ Error loading invoices: $e');
      _invoices = [];
      _invoiceItems = [];
    }

    _isLoading = false;
    notifyListeners();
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
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return DateTime.now();
  }

  int generateInvoiceNo() {
    if (_invoices.isEmpty) {
      return 1001;
    }
    final maxNo =
        _invoices.map((inv) => inv.invoiceNo).reduce((a, b) => a > b ? a : b);
    return maxNo + 1;
  }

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
        return {'success': false, 'message': 'Invalid customer'};
      }

      if (items.isEmpty) {
        return {'success': false, 'message': 'No items added'};
      }

      double subtotal = 0;
      for (var item in items) {
        double amount = 0;
        if (item.containsKey('amount') && item['amount'] != null) {
          final val = item['amount'];
          amount = val is double
              ? val
              : val is int
                  ? val.toDouble()
                  : double.tryParse(val.toString()) ?? 0;
        }
        subtotal += amount;
      }

      double discountValue = discount > 0 ? discount : 0;
      double taxValue = tax > 0 ? tax : 0;
      double shippingValue = shipping > 0 ? shipping : 0;
      double total = subtotal - discountValue + taxValue + shippingValue;

      if (total <= 0) {
        return {'success': false, 'message': 'Total must be greater than 0'};
      }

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

      await invoicesBox.put(invoice.id, invoice);
      _invoices.add(invoice);

      for (var item in items) {
        try {
          final invoiceItem = InvoiceItem(
            id: const Uuid().v4(),
            invoiceId: invoiceId,
            productId: item['productId'] as String? ?? '',
            productName: item['productName'] as String?,
            quantity: item['quantity'] as int? ?? 1,
            price: _toDouble(item['price']),
            amount: _toDouble(item['amount']),
            costPrice: _toDouble(item['costPrice']),
          );

          await itemsBox.put(invoiceItem.id, invoiceItem);
          _invoiceItems.add(invoiceItem);
        } catch (itemError) {
          print('Error saving invoice item: $itemError');
        }
      }

      // تسجيل حركة الصندوق للمبيعات/المشتريات النقدي
      if (boxProvider != null &&
          paymentMethod == 'cash' &&
          paidAmount != null &&
          paidAmount > 0) {
        final isSale = !type.startsWith('شراء');
        final boxType = isSale ? 'in' : 'out';
        final boxSource = isSale ? 'sale' : 'purchase';

        await boxProvider!.addTransaction(
          type: boxType,
          amount: paidAmount,
          source: boxSource,
          referenceId: invoiceId,
          note: isSale
              ? 'فاتورة مبيعات #${invoice.invoiceNo}'
              : 'فاتورة شراء #${invoice.invoiceNo}',
          partyName: customerName,
        );
      }

      notifyListeners();
      return {
        'success': true,
        'message': '',
        'invoiceId': invoiceId,
        'invoiceNo': invoice.invoiceNo,
      };
    } catch (e) {
      print('Error saving invoice: $e');
      return {'success': false, 'message': '$e'};
    }
  }

  List<InvoiceItem> getInvoiceItems(String invoiceId) {
    return _invoiceItems.where((item) => item.invoiceId == invoiceId).toList();
  }

  Future<bool> deleteInvoice(String invoiceId) async {
    try {
      if (boxProvider != null) {
        await boxProvider!.deleteByReference(invoiceId);
      }

      await invoicesBox.delete(invoiceId);
      _invoices.removeWhere((inv) => inv.id == invoiceId);

      final itemsToDelete =
          _invoiceItems.where((item) => item.invoiceId == invoiceId).toList();
      for (var item in itemsToDelete) {
        await itemsBox.delete(item.key);
      }

      _invoiceItems.removeWhere((item) => item.invoiceId == invoiceId);
      notifyListeners();
      return true;
    } catch (e) {
      print('Error deleting invoice: $e');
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
