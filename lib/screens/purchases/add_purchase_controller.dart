import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meezan/screens/products/add_product_dialog.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

// مسارات متظبطة عشان تطلع من فولدر purchases إلى root المشروع
import '../../models/invoice.dart';
import '../../models/invoice_item.dart';
import '../../models/product.dart';
import '../../models/supplier.dart';
import '../../models/payment.dart';

import '../../providers/box_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/ledger_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/receipt_printer_service.dart';

class AddPurchaseController extends ChangeNotifier {
  final BuildContext context;
  bool _isDisposed = false;

  AddPurchaseController(this.context) {
    notesController = TextEditingController(
      text: context.read<SettingsProvider>().defaultNotes,
    );
  }

  String? selectedSupplierId;
  String? selectedSupplierName;

  String invoiceType = 'نقدي';
  DateTime invoiceDate = DateTime.now();

  late TextEditingController notesController;
  final TextEditingController referenceNoController = TextEditingController(); 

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

  Map<String, dynamic> newLineItem() => {
        'productController': TextEditingController(),
        'descController': TextEditingController(),
        'qtyController': TextEditingController(text: '1'),
        'priceController': TextEditingController(),
        'selectedProduct': null,
      };

  double get total => lineItems.fold(0.0, (sum, item) {
        final product = item['selectedProduct'] as Product?;
        if (product == null) return sum;
        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 0;
        final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0;
        return sum + qty * price;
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

  Supplier? getSelectedSupplier() {
    if (selectedSupplierId == null || _isDisposed || !context.mounted) return null;
    return context.read<SuppliersProvider>().getSupplierById(selectedSupplierId!);
  }

  void selectSupplier(String id, String name) {
    selectedSupplierId = id;
    selectedSupplierName = name;
    if (!_isDisposed) notifyListeners();
  }

  void setInvoiceType(String type) {
    invoiceType = type;
    if (!_isDisposed) notifyListeners();
  }

  void removeLineItem(int index) {
    final item = lineItems[index];
    (item['productController'] as TextEditingController).dispose();
    (item['descController'] as TextEditingController).dispose();
    (item['qtyController'] as TextEditingController).dispose();
    (item['priceController'] as TextEditingController).dispose();

    lineItems.removeAt(index);
    if (!_isDisposed) notifyListeners();
  }

  void selectMobileDraftProduct(Product product) {
    mobileSelectedProduct = product;
    mobileProductController.text = product.name;
    mobilePriceController.text = product.purchasePrice.toString();
    mobileQtyController.text = '1';

    commitMobileDraft();
  }

 // 🔴 التعديل هنا: ضفنا متغير isFromScanner عشان نعرف مصدر الكلمة
  void handleMobileDraftValue(String value, {bool isFromScanner = false}) async {
    if (value.trim().isEmpty || _isDisposed || !context.mounted) return;
    final products = context.read<ProductsProvider>().products;

    final byBarcode = products.where((p) => p.barcode != null && p.barcode!.trim() == value.trim()).toList();
    if (byBarcode.isNotEmpty) {
      selectMobileDraftProduct(byBarcode.first);
      return;
    }

    final byName = products.where((p) => p.name.toLowerCase() == value.toLowerCase()).toList();
    if (byName.isNotEmpty) {
      selectMobileDraftProduct(byName.first);
      return;
    }

    showSnack('المنتج غير موجود، جاري فتح شاشة إضافة منتج جديد...', Colors.orange);
    
    // 🔴 الذكاء هنا: بنعتبره باركود لو جاي من الكاميرا، أو لو عبارة عن أرقام فقط
    bool isBarcode = isFromScanner || RegExp(r'^[0-9]+$').hasMatch(value.trim());

    await openQuickAddProductDialog(
      initialBarcode: isBarcode ? value.trim() : '', 
      initialName: isBarcode ? '' : value.trim()
    );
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

  void commitMobileDraft() {
    final product = mobileSelectedProduct;
    final productText = mobileProductController.text.trim();
    final qty = double.tryParse(mobileQtyController.text.trim()) ?? 0;
    final price = double.tryParse(mobilePriceController.text.trim()) ?? 0;

    if (productText.isNotEmpty && product == null) {
      showSnack('اختر المنتج من القائمة أولًا أو أضفه كمنتج جديد', Colors.orange);
      return;
    }
    if (product == null) {
      showSnack('أدخل منتجًا أولًا', Colors.red);
      return;
    }
    if (qty <= 0 || price <= 0) {
      showSnack('أدخل كمية وسعر شراء صحيحين', Colors.red);
      return;
    }

    final existingIndex = lineItems.indexWhere((item) {
      final p = item['selectedProduct'] as Product?;
      return p != null && p.id == product.id;
    });

    if (existingIndex != -1) {
      final existingQtyCtrl = lineItems[existingIndex]['qtyController'] as TextEditingController;
      final existingPriceCtrl = lineItems[existingIndex]['priceController'] as TextEditingController;
      
      final currentQty = double.tryParse(existingQtyCtrl.text) ?? 0;
      final newQty = currentQty + qty;

      existingQtyCtrl.text = (newQty % 1 == 0 ? newQty.toInt() : newQty).toString();
      existingPriceCtrl.text = price.toString();
      
      if (!_isDisposed) notifyListeners();
    } else {
      final item = newLineItem();
      (item['productController'] as TextEditingController).text = product.name;
      (item['descController'] as TextEditingController).text = mobileDescController.text.trim();
      (item['qtyController'] as TextEditingController).text = (qty % 1 == 0 ? qty.toInt() : qty).toString();
      (item['priceController'] as TextEditingController).text = price.toString();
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

   Future<void> openQuickAddProductDialog({String initialBarcode = '', String initialName = ''}) async {
    if (_isDisposed || !context.mounted) return;

    final Product? result = await showDialog<Product>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AddProductDialog( // اسم الكلاس الجديد
        initialBarcode: initialBarcode,
        initialName: initialName,
      ),
    );
    
    if (result != null && !_isDisposed && context.mounted) {
      selectMobileDraftProduct(result);
    } else {
      clearMobileDraft();
    }
  }

// ══════════════════════════════════════════════════════════════
  // دالة حفظ المشتريات المربوطة بالمحرك المالي (LedgerProvider)
  // ══════════════════════════════════════════════════════════════
 // ══════════════════════════════════════════════════════════════
  // دالة حفظ المشتريات (تحديث مخزون + أرصدة + مالية + طباعة)
  // ══════════════════════════════════════════════════════════════
// ══════════════════════════════════════════════════════════════
  // 1. دالة حفظ فاتورة المشتريات (المعدلة لدعم المنتجات والخدمات)
  // ══════════════════════════════════════════════════════════════
  Future<void> savePurchase({required bool isMobile}) async {
    // فلترة البنود عشان ناخد اللي فيهم منتجات بس (للحماية من الكراش)
    final validItems = lineItems.where((i) => i['selectedProduct'] != null).toList();

    if (validItems.isEmpty) {
      showSnack('الفاتورة فارغة أو لم يتم تأكيد إضافة المنتجات!', Colors.red);
      return;
    }
    if (selectedSupplierId == null) {
      showSnack('يجب اختيار مورد!', Colors.red);
      return;
    }

    isSaving = true;
    notifyListeners();

    try {
      final String newInvoiceId = const Uuid().v4();
      final int newInvoiceNo = context.read<InvoicesProvider>().generateInvoiceNo();

      final newInvoice = Invoice(
        id: newInvoiceId,
        invoiceNo: newInvoiceNo,
        date: invoiceDate,
        customerId: selectedSupplierId ?? 'للمورد',
        customerName: selectedSupplierName ?? 'اسم المورد غير معروف',
        type: 'شراء-$invoiceType', 
        subtotal: total,
        total: total,
        notes: notesController.text,
      );

      // 🔴 المتغيرات الجديدة لفصل البضاعة عن الخدمات في المشتريات
      double totalInventoryPurchases = 0.0;
      double totalServicePurchases = 0.0;

      final items = validItems.map((item) {
        final product = item['selectedProduct'] as Product;
        final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 1.0;
        final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0.0;
        final amount = qty * price;

        // 🔴 التفرقة بين المنتج والخدمة
        if (product.type == 'inventory') {
          totalInventoryPurchases += amount;
        } else if (product.type == 'service') {
          totalServicePurchases += amount;
        }

        return InvoiceItem(
          id: const Uuid().v4(),
          invoiceId: newInvoiceId,
          productId: product.id,
          productName: product.name,
          quantity: qty.toInt(),
          price: price,
          costPrice: price, 
          amount: amount,
          description: (item['descController'] as TextEditingController).text,
        );
      }).toList();

      final result = await context.read<InvoicesProvider>().addInvoice(newInvoice, items);

      if (result['success'] == true) {
        // 1. تحديث المخزون (🔴 للمنتجات المخزنية فقط!)
        final productsP = context.read<ProductsProvider>();
        for (var item in items) {
          final p = productsP.getProductById(item.productId);
          if (p != null && p.type == 'inventory') { // <-- الشرط السحري
            await productsP.updateQuantity(p.id, p.quantity + item.quantity);
            if (item.price > 0) {
              await productsP.updatePurchasePrice(p.id, item.price);
            }
          }
        }

        // 2. تحديث رصيد المورد
        if (invoiceType == 'آجل') {
          final suppliersP = context.read<SuppliersProvider>();
          final supplier = suppliersP.getSupplierById(selectedSupplierId!);
          if (supplier != null) {
            supplier.balance += newInvoice.total;
            await suppliersP.updateSupplier(supplier);
          }
        }

        // 3. ترحيل المحرك المالي
        // 🔴 هنبعت التفاصيل دي للـ LedgerProvider
        await context.read<LedgerProvider>().postPurchase(
          invoiceId: newInvoice.id,
          invoiceNo: newInvoice.invoiceNo.toString(),
          totalInventoryPurchases: totalInventoryPurchases, // قيمة البضاعة الملموسة
          totalServicePurchases: totalServicePurchases,     // قيمة الخدمات المشتراة
          supplierId: selectedSupplierId!,
          isCash: invoiceType == 'نقدي',
        );

        if (context.mounted) {
          showPrintOptions(newInvoice, validItems); 
        }
      } else {
        throw Exception(result['message']);
      }
    } catch (e) {
      debugPrint('❌ Error saving purchase: $e');
      if (context.mounted) showSnack('حدث خطأ: $e', Colors.red);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════
  // 2. دالة طباعة المشتريات بعد الحفظ
  // ══════════════════════════════════════════════════════════════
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
            final receiptItems = items.map((item) {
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
              printerName: context.read<SettingsProvider>().printerName.isEmpty ? 'Microsoft Print to PDF' : context.read<SettingsProvider>().printerName,
              storeName: context.read<SettingsProvider>().companyName.isEmpty ? 'اسم المحل' : context.read<SettingsProvider>().companyName,
              phone: context.read<SettingsProvider>().companyPhone,
              address: context.read<SettingsProvider>().companyAddress,
              logoPath: context.read<SettingsProvider>().logoPath,
              invoiceNumber: invoice.invoiceNo.toString(),
              date: DateFormat('yyyy-MM-dd HH:mm').format(invoice.date),
              customerName: invoice.customerName ?? 'مورد',
              cashierName: context.read<SettingsProvider>().userName.isEmpty ? 'المستخدم' : context.read<SettingsProvider>().userName,
              items: receiptItems,
              totalAmount: invoice.total,
              discount: invoice.discount ?? 0,
              netAmount: invoice.total,
              paymentMethod: invoiceType == 'نقدي' ? 'cash' : 'deferred',
              paidAmount: invoiceType == 'نقدي' ? invoice.total : 0,
              notes: invoice.notes,
            );
            if (!_isDisposed && context.mounted) Navigator.pop(context);
          } catch (e) {
            if (!_isDisposed) showSnack('خطأ في الطباعة: $e', Colors.red);
          }
        }

        return KeyboardListener(
          focusNode: FocusNode()..requestFocus(),
          autofocus: true,
          onKeyEvent: (event) {
            if (event is! KeyDownEvent) return;
            if (event.logicalKey == LogicalKeyboardKey.f2) doPrint();
            else if (event.logicalKey == LogicalKeyboardKey.escape) {
              Navigator.pop(ctx);
              Navigator.pop(context);
            }
          },
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(children: [Icon(Icons.check_circle_outline, color: Colors.green), SizedBox(width: 8), Text('تم الحفظ')]),
            content: Text('تم حفظ فاتورة الشراء رقم ${invoice.invoiceNo}\nهل تريد طباعتها الآن؟'),
            actions: [
              TextButton(onPressed: () { Navigator.pop(ctx); if (context.mounted) Navigator.pop(context); }, child: const Text('تخطي  [Esc]')),
              ElevatedButton.icon(onPressed: doPrint, icon: const Icon(Icons.print), label: const Text('طباعة  [F2]'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white)),
            ],
          ),
        );
      },
    );
  }

  Future<void> openAddSupplierDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.person_add_alt_1, color: Color(0xFF7F95A3)),
          SizedBox(width: 8),
          Text('إضافة مورد جديد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم المورد',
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
              
              final newSupplier = Supplier(
                id: const Uuid().v4(),
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                balance: 0,
              );
              
              await context.read<SuppliersProvider>().addSupplier(newSupplier);
              
              selectedSupplierId = newSupplier.id;
              selectedSupplierName = newSupplier.name;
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  List<Map<String, dynamic>> getSupplierTransactions() {
    if (selectedSupplierId == null || _isDisposed || !context.mounted) return [];
    final ip = context.read<InvoicesProvider>();
    final pp = context.read<PaymentsProvider>();

    final invoices = ip.invoices
        .where((inv) => inv.customerId == selectedSupplierId && inv.type.startsWith('شراء'))
        .map((inv) => {'type': 'invoice', 'invoiceNo': inv.invoiceNo, 'amount': inv.total, 'date': inv.date})
        .toList();

    final payments = pp.payments
        .where((p) => p.partyId == selectedSupplierId && p.partyType == Payment.partySupplier)
        .map((p) => {'type': p.type, 'amount': p.amount, 'date': p.date, 'invoiceNo': 0})
        .toList();

    return [...invoices, ...payments]
      ..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
  }

  InputDecoration inputDecoration(String hintOrLabel, IconData icon, {bool isHint = false}) => InputDecoration(
        labelText: isHint ? null : hintOrLabel,
        hintText: isHint ? hintOrLabel : null,
        isDense: true, filled: true, fillColor: Colors.white,
        prefixIcon: Icon(icon, color: const Color(0xFF8A9AA5), size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFD7E1E8)), borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFB8CBD5)), borderRadius: BorderRadius.circular(12)),
      );

  @override
  void dispose() {
    _isDisposed = true;
    notesController.dispose();
    referenceNoController.dispose();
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
    }
    super.dispose();
  }
}

