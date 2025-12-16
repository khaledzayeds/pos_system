import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

import '../../providers/products_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/box_provider.dart';

import '../../models/product.dart';
import '../../models/customer.dart';
import '../../models/payment.dart';

import 'add_customer_screen.dart'; // تأكد من المسار

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({Key? key}) : super(key: key);

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  String? selectedCustomerId;
  String invoiceType = 'نقدي';
  String customerType = 'قطاعي';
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
      });

  // حساب الإجمالي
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

      final price = customerType == 'تجاري' ? product.wholesalePrice : product.salePrice;
      lineItems[index]['priceController'].text = price.toString();
    });
  }

  Future<void> _openAddCustomerDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 520,
          child: const AddCustomerScreen(),
        ),
      ),
    );

    if (!mounted) return;
    final customersProvider = context.read<CustomersProvider>();
    
    if (customersProvider.customers.isNotEmpty) {
      final last = customersProvider.customers.last;
      setState(() {
        selectedCustomerId = last.id;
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

  Future<void> _saveInvoice() async {
    if (_isSaving) return;

    final customersProvider = context.read<CustomersProvider>();
    final productsProvider = context.read<ProductsProvider>();
    final invoicesProvider = context.read<InvoicesProvider>();
    final boxProvider = context.read<BoxProvider>();

    if (selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب اختيار عميل'), backgroundColor: Colors.red),
      );
      return;
    }

    List<Map<String, dynamic>> validItems = [];
    for (var item in lineItems) {
      final product = item['selectedProduct'] as Product?;
      final qty = int.tryParse(item['qtyController'].text) ?? 0;
      final price = double.tryParse(item['priceController'].text) ?? 0;

      if (product != null && qty > 0 && price > 0) {
        if (invoiceType != 'مرتجع' && product.quantity < qty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('المنتج "${product.name}" غير متوفر بالكمية المطلوبة. المتاح: ${product.quantity}'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        validItems.add({
          'productId': product.id,
          'productName': product.name,
          'description': item['descController'].text,
          'quantity': qty,
          'price': price,
          'amount': qty * price,
          'costPrice': product.purchasePrice,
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

    final customer = customersProvider.getCustomerById(selectedCustomerId!);

    final result = await invoicesProvider.saveInvoice(
      customerId: selectedCustomerId!,
      customerName: customer?.name ?? '',
      type: invoiceType,
      items: validItems,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      paymentMethod: invoiceType == 'نقدي' ? 'cash' : 'credit',
      paidAmount: invoiceType == 'نقدي' ? total : 0,
    );

    if (result['success']) {
      for (var item in validItems) {
        final product = productsProvider.getProductById(item['productId']);
        if (product != null) {
          final int qty = item['quantity'] as int;
          final newQty = invoiceType == 'مرتجع' ? product.quantity + qty : product.quantity - qty;
          await productsProvider.updateQuantity(product.id, newQty);
        }
      }

      if (customer != null) {
        if (invoiceType == 'آجل') {
          customer.balance -= total;
        } else if (invoiceType == 'مرتجع') {
          customer.balance += total;
        }
        await customersProvider.updateCustomer(customer);
      }

      if (invoiceType == 'مرتجع') {
        await boxProvider.addTransaction(
          type: 'out',
          amount: total,
          source: 'sale',
          referenceId: result['invoiceId'],
          note: 'مرتجع مبيعات - فاتورة #${result['invoiceNo']}',
          partyName: customer?.name,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ الفاتورة رقم ${result['invoiceNo']} بنجاح'),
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

  List<Map<String, dynamic>> _getCustomerTransactions(
      String? customerId, InvoicesProvider invProvider, PaymentsProvider payProvider) {
    if (customerId == null) return [];

    final customerInvoices = invProvider.invoices
        .where((inv) => inv.customerId == customerId)
        .map((inv) => {
              'type': 'invoice',
              'date': inv.date,
              'amount': inv.total,
              'invoiceNo': inv.invoiceNo,
              'invoiceType': inv.type 
            })
        .toList();

    final customerPayments = payProvider.payments
        .where((pay) =>
            pay.partyId == customerId &&
            pay.partyType == Payment.partyCustomer &&
            (pay.type == Payment.typeReceipt || pay.type == Payment.typePayment))
        .map((pay) => {
              'type': pay.type,
              'date': pay.date,
              'amount': pay.amount,
            })
        .toList();

    final all = [...customerInvoices, ...customerPayments];
    all.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return all;
  }
// ... تابع الجزء الثاني بالأسفل
  // ... تابع من الجزء الأول

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final customersProvider = context.watch<CustomersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();
    final paymentsProvider = context.watch<PaymentsProvider>();

    final selectedCustomer = selectedCustomerId != null
        ? customersProvider.getCustomerById(selectedCustomerId!)
        : null;

    final customerTransactions = _getCustomerTransactions(
        selectedCustomerId, invoicesProvider, paymentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة بيع جديدة'),
        backgroundColor: Colors.green[700],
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
                });
              });
            },
          ),
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'حفظ الفاتورة',
              onPressed: _saveInvoice,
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
                  _buildCustomerSection(customersProvider, selectedCustomer),
                  const SizedBox(height: 12),
                  if (selectedCustomer != null)
                    TextButton.icon(
                      onPressed: () => _showHistoryDialog(context, customerTransactions),
                      icon: const Icon(Icons.history),
                      label: const Text('عرض سجل العميل'),
                      style: TextButton.styleFrom(foregroundColor: Colors.green[700]),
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
                  child: _buildSidePanel(customerTransactions),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildCustomerSection(customersProvider, selectedCustomer),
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

  Widget _buildCustomerSection(CustomersProvider provider, Customer? selectedCustomer) {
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
                      labelText: 'العميل',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      isDense: true,
                    ),
                    value: selectedCustomerId,
                    items: provider.customers.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                    onChanged: (val) => setState(() => selectedCustomerId = val),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _openAddCustomerDialog,
                  icon: const Icon(Icons.person_add, color: Colors.green),
                ),
              ],
            ),
            if (selectedCustomer != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selectedCustomer.balance < 0 ? Colors.red[50] : Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الرصيد الحالي:'),
                    Text(
                      '${selectedCustomer.balance.abs().toStringAsFixed(2)} ${selectedCustomer.balance < 0 ? 'عليه' : 'له'}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: selectedCustomer.balance < 0 ? Colors.red : Colors.green,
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

  Widget _buildInvoiceSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Wrap(
          spacing: 20,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('السعر: ', style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: customerType,
                  underline: Container(),
                  items: ['قطاعي', 'تجاري'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) {
                    setState(() {
                      customerType = v!;
                      for (var item in lineItems) {
                         final product = item['selectedProduct'] as Product?;
                         if (product != null) {
                           final price = customerType == 'تجاري' ? product.wholesalePrice : product.salePrice;
                           item['priceController'].text = price.toString();
                         }
                      }
                    });
                  },
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('نوع الدفع: ', style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: invoiceType,
                  underline: Container(),
                  items: invoiceTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => invoiceType = v!),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLineItem(int index, ProductsProvider productsProvider) {
    final item = lineItems[index];
    final qtyController = item['qtyController'] as TextEditingController;
    final priceController = item['priceController'] as TextEditingController;
    
    // FocusNodes للتحكم في التنقل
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
                      // ============================================
                      // هنا كود الـ Enter اللي كان ناقص
                      // ============================================
                      onSubmitted: (value) {
                         // نجيب الاقتراحات الحالية بناءً على النص
                         final suggestions = productsProvider.products
                            .where((p) => p.name.toLowerCase().contains(value.toLowerCase()))
                            .take(5)
                            .toList();
                         
                         // لو مفيش غير منتج واحد، اختاره فوراً
                         if (suggestions.length == 1) {
                           _selectProduct(index, suggestions.first);
                           // انقل التركيز للكمية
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
                      subtitle: Text('${suggestion.salePrice} ج | متاح: ${suggestion.quantity}'),
                      dense: true,
                    ),
                    onSuggestionSelected: (suggestion) {
                      _selectProduct(index, suggestion);
                      // انقل التركيز للكمية بعد الاختيار بالماوس/اللمس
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
                    focusNode: qtyFocus, // ربطنا التركيز هنا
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
                    decoration: const InputDecoration(labelText: 'السعر', isDense: true, border: OutlineInputBorder()),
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


   Widget _buildDesktopTable(ProductsProvider productsProvider) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          border: TableBorder.all(color: Colors.grey[300]!),
          columnSpacing: 16,
          headingRowColor: WidgetStateProperty.all(Colors.green[50]),
          columns: const [
            DataColumn(label: Text('#')),
            DataColumn(label: Text('المنتج')),
            DataColumn(label: Text('الوصف')),
            DataColumn(label: Text('الكمية')),
            DataColumn(label: Text('السعر')),
            DataColumn(label: Text('الإجمالي')),
            DataColumn(label: Text('')),
          ],
          rows: List.generate(lineItems.length, (index) {
             final item = lineItems[index];
             final qty = double.tryParse(item['qtyController'].text) ?? 0;
             final price = double.tryParse(item['priceController'].text) ?? 0;
             final amount = qty * price;
             
             // FocusNode لكل صف عشان التنقل
             final qtyFocus = FocusNode();

             return DataRow(cells: [
                DataCell(Text('${index+1}')),
                DataCell(SizedBox(
                  width: 220,
                  child: TypeAheadFormField<Product>(
                    textFieldConfiguration: TextFieldConfiguration(
                      controller: item['productController'],
                      decoration: const InputDecoration(hintText: 'بحث...', border: InputBorder.none),
                      // ============================================
                      // كود الـ Enter (نفس اللوجيك)
                      // ============================================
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
                    itemBuilder: (ctx, p) => ListTile(title: Text(p.name), subtitle: Text('${p.salePrice}ج')),
                    onSuggestionSelected: (p) {
                       _selectProduct(index, p);
                       FocusScope.of(context).requestFocus(qtyFocus);
                    },
                    noItemsFoundBuilder: (_) => const SizedBox(),
                  ),
                )),
                DataCell(SizedBox(width: 120, child: TextField(controller: item['descController'], decoration: const InputDecoration(border: InputBorder.none)))),
                DataCell(SizedBox(
                  width: 70, 
                  child: TextField(
                    focusNode: qtyFocus, // ربط التركيز
                    controller: item['qtyController'], 
                    textAlign: TextAlign.center, 
                    keyboardType: TextInputType.number, 
                    onChanged: (_)=>setState((){})
                  )
                )),
                DataCell(SizedBox(width: 80, child: TextField(controller: item['priceController'], textAlign: TextAlign.center, keyboardType: TextInputType.number, onChanged: (_)=>setState((){})))),
                DataCell(Text(amount.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold))),
                DataCell(IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => setState(() => lineItems.removeAt(index)))),
             ]);
          }),
        ),
      ),
    );
  }

  Widget _buildTotalAndActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        border: Border.all(color: Colors.green[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الإجمالي النهائي:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${total.toStringAsFixed(2)} ج', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green[800])),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveInvoice,
                  icon: const Icon(Icons.save),
                  label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ الفاتورة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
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
            color: Colors.green[100],
            width: double.infinity,
            child: const Text(
              'سجل عمليات العميل',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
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
                          backgroundColor: isInvoice ? Colors.blue[50] : Colors.orange[50],
                          radius: 16,
                          child: Icon(
                            isInvoice ? Icons.receipt : Icons.payment,
                            color: isInvoice ? Colors.blue : Colors.orange,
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
                color: Colors.green[50],
                child: const Text('سجل العمليات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
              ),
              Expanded(
                child: transactions.isEmpty
                    ? const Center(child: Text('لا توجد عمليات'))
                    : ListView.separated(
                        itemCount: transactions.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (ctx, i) {
                           final t = transactions[i];
                           return ListTile(
                             leading: Icon(t['type'] == 'invoice' ? Icons.receipt : Icons.payment, size: 20),
                             title: Text(t['type'] == 'invoice' ? 'فاتورة #${t['invoiceNo']}' : t['type']),
                             subtitle: Text((t['date'] as DateTime).toString().split(' ')[0]),
                             trailing: Text(t['amount'].toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold)),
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
