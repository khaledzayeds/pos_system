import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

import '../providers/box_provider.dart';
import '../providers/products_provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/payments_provider.dart';

import '../models/product.dart';
import '../models/supplier.dart';
import '../models/payment.dart';

import '../screens/add_supplier_screen.dart'; // تأكد من المسار

class AddPurchaseScreen extends StatefulWidget {
  const AddPurchaseScreen({Key? key}) : super(key: key);

  @override
  State<AddPurchaseScreen> createState() => _AddPurchaseScreenState();
}

class _AddPurchaseScreenState extends State<AddPurchaseScreen> {
  String? selectedSupplierId;
  String invoiceType = 'نقدي';
  DateTime invoiceDate = DateTime.now();
  final _notesController = TextEditingController();
  bool _isSaving = false;

  final List<String> invoiceTypes = ['نقدي', 'آجل', 'مرتجع'];

  // قائمة الصفوف (المنتجات)
  List<Map<String, dynamic>> lineItems = List.generate(1, (index) => {
        'productController': TextEditingController(),
        'descController': TextEditingController(),
        'qtyController': TextEditingController(text: '1'),
        'priceController': TextEditingController(),
        'selectedProduct': null,
        'suggestions': <Product>[],
      });

  double get total {
    return lineItems.fold(0.0, (sum, item) {
      double qty = double.tryParse(item['qtyController'].text) ?? 0;
      double price = double.tryParse(item['priceController'].text) ?? 0;
      return sum + (qty * price);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (var item in lineItems) {
      (item['productController'] as TextEditingController).dispose();
      (item['descController'] as TextEditingController).dispose();
      (item['qtyController'] as TextEditingController).dispose();
      (item['priceController'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  void _selectProduct(int index, Product product) {
    setState(() {
      lineItems[index]['selectedProduct'] = product;
      lineItems[index]['productController'].text = product.name;
      lineItems[index]['descController'].text = product.category ?? '';
      lineItems[index]['priceController'].text =
          product.purchasePrice.toString();
    });
  }

  Future<void> _openAddSupplierDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 520,
          child: const AddSupplierScreen(),
        ),
      ),
    );

    if (!mounted) return;
    final suppliersProvider = context.read<SuppliersProvider>();
    // suppliersProvider.loadSuppliers();

    if (suppliersProvider.suppliers.isNotEmpty) {
      final last = suppliersProvider.suppliers.last;
      setState(() {
        selectedSupplierId = last.id;
      });
    }
  }

  void _confirmCancel() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الإلغاء'),
        content: const Text('هل تريد إلغاء الفاتورة والعودة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('نعم', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _savePurchase() async {
    if (_isSaving) return;

    final suppliersProvider = context.read<SuppliersProvider>();
    final productsProvider = context.read<ProductsProvider>();
    final invoicesProvider = context.read<InvoicesProvider>();
    final boxProvider = context.read<BoxProvider>();

    if (selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب اختيار مورد'), backgroundColor: Colors.red),
      );
      return;
    }

    List<Map<String, dynamic>> validItems = [];
    for (var item in lineItems) {
      final product = item['selectedProduct'] as Product?;
      final qty = int.tryParse(item['qtyController'].text) ?? 0;
      final price = double.tryParse(item['priceController'].text) ?? 0;

      if (product != null && qty > 0 && price > 0) {
        validItems.add({
          'productId': product.id,
          'productName': product.name,
          'description': item['descController'].text,
          'quantity': qty,
          'price': price,
          'amount': qty * price,
          'costPrice': price,
        });
      }
    }

    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب إضافة منتج واحد على الأقل'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSaving = true);

    final supplier = suppliersProvider.getSupplierById(selectedSupplierId!);

    final result = await invoicesProvider.saveInvoice(
      customerId: selectedSupplierId!,
      customerName: supplier?.name ?? '',
      type: 'شراء-$invoiceType',
      items: validItems,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      paymentMethod: invoiceType == 'نقدي' ? 'cash' : 'credit',
      paidAmount: invoiceType == 'نقدي' ? total : 0,
    );

    if (result['success']) {
      // تحديث المخزون
      for (var item in validItems) {
        final product = productsProvider.getProductById(item['productId']);
        if (product != null) {
          final int qty = item['quantity'] as int;
          final newQty = invoiceType == 'مرتجع' ? product.quantity - qty : product.quantity + qty;
          await productsProvider.updateQuantity(product.id, newQty);
          // تحديث سعر الشراء إذا تغير
          if (product.purchasePrice != item['price']) {
             // يمكنك إضافة دالة لتحديث السعر في البروفايدر إذا أردت
             // await productsProvider.updatePrice(product.id, item['price']);
          }
        }
      }

      // تحديث رصيد المورد
      if (supplier != null) {
        if (invoiceType == 'آجل') {
          supplier.balance += total;
        } else if (invoiceType == 'مرتجع') {
          supplier.balance -= total;
        }
        await suppliersProvider.updateSupplier(supplier);
      }

      // حركة الصندوق للمرتجع (النقدي يتم عادة في saveInvoice أو هنا حسب إعداداتك)
      if (invoiceType == 'مرتجع') {
        await boxProvider.addTransaction(
          type: 'in',
          amount: total,
          source: 'purchase',
          referenceId: result['invoiceId'],
          note: 'مرتجع مشتريات - فاتورة #${result['invoiceNo']}',
          partyName: supplier?.name,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ فاتورة الشراء رقم ${result['invoiceNo']} بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']), backgroundColor: Colors.red),
        );
      }
    }

    setState(() => _isSaving = false);
  }

  // دالة لجلب العمليات (تاريخ المورد)
  List<Map<String, dynamic>> _getSupplierTransactions(
      String? supplierId, InvoicesProvider invProvider, PaymentsProvider payProvider) {
    if (supplierId == null) return [];

    final supplierInvoices = invProvider.invoices
        .where((inv) => inv.customerId == supplierId && inv.type.startsWith('شراء'))
        .map((inv) => {
              'type': 'invoice',
              'date': inv.date,
              'amount': inv.total,
              'invoiceNo': inv.invoiceNo,
              'invoiceType': inv.type 
            })
        .toList();

    final supplierPayments = payProvider.payments
        .where((pay) =>
            pay.partyId == supplierId &&
            pay.partyType == Payment.partySupplier &&
            (pay.type == Payment.typeReceipt || pay.type == Payment.typePayment))
        .map((pay) => {
              'type': pay.type,
              'date': pay.date,
              'amount': pay.amount,
            })
        .toList();

    final all = [...supplierInvoices, ...supplierPayments];
    all.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return all;
  }

  // ================= UI Build =================
  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final suppliersProvider = context.watch<SuppliersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();
    final paymentsProvider = context.watch<PaymentsProvider>();

    final selectedSupplier = selectedSupplierId != null
        ? suppliersProvider.getSupplierById(selectedSupplierId!)
        : null;

    final supplierTransactions = _getSupplierTransactions(
        selectedSupplierId, invoicesProvider, paymentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة شراء جديدة'),
        backgroundColor: Colors.blue[700], // لون أزرق للمشتريات
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'إضافة صف جديد',
            onPressed: () {
              setState(() {
                lineItems.add({
                  'productController': TextEditingController(),
                  'descController': TextEditingController(),
                  'qtyController': TextEditingController(text: '1'),
                  'priceController': TextEditingController(),
                  'selectedProduct': null,
                  'suggestions': <Product>[],
                });
              });
            },
          ),
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'حفظ الفاتورة',
              onPressed: _savePurchase,
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (ctx, constraints) {
          final isMobile = constraints.maxWidth < 900; 

          if (isMobile) {
            // ================== Mobile View ==================
            return SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildSupplierSection(suppliersProvider, selectedSupplier),
                  const SizedBox(height: 12),
                  if (selectedSupplier != null)
                    TextButton.icon(
                      onPressed: () => _showHistoryDialog(context, supplierTransactions),
                      icon: const Icon(Icons.history),
                      label: const Text('عرض سجل المورد'),
                      style: TextButton.styleFrom(foregroundColor: Colors.blue[700]),
                    ),
                  const SizedBox(height: 8),
                  _buildInvoiceSettings(),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: lineItems.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                    itemBuilder: (ctx, index) => _buildMobileLineItem(index, productsProvider),
                  ),
                  const SizedBox(height: 20),
                  _buildTotalAndActions(),
                ],
              ),
            );
          } else {
            // ================== Desktop View ==================
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 300, 
                  child: _buildSidePanel(supplierTransactions),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildSupplierSection(suppliersProvider, selectedSupplier),
                        const SizedBox(height: 16),
                        _buildInvoiceSettings(),
                        const SizedBox(height: 16),
                        Expanded(child: _buildDesktopTable(productsProvider)),
                        const SizedBox(height: 16),
                        _buildTotalAndActions(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  // 1. قسم المورد
  Widget _buildSupplierSection(SuppliersProvider provider, Supplier? selectedSupplier) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'المورد',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      isDense: true,
                    ),
                    value: selectedSupplierId,
                    items: provider.suppliers.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                    onChanged: (val) => setState(() => selectedSupplierId = val),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _openAddSupplierDialog,
                  icon: const Icon(Icons.person_add, color: Colors.blue),
                  tooltip: 'إضافة مورد',
                ),
              ],
            ),
            if (selectedSupplier != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selectedSupplier.balance > 0 ? Colors.red[50] : Colors.green[50], // المورد: لو رصيده موجب (له فلوس) = أحمر (دين عليك)
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الرصيد الحالي:'),
                    Text(
                      '${selectedSupplier.balance.abs().toStringAsFixed(2)} ${selectedSupplier.balance > 0 ? 'له' : 'عليه'}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: selectedSupplier.balance > 0 ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  // 2. إعدادات الفاتورة
  Widget _buildInvoiceSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('نوع الفاتورة: ', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: invoiceType,
              underline: Container(),
              items: invoiceTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => invoiceType = v!),
            ),
          ],
        ),
      ),
    );
  }

  // 3. كارت المنتج للموبايل (مع ميزة Enter)
  Widget _buildMobileLineItem(int index, ProductsProvider productsProvider) {
    final item = lineItems[index];
    final qtyController = item['qtyController'] as TextEditingController;
    final priceController = item['priceController'] as TextEditingController;
    
    // FocusNode للكمية
    final qtyFocus = FocusNode();

    double qty = double.tryParse(qtyController.text) ?? 0;
    double price = double.tryParse(priceController.text) ?? 0;
    double subtotal = qty * price;

    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                Text('${index + 1}. ', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                Expanded(
                  child: TypeAheadFormField<Product>(
                    textFieldConfiguration: TextFieldConfiguration(
                      controller: item['productController'],
                      decoration: const InputDecoration(
                        hintText: 'اسم المنتج...',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      // ميزة الـ Enter
                      onSubmitted: (value) {
                         final suggestions = productsProvider.products
                            .where((p) => p.name.toLowerCase().contains(value.toLowerCase()))
                            .take(5)
                            .toList();
                         if (suggestions.length == 1) {
                           _selectProduct(index, suggestions.first);
                           FocusScope.of(context).requestFocus(qtyFocus);
                         }
                      },
                    ),
                    suggestionsCallback: (pattern) => productsProvider.products
                        .where((p) => p.name.toLowerCase().contains(pattern.toLowerCase()))
                        .take(10)
                        .toList(),
                    itemBuilder: (context, suggestion) => ListTile(
                      title: Text(suggestion.name),
                      subtitle: Text('شراء: ${suggestion.purchasePrice} | بيع: ${suggestion.salePrice}'),
                      dense: true,
                    ),
                    onSuggestionSelected: (suggestion) {
                       _selectProduct(index, suggestion);
                       FocusScope.of(context).requestFocus(qtyFocus);
                    },
                    noItemsFoundBuilder: (ctx) => const Padding(padding: EdgeInsets.all(8), child: Text('غير موجود')),
                  ),
                ),
                InkWell(
                  onTap: () {
                    if (lineItems.length > 1) {
                      setState(() => lineItems.removeAt(index));
                    }
                  },
                  child: const Icon(Icons.close, color: Colors.red, size: 20),
                )
              ],
            ),
            const Divider(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    focusNode: qtyFocus,
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'الكمية', isDense: true, border: OutlineInputBorder()),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'سعر الشراء', isDense: true, border: OutlineInputBorder()),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    subtotal.toStringAsFixed(1),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 4. جدول اللابتوب (مع ميزة Enter)
  Widget _buildDesktopTable(ProductsProvider productsProvider) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          border: TableBorder.all(color: Colors.grey[300]!),
          columnSpacing: 16,
          headingRowColor: WidgetStateProperty.all(Colors.blue[50]),
          columns: const [
            DataColumn(label: Text('#')),
            DataColumn(label: Text('المنتج')),
            DataColumn(label: Text('الوصف')),
            DataColumn(label: Text('الكمية')),
            DataColumn(label: Text('سعر الشراء')),
            DataColumn(label: Text('الإجمالي')),
            DataColumn(label: Text('')),
          ],
          rows: List.generate(lineItems.length, (index) {
             final item = lineItems[index];
             final qty = double.tryParse(item['qtyController'].text) ?? 0;
             final price = double.tryParse(item['priceController'].text) ?? 0;
             final amount = qty * price;
             
             final qtyFocus = FocusNode();

             return DataRow(cells: [
                DataCell(Text('${index+1}')),
                DataCell(SizedBox(
                  width: 220,
                  child: TypeAheadFormField<Product>(
                    textFieldConfiguration: TextFieldConfiguration(
                      controller: item['productController'],
                      decoration: const InputDecoration(hintText: 'بحث...', border: InputBorder.none),
                      // ميزة الـ Enter
                      onSubmitted: (value) {
                         final suggestions = productsProvider.products
                            .where((p) => p.name.toLowerCase().contains(value.toLowerCase()))
                            .take(5)
                            .toList();
                         if (suggestions.length == 1) {
                           _selectProduct(index, suggestions.first);
                           FocusScope.of(context).requestFocus(qtyFocus);
                         }
                      },
                    ),
                    suggestionsCallback: (pattern) => productsProvider.products.where((p) => p.name.toLowerCase().contains(pattern.toLowerCase())).take(10).toList(),
                    itemBuilder: (ctx, p) => ListTile(title: Text(p.name), subtitle: Text('${p.purchasePrice}ج')),
                    onSuggestionSelected: (p) {
                       _selectProduct(index, p);
                       FocusScope.of(context).requestFocus(qtyFocus);
                    },
                    noItemsFoundBuilder: (_) => const SizedBox(),
                  ),
                )),
                DataCell(SizedBox(width: 120, child: TextField(controller: item['descController'], decoration: const InputDecoration(border: InputBorder.none)))),
                DataCell(SizedBox(width: 70, child: TextField(focusNode: qtyFocus, controller: item['qtyController'], textAlign: TextAlign.center, keyboardType: TextInputType.number, onChanged: (_)=>setState((){})))),
                DataCell(SizedBox(width: 80, child: TextField(controller: item['priceController'], textAlign: TextAlign.center, keyboardType: TextInputType.number, onChanged: (_)=>setState((){})))),
                DataCell(Text(amount.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold))),
                DataCell(IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => setState(() => lineItems.removeAt(index)))),
             ]);
          }),
        ),
      ),
    );
  }

  // 5. الإجمالي
  Widget _buildTotalAndActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: Border.all(color: Colors.blue[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الإجمالي النهائي:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${total.toStringAsFixed(2)} ج', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue[800])),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _savePurchase,
                  icon: const Icon(Icons.save),
                  label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ الفاتورة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _confirmCancel,
                icon: const Icon(Icons.cancel, color: Colors.red),
                label: const Text('إلغاء', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 6. اللوحة الجانبية
  Widget _buildSidePanel(List<Map<String, dynamic>> transactions) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(left: BorderSide(color: Colors.grey[300]!, width: 1)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[100],
            width: double.infinity,
            child: const Text(
              'سجل عمليات المورد',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
            ),
          ),
          Expanded(
            child: transactions.isEmpty
                ? const Center(child: Text('لا توجد عمليات سابقة', style: TextStyle(color: Colors.grey)))
                : ListView.separated(
                    itemCount: transactions.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final t = transactions[i];
                      final isInvoice = t['type'] == 'invoice';
                      final date = t['date'] as DateTime;
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isInvoice ? Colors.orange[50] : Colors.green[50],
                          radius: 16,
                          child: Icon(
                            isInvoice ? Icons.receipt : Icons.payment,
                            color: isInvoice ? Colors.orange : Colors.green,
                            size: 16,
                          ),
                        ),
                        title: Text(
                          isInvoice ? '#${t['invoiceNo']}' : '${t['type']}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${date.day}/${date.month} - ${t['invoiceType'] ?? ''}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                        trailing: Text(
                          t['amount'].toStringAsFixed(2),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isInvoice ? Colors.black : Colors.green,
                            fontSize: 13,
                          ),
                        ),
                        dense: true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // 7. Dialog الموبايل
  void _showHistoryDialog(BuildContext context, List<Map<String, dynamic>> transactions) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: SizedBox(
          height: 400,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16.0),
                color: Colors.blue[50],
                child: const Text('سجل المورد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: transactions.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (ctx, i) {
                     final t = transactions[i];
                     return ListTile(
                       title: Text(t['type'] == 'invoice' ? 'فاتورة #${t['invoiceNo']}' : t['type']),
                       subtitle: Text((t['date'] as DateTime).toString().split(' ')[0]),
                       trailing: Text(t['amount'].toStringAsFixed(2)),
                     );
                  }
                ),
              ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
            ],
          ),
        ),
      ),
    );
  }
}