// ✅ الـ Dialog الجديد لإضافة المنتج بسرعة
class QuickAddProductDialog extends StatefulWidget {
  final String initialBarcode;
  final String initialName;
  
  const QuickAddProductDialog({
    super.key,
    this.initialBarcode = '',
    this.initialName = '',
  });

  @override
  State<QuickAddProductDialog> createState() => _QuickAddProductDialogState();
}

class _QuickAddProductDialogState extends State<QuickAddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  final TextEditingController _purchasePriceController = TextEditingController(text: '0');
  final TextEditingController _salePriceController = TextEditingController(text: '0');
  final TextEditingController _quantityController = TextEditingController(text: '0');
  
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _barcodeController = TextEditingController(text: widget.initialBarcode);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _purchasePriceController.dispose();
    _salePriceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _saving = true);
    
    try {
      final provider = context.read<ProductsProvider>();
      final product = Product(
        id: const Uuid().v4(),
        name: _nameController.text.trim(),
        barcode: _barcodeController.text.trim().isEmpty ? null : _barcodeController.text.trim(),
        quantity: int.tryParse(_quantityController.text.trim()) ?? 0,
        purchasePrice: double.tryParse(_purchasePriceController.text.trim()) ?? 0,
        salePrice: double.tryParse(_salePriceController.text.trim()) ?? 0,
        minStock: 5,
        wholesalePrice: 0,
        // باقي الحقول الافتراضية
        type: 'inventory',
        isAutoBarcode: false,
        imagePath: null,
      );
      
      await provider.addProduct(product);
      
      if (!mounted) return;
      Navigator.pop(context, product);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    isDense: true,
    filled: true,
    fillColor: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450, maxHeight: 500),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'إضافة منتج جديد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: _dec('اسم المنتج'),
                validator: (v) => v?.trim().isEmpty ?? true ? 'الاسم مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _barcodeController,
                decoration: _dec('الباركود (اختياري)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _purchasePriceController,
                      decoration: _dec('سعر الشراء'),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _salePriceController,
                      decoration: _dec('سعر البيع'),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityController,
                decoration: _dec('الكمية الافتراضية'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8C9DA8),
                      foregroundColor: Colors.white,
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('حفظ المنتج'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}