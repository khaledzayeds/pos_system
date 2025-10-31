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
  bool _isLoading = false;

  InvoicesProvider() {
    _invoicesBox = HiveService.getBox(HiveService.invoicesBox);
    _itemsBox = HiveService.getBox(HiveService.invoiceItemsBox);
    loadInvoices();
  }

  List<Invoice> get invoices => _invoices;
  bool get isLoading => _isLoading;
  int get invoicesCount => _invoices.length;

  void loadInvoices() {
    _isLoading = true;
    notifyListeners();
    _invoices = _invoicesBox.values.cast<Invoice>().toList();
    _isLoading = false;
    notifyListeners();
  }

  int generateInvoiceNo() {
    if (_invoices.isEmpty) return 1001;
    final maxNo = _invoices.map((inv) => inv.invoiceNo).reduce((a, b) => a > b ? a : b);
    return maxNo + 1;
  }

  Future<Map<String, dynamic>> saveInvoice({
    required String customerId,
    required String customerName,
    required String type,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    try {
      if (customerId.isEmpty) {
        return {'success': false, 'message': 'يجب اختيار عميل'};
      }

      if (items.isEmpty) {
        return {'success': false, 'message': 'يجب إضافة منتج واحد على الأقل'};
      }

      double total = 0;
      for (var item in items) {
        total += item['amount'] as double;
      }

      if (total <= 0) {
        return {'success': false, 'message': 'الإجمالي يجب أن يكون أكبر من صفر'};
      }

      final invoiceId = const Uuid().v4();
      final invoice = Invoice(
        id: invoiceId,
        invoiceNo: generateInvoiceNo(),
        date: DateTime.now(),
        customerId: customerId,
        customerName: customerName,
        type: type,
        total: total,
        notes: notes,
      );

      await _invoicesBox.put(invoice.id, invoice);
      _invoices.add(invoice);

      for (var item in items) {
        final invoiceItem = InvoiceItem(
          id: const Uuid().v4(),
          invoiceId: invoiceId,
          productId: item['productId'] as String,
          productName: item['productName'] as String?,
          description: item['description'] as String?,
          quantity: item['quantity'] as int,
          price: item['price'] as double,
          amount: item['amount'] as double,
          costPrice: item['costPrice'] as double,
        );
        await _itemsBox.put(invoiceItem.id, invoiceItem);
      }

      notifyListeners();
      return {
        'success': true,
        'message': 'تم حفظ الفاتورة بنجاح',
        'invoiceId': invoiceId,
        'invoiceNo': invoice.invoiceNo,
      };
    } catch (e) {
      return {'success': false, 'message': 'حدث خطأ أثناء الحفظ: $e'};
    }
  }

  List<InvoiceItem> getInvoiceItems(String invoiceId) {
    return _itemsBox.values
        .cast<InvoiceItem>()
        .where((item) => item.invoiceId == invoiceId)
        .toList();
  }

  String generateId() {
    return const Uuid().v4();
  }
}
