import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/customer.dart';
import '../../models/invoice.dart';
import '../../models/invoice_item.dart';
import '../../models/product.dart';
import '../../providers/box_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/ledger_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/receipt_printer_service.dart';

class AddSaleController extends ChangeNotifier {
  final BuildContext context;
  bool _isDisposed = false;

  AddSaleController(this.context) {
    notesController = TextEditingController(
      text: context.read<SettingsProvider>().defaultNotes,
    );
  }

  String? selectedCustomerId;
  String? selectedCustomerName;

  String invoiceType = 'نقدي';
  String customerType = 'قطاعي';

  DateTime invoiceDate = DateTime.now();

  late TextEditingController notesController;

  bool isSaving = false;
  final List<String> invoiceTypes = ['نقدي', 'آجل'];

  List<Map<String, dynamic>> lineItems = [];

  final TextEditingController mobileProductController = TextEditingController();
  final TextEditingController mobileDescController = TextEditingController();
  final TextEditingController mobileQtyController = TextEditingController(text: '1');
  final TextEditingController mobilePriceController = TextEditingController();

  final FocusNode mobileProductFocus = FocusNode();
  final FocusNode mobileQtyFocus = FocusNode();
  final FocusNode mobilePriceFocus = FocusNode();

  Product? mobileSelectedProduct;
  bool desktopRowsInitialized = false;

  Map<String, dynamic> newLineItem() => {
        'productController': TextEditingController(),
        'descController': TextEditingController(),
        'qtyController': TextEditingController(text: '1'),
        'priceController': TextEditingController(),
        'selectedProduct': null,
        'customCost': 0.0, // 🔴 لتخزين تكلفة الخدمات المسحوبة
        'productFocus': FocusNode(),
        'qtyFocus': FocusNode(),
        'priceFocus': FocusNode(),
      };

  void ensureDesktopRows() {
    if (desktopRowsInitialized) return;
    desktopRowsInitialized = true;

    if (lineItems.isEmpty) {
      lineItems = List.generate(6, (_) => newLineItem());
      if (!_isDisposed) notifyListeners();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isDisposed || lineItems.isEmpty || !context.mounted) return;
        FocusScope.of(context).requestFocus(lineItems[0]['productFocus'] as FocusNode);
      });
    }
  }

  // 🔴 تعديل الإجمالي عشان يخصم قيمة الكوبونات والخصومات
  double get total => lineItems.fold(0.0, (sum, item) {
        final product = item['selectedProduct'] as Product?;
        if (product == null) return sum;

        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 0;
        final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0;
        
        if (product.type == 'discount') {
          return sum - (qty * price);
        }
        return sum + (qty * price);
      });

  List<MapEntry<int, Map<String, dynamic>>> get confirmedItemsEntries =>
      lineItems.asMap().entries.where((e) => e.value['selectedProduct'] != null).toList();

  bool get hasPendingMobileDraft {
    return mobileSelectedProduct != null ||
        mobileProductController.text.trim().isNotEmpty ||
        mobileDescController.text.trim().isNotEmpty ||
        mobilePriceController.text.trim().isNotEmpty ||
        mobileQtyController.text.trim() != '1';
  }

  String getStoreName() {
    if (_isDisposed || !context.mounted) return 'اسم المحل';
    final v = context.read<SettingsProvider>().companyName.trim();
    return v.isNotEmpty ? v : 'اسم المحل';
  }

  String getStorePhone() {
    if (_isDisposed || !context.mounted) return '';
    return context.read<SettingsProvider>().companyPhone.trim();
  }

  String getStoreAddress() {
    if (_isDisposed || !context.mounted) return '';
    return context.read<SettingsProvider>().companyAddress.trim();
  }

  String getPrinterName() {
    if (_isDisposed || !context.mounted) return 'Microsoft Print to PDF';
    final v = context.read<SettingsProvider>().printerName.trim();
    return v.isNotEmpty ? v : 'Microsoft Print to PDF';
  }

  String? getLogoPath() {
    if (_isDisposed || !context.mounted) return null;
    final path = context.read<SettingsProvider>().logoPath?.trim();
    return (path == null || path.isEmpty) ? null : path;
  }

  String getUserName() {
    if (_isDisposed || !context.mounted) return 'المستخدم';
    final v = context.read<SettingsProvider>().userName.trim();
    return v.isNotEmpty ? v : 'المستخدم';
  }

  Customer? getSelectedCustomer() {
    if (selectedCustomerId == null || _isDisposed || !context.mounted) return null;
    return context.read<CustomersProvider>().getCustomerById(selectedCustomerId!);
  }

  void selectCustomer(String id, String name) {
    selectedCustomerId = id;
    selectedCustomerName = name;
    if (!_isDisposed) notifyListeners();
  }

  void setCustomerType(String type) {
    customerType = type;
    updateAllPricesByCustomerType();
  }

  void setInvoiceType(String type) {
    invoiceType = type;
    if (!_isDisposed) notifyListeners();
  }

  void updateAllPricesByCustomerType() {
    for (final item in lineItems) {
      final p = item['selectedProduct'] as Product?;
      if (p != null) {
        (item['priceController'] as TextEditingController).text =
            (customerType == 'تجاري' ? p.wholesalePrice : p.salePrice).toString();
      }
    }
    if (mobileSelectedProduct != null) {
      mobilePriceController.text = (customerType == 'تجاري'
              ? mobileSelectedProduct!.wholesalePrice
              : mobileSelectedProduct!.salePrice)
          .toString();
    }
    if (!_isDisposed) notifyListeners();
  }

  void removeLineItem(int index) {
    final item = lineItems[index];
    (item['productController'] as TextEditingController).dispose();
    (item['descController'] as TextEditingController).dispose();
    (item['qtyController'] as TextEditingController).dispose();
    (item['priceController'] as TextEditingController).dispose();
    (item['productFocus'] as FocusNode).dispose();
    (item['qtyFocus'] as FocusNode).dispose();
    (item['priceFocus'] as FocusNode).dispose();

    lineItems.removeAt(index);
    if (!_isDisposed) notifyListeners();
  }

  Future<void> selectMobileDraftProduct(Product product) async {
    mobileSelectedProduct = product;
    mobileProductController.text = product.name;
    mobilePriceController.text = (customerType == 'تجاري' ? product.wholesalePrice : product.salePrice).toString();
    mobileQtyController.text = '1';

    await commitMobileDraft();
  }

  Future<void> handleMobileDraftValue(String value) async {
    if (value.trim().isEmpty || _isDisposed || !context.mounted) return;
    final products = context.read<ProductsProvider>().products;

    final byBarcode = products.where(
      (p) => p.barcode != null && p.barcode!.trim() == value.trim(),
    ).toList();

    if (byBarcode.isNotEmpty) {
      await selectMobileDraftProduct(byBarcode.first);
      return;
    }

    final byName = products.where(
      (p) => p.name.toLowerCase() == value.toLowerCase(),
    ).toList();

    if (byName.isNotEmpty) {
      await selectMobileDraftProduct(byName.first);
      return;
    }

    showSnack('اختر المنتج من القائمة أو امسح باركود صحيح', Colors.orange);
  }

  void clearMobileDraft({bool keepFocus = true}) {
    mobileSelectedProduct = null;
    mobileProductController.clear();
    mobileDescController.clear();
    mobileQtyController.text = '1';
    mobilePriceController.clear();
    if (!_isDisposed) notifyListeners();

    if (keepFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isDisposed || !context.mounted) return;
        FocusScope.of(context).requestFocus(mobileProductFocus);
      });
    }
  }

  // ══════════════════════════════════════════════════════════════
  // النوافذ المنبثقة الذكية (للخدمات والخصومات)
  // ══════════════════════════════════════════════════════════════
  Future<Map<String, dynamic>?> _showServicePricingDialog(Product product) async {
    double cost = product.purchasePrice;
    double price = product.salePrice;
    
    final costCtrl = TextEditingController(text: cost > 0 ? cost.toString() : '');
    final priceCtrl = TextEditingController(text: price > 0 ? price.toString() : '');

    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('تفاصيل الخدمة: ${product.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (product.linkedAccountId != null)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blue.shade200)),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 18),
                    SizedBox(width: 8),
                    Expanded(child: Text('سيتم سحب التكلفة من المحفظة المربوطة تلقائياً', style: TextStyle(color: Colors.blue, fontSize: 12))),
                  ],
                ),
              ),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'التكلفة (المسحوب من الماكينة)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.arrow_upward, color: Colors.red)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'سعر البيع (المُحصّل من العميل)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.arrow_downward, color: Colors.green)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white),
            onPressed: () {
              final c = double.tryParse(costCtrl.text) ?? 0;
              final p = double.tryParse(priceCtrl.text) ?? 0;
              Navigator.pop(ctx, {'cost': c, 'price': p});
            },
            child: const Text('تأكيد وإضافة'),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>?> _showDiscountDialog(Product product) async {
    final valCtrl = TextEditingController();
    bool isPercentage = false; // هل الخصم نسبة مئوية؟

    // حساب إجمالي الفاتورة الحالي (للمنتجات والخدمات فقط بدون خصومات سابقة)
    double currentSubtotal = lineItems.where((i) {
      final p = i['selectedProduct'] as Product?;
      return p != null && p.type != 'discount';
    }).fold(0.0, (sum, i) {
      final q = double.tryParse((i['qtyController'] as TextEditingController).text) ?? 0;
      final p = double.tryParse((i['priceController'] as TextEditingController).text) ?? 0;
      return sum + (q * p);
    });

    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSB) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('تطبيق خصم: ${product.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('الإجمالي قبل الخصم: ${currentSubtotal.toStringAsFixed(2)} ج.م', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('مبلغ', style: TextStyle(fontSize: 13)),
                          value: false,
                          groupValue: isPercentage,
                          onChanged: (val) => setStateSB(() => isPercentage = val!),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('نسبة %', style: TextStyle(fontSize: 13)),
                          value: true,
                          groupValue: isPercentage,
                          onChanged: (val) => setStateSB(() => isPercentage = val!),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: valCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: isPercentage ? 'النسبة المئوية (%)' : 'قيمة الخصم (ج.م)', 
                      border: const OutlineInputBorder(), 
                      prefixIcon: const Icon(Icons.money_off, color: Colors.red)
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, foregroundColor: Colors.white),
                  onPressed: () {
                    double inputVal = double.tryParse(valCtrl.text) ?? 0;
                    double finalDiscountValue = 0.0;
                    
                    if (isPercentage) {
                      finalDiscountValue = currentSubtotal * (inputVal / 100);
                    } else {
                      finalDiscountValue = inputVal;
                    }
                    
                    // منع خصم أكبر من الفاتورة
                    if (finalDiscountValue > currentSubtotal) {
                      finalDiscountValue = currentSubtotal;
                    }

                    Navigator.pop(ctx, {'discount': finalDiscountValue});
                  },
                  child: const Text('تطبيق الخصم'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> commitMobileDraft() async {
    final product = mobileSelectedProduct;
    final productText = mobileProductController.text.trim();
    double qty = double.tryParse(mobileQtyController.text.trim()) ?? 0;
    double price = double.tryParse(mobilePriceController.text.trim()) ?? 0;

    if (productText.isNotEmpty && product == null) {
      showSnack('اختر المنتج من القائمة أولًا', Colors.orange);
      return;
    }
    if (product == null) {
      showSnack('أدخل منتجًا أولًا', Colors.red);
      return;
    }
    if (qty <= 0) {
      showSnack('أدخل كمية صحيحة', Colors.red);
      return;
    }

    double costPrice = product.purchasePrice;

    // 🔴 الشقلبة الذكية أثناء البيع 🔴
    if (product.type == 'service') {
      final result = await _showServicePricingDialog(product);
      if (result == null) return; // المستخدم ألغى الإضافة
      costPrice = result['cost'];
      price = result['price'];
      qty = 1; // الخدمة بتنزل بكمية 1 غالباً
    } else if (product.type == 'discount') {
      final result = await _showDiscountDialog(product);
      if (result == null) return;
      price = result['discount'];
      costPrice = 0;
      qty = 1;
    } else {
      // للمخزون العادي
      if (price <= 0) {
        showSnack('أدخل سعر صحيح', Colors.red);
        return;
      }
      if (product.quantity < qty) {
        showSnack('المنتج "${product.name}" غير متوفر. المتاح: ${product.quantity}', Colors.red);
        return;
      }
    }

    final existingIndex = lineItems.indexWhere((item) {
      final p = item['selectedProduct'] as Product?;
      return p != null && p.id == product.id;
    });

    if (existingIndex != -1 && product.type == 'inventory') {
      final existingQtyCtrl = lineItems[existingIndex]['qtyController'] as TextEditingController;
      final currentQty = double.tryParse(existingQtyCtrl.text) ?? 0;
      final newQty = currentQty + qty;

      if (product.quantity < newQty) {
        showSnack('لا يمكن زيادة "${product.name}" لأكثر من المتاح: ${product.quantity}', Colors.red);
        return;
      }

      existingQtyCtrl.text = (newQty % 1 == 0 ? newQty.toInt() : newQty).toString();
      if (!_isDisposed) notifyListeners();
    } else {
      final item = newLineItem();
      (item['productController'] as TextEditingController).text = product.name;
      (item['descController'] as TextEditingController).text = mobileDescController.text.trim();
      (item['qtyController'] as TextEditingController).text = (qty % 1 == 0 ? qty.toInt() : qty).toString();
      (item['priceController'] as TextEditingController).text = price.toString();
      
      item['customCost'] = costPrice; // تخزين التكلفة الفعلية للخدمة
      item['selectedProduct'] = product;
      lineItems.add(item);
      if (!_isDisposed) notifyListeners();
    }

    clearMobileDraft();
  }

  void editMobileItem(int originalIndex) {
    final item = lineItems[originalIndex];
    final product = item['selectedProduct'] as Product?;
    if (product == null) return;

    mobileSelectedProduct = product;
    mobileProductController.text = (item['productController'] as TextEditingController).text;
    mobileDescController.text = (item['descController'] as TextEditingController).text;
    mobileQtyController.text = (item['qtyController'] as TextEditingController).text;
    mobilePriceController.text = (item['priceController'] as TextEditingController).text;

    lineItems.removeAt(originalIndex);
    if (!_isDisposed) notifyListeners();

    (item['productController'] as TextEditingController).dispose();
    (item['descController'] as TextEditingController).dispose();
    (item['qtyController'] as TextEditingController).dispose();
    (item['priceController'] as TextEditingController).dispose();
    (item['productFocus'] as FocusNode).dispose();
    (item['qtyFocus'] as FocusNode).dispose();
    (item['priceFocus'] as FocusNode).dispose();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed || !context.mounted) return;
      FocusScope.of(context).requestFocus(mobileQtyFocus);
    });
  }

  void editLastItem() {
    if (_isDisposed || !context.mounted) return;
    final items = confirmedItemsEntries;
    if (items.isEmpty) {
      showSnack('لا توجد منتجات مضافة لتعديلها', Colors.orange);
      return;
    }
    final lastEntry = items.last;
    editMobileItem(lastEntry.key);
  }

  // ══════════════════════════════════════════════════════════════
  // دالة الحفظ الرئيسية (الضربة القاضية)
  // ══════════════════════════════════════════════════════════════
  Future<void> saveSale({required bool isMobile}) async {
    final validItems = lineItems.where((i) => i['selectedProduct'] != null).toList();

    if (validItems.isEmpty) {
      showSnack('الفاتورة فارغة أو لم يتم تأكيد إضافة المنتجات!', Colors.red);
      return;
    }
    if (invoiceType == 'آجل' && selectedCustomerId == null) {
      showSnack('يجب اختيار عميل للفاتورة الآجلة!', Colors.red);
      return;
    }

    isSaving = true;
    notifyListeners();

    try {
      final String newInvoiceId = const Uuid().v4();
      final int newInvoiceNo = context.read<InvoicesProvider>().generateInvoiceNo();

      double totalInventorySales = 0.0;
      double totalInventoryCost = 0.0;
      double totalDiscountValue = 0.0;
      List<Map<String, dynamic>> servicesList = [];
      
      double invoiceSubtotal = 0.0;

      final items = validItems.map((item) {
        final product = item['selectedProduct'] as Product;
        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 1.0;
        final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0.0;
        final cost = item['customCost'] as double? ?? product.purchasePrice; 
        final amount = qty * price;
        
        if (product.type == 'inventory') {
          totalInventorySales += amount;
          totalInventoryCost += (qty * cost);
          invoiceSubtotal += amount;
        } else if (product.type == 'service') {
          servicesList.add({
            'accountId': product.linkedAccountId,
            'cost': cost * qty, 
            'price': amount,
            'name': product.name,
          });
          invoiceSubtotal += amount;
        } else if (product.type == 'discount') {
          totalDiscountValue += amount; // تجميع قيمة الخصومات
        }

        return InvoiceItem(
          id: const Uuid().v4(),
          invoiceId: newInvoiceId,
          productId: product.id,
          productName: product.name,
          quantity: qty.toInt(),
          // 🔴 بنحط السعر بالسالب لو خصم عشان يبان في البون مطروح
          price: product.type == 'discount' ? -price : price, 
          costPrice: cost,
          amount: product.type == 'discount' ? -amount : amount,
          description: (item['descController'] as TextEditingController).text,
        );
      }).toList();

      double finalInvoiceTotal = invoiceSubtotal - totalDiscountValue;
      if (finalInvoiceTotal < 0) finalInvoiceTotal = 0;

      final newInvoice = Invoice(
        id: newInvoiceId,
        invoiceNo: newInvoiceNo,
        date: invoiceDate,
        customerId: selectedCustomerId ?? 'cash_customer',
        customerName: selectedCustomerName ?? 'عميل نقدي',
        type: invoiceType, 
        subtotal: invoiceSubtotal,
        discount: totalDiscountValue,
        total: finalInvoiceTotal,
        notes: notesController.text,
      );

      final result = await context.read<InvoicesProvider>().addInvoice(newInvoice, items);

      if (result['success'] == true) {
        
        // 1. خصم البضاعة الملموسة من المخزون
        final productsP = context.read<ProductsProvider>();
        for (var item in items) {
          final p = productsP.getProductById(item.productId);
          if (p != null && p.type == 'inventory') {
            await productsP.updateQuantity(p.id, p.quantity - item.quantity);
          }
        }

        // 2. تحديث رصيد العميل
        if (invoiceType == 'آجل' && selectedCustomerId != null) {
          final customersP = context.read<CustomersProvider>();
          final customer = customersP.getCustomerById(selectedCustomerId!);
          if (customer != null) {
            customer.balance += newInvoice.total;
            await customersP.updateCustomer(customer);
          }
        }

        // 3. توجيه المايسترو (الدفتر المحاسبي)
        await context.read<LedgerProvider>().postSale(
          invoiceId: newInvoice.id,
          invoiceNo: newInvoice.invoiceNo.toString(),
          totalInventorySales: totalInventorySales,
          totalDiscount: totalDiscountValue,
          totalInventoryCost: totalInventoryCost,
          servicesList: servicesList,
          customerId: selectedCustomerId,
          isCash: invoiceType == 'نقدي',
        );

        if (context.mounted) {
          showPrintOptions(newInvoice, validItems); 
        }
      } else {
        throw Exception(result['message']);
      }
    } catch (e) {
      debugPrint('❌ Error saving sale: $e');
      if (context.mounted) showSnack('حدث خطأ: $e', Colors.red);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void showPrintOptions(Invoice invoice, List<Map<String, dynamic>> items) {
    if (_isDisposed || !context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        Future<void> doPrint() async {
          Navigator.pop(ctx);
          if (_isDisposed) return;
          showSnack('جاري الطباعة...', const Color(0xFF8C9DA8));

          try {
            // 🔴 التعديل هنا: فلترة الخصومات عشان متظهرش كسطر في البون
            final receiptItems = items.where((item) {
              final product = item['selectedProduct'] as Product;
              return product.type != 'discount'; 
            }).map((item) {
              final product = item['selectedProduct'] as Product;
              final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 1.0;
              final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0.0;

              return ReceiptItem(
                name: product.name,
                description: (item['descController'] as TextEditingController).text,
                quantity: qty.toInt(),
                price: price,
                total: qty * price,
              );
            }).toList();

            await ReceiptPrinterService.printProfessionalReceipt(
              printerName: getPrinterName(),
              storeName: getStoreName(),
              phone: getStorePhone(),
              address: getStoreAddress(),
              logoPath: getLogoPath(),
              invoiceNumber: invoice.invoiceNo.toString(),
              date: DateFormat('yyyy-MM-dd HH:mm').format(invoice.date),
              customerName: invoice.customerName ?? 'عميل',
              cashierName: getUserName(),
              items: receiptItems,
              totalAmount: invoice.subtotal, // 🔴 الإجمالي قبل الخصم
              discount: invoice.discount ?? 0, // 🔴 قيمة الخصم
              netAmount: invoice.total, // 🔴 الصافي بعد الخصم
              paymentMethod: invoiceType == 'نقدي' ? 'cash' : 'deferred',
              paidAmount: invoiceType == 'نقدي' ? invoice.total : 0,
              notes: invoice.notes,
            );

            if (!_isDisposed && context.mounted) Navigator.pop(context);
          } catch (e) {
            if (!_isDisposed) showSnack('خطأ في الطباعة: $e', Colors.red);
          }
        }
        // ... (باقي كود الديالوج كما هو بدون تغيير)
        return KeyboardListener(
          focusNode: FocusNode()..requestFocus(),
          autofocus: true,
          onKeyEvent: (event) {
            if (event is! KeyDownEvent) return;
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.f2) {
              doPrint();
            } else if (key == LogicalKeyboardKey.escape) {
              Navigator.pop(ctx);
              Navigator.pop(context);
            }
          },
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: const Color(0xFFF6FAFC),
            title: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Color(0xFF7A9BAA)),
                SizedBox(width: 8),
                Text('تم حفظ الفاتورة'),
              ],
            ),
            content: Text('تم حفظ فاتورة البيع رقم ${invoice.invoiceNo}\nهل تريد طباعة الفاتورة الآن؟'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('تخطي  [Esc]'),
              ),
              ElevatedButton.icon(
                onPressed: doPrint,
                icon: const Icon(Icons.print),
                label: const Text('طباعة  [F2]'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8C9DA8),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  void confirmCancel() {
    if (_isDisposed || !context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الفاتورة'),
        content: const Text('هل تريد إلغاء الفاتورة الحالية؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('رجوع')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (context.mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  void showSnack(String msg, Color color) {
    if (_isDisposed || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  List<Map<String, dynamic>> getCustomerTransactions() {
    if (selectedCustomerId == null || _isDisposed || !context.mounted) return [];
    final ip = context.read<InvoicesProvider>();
    final pp = context.read<PaymentsProvider>();

    final invoices = ip.invoices
        .where((inv) => inv.customerId == selectedCustomerId)
        .map((inv) => {'type': 'invoice', 'invoiceNo': inv.invoiceNo, 'amount': inv.total, 'date': inv.date})
        .toList();

    final payments = pp.payments
        .where((p) => p.partyId == selectedCustomerId)
        .map((p) => {'type': p.type, 'amount': p.amount, 'date': p.date, 'invoiceNo': 0})
        .toList();

    return [...invoices, ...payments]
      ..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
  }

  InputDecoration inputDecoration(String hintOrLabel, IconData icon, {bool isHint = false}) => InputDecoration(
        labelText: isHint ? null : hintOrLabel,
        hintText: isHint ? hintOrLabel : null,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: Icon(icon, color: const Color(0xFF8A9AA5), size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFD7E1E8)),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFB8CBD5)),
          borderRadius: BorderRadius.circular(12),
        ),
      );

  @override
  void dispose() {
    _isDisposed = true;
    notesController.dispose();
    mobileProductController.dispose();
    mobileDescController.dispose();
    mobileQtyController.dispose();
    mobilePriceController.dispose();
    mobileProductFocus.dispose();
    mobileQtyFocus.dispose();
    mobilePriceFocus.dispose();

    for (final item in lineItems) {
      (item['productController'] as TextEditingController).dispose();
      (item['descController'] as TextEditingController).dispose();
      (item['qtyController'] as TextEditingController).dispose();
      (item['priceController'] as TextEditingController).dispose();
      (item['productFocus'] as FocusNode).dispose();
      (item['qtyFocus'] as FocusNode).dispose();
      (item['priceFocus'] as FocusNode).dispose();
    }
    super.dispose();
  }

  Future<void> openAddCustomerDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.person_add_alt_1, color: Color(0xFF7F95A3)),
          SizedBox(width: 8),
          Text('إضافة عميل جديد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم العميل',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم التليفون',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              
              final newCustomer = Customer(
                id: const Uuid().v4(),
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                balance: 0,
              );
              
              await context.read<CustomersProvider>().addCustomer(newCustomer);
              
              selectedCustomerId = newCustomer.id;
              selectedCustomerName = newCustomer.name;
              notifyListeners(); 
              
              Navigator.pop(ctx);
            },
            icon: const Icon(Icons.save),
            label: const Text('حفظ'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8C9DA8),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}