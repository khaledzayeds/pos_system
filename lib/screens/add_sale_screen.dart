import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import '../../providers/products_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/payments_provider.dart';
import '../../models/product.dart';
import '../../models/customer.dart';
import '../../models/payment.dart';
import '../providers/box_provider.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({Key? key}) : super(key: key);

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  String? selectedCustomerId;
  String invoiceType = 'نقدي';
  String customerType = 'قطاعي';
  DateTime invoiceDate = DateTime.now();
  final _notesController = TextEditingController();
  bool _isSaving = false;
  
  final List<String> invoiceTypes = ['نقدي', 'آجل', 'مرتجع'];
  
  List<Map<String, dynamic>> lineItems = List.generate(6, (index) => {
    'productController': TextEditingController(),
    'descController': TextEditingController(),
    'qtyController': TextEditingController(text: '1'),
    'priceController': TextEditingController(),
    'selectedProduct': null,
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
      
      double price = customerType == 'تجاري' 
          ? product.wholesalePrice 
          : product.salePrice;
      
      lineItems[index]['priceController'].text = price.toString();
    });
  }

Future<void> _saveInvoice() async {
    if (_isSaving) return;

    final customersProvider = context.read<CustomersProvider>();
    final productsProvider = context.read<ProductsProvider>();
    final invoicesProvider = context.read<InvoicesProvider>();
    // ✅ إضافة BoxProvider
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

    // ✅ تمرير معلومات الدفع
    final result = await invoicesProvider.saveInvoice(
      customerId: selectedCustomerId!,
      customerName: customer?.name ?? '',
      type: invoiceType,
      items: validItems,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      paymentMethod: invoiceType == 'نقدي' ? 'cash' : 'credit', // ✅ إضافة
      paidAmount: invoiceType == 'نقدي' ? total : 0, // ✅ إضافة
    );

    if (result['success']) {
      // تحديث المخزون
      for (var item in validItems) {
        final product = productsProvider.getProductById(item['productId']);
        if (product != null) {
          int newQty = invoiceType == 'مرتجع' 
              ? product.quantity + (item['quantity'] as int)
              : product.quantity - (item['quantity'] as int);
          
          await productsProvider.updateQuantity(product.id, newQty);
        }
      }

      // تحديث رصيد العميل
      if (customer != null) {
        if (invoiceType == 'آجل') {
          customer.balance -= total;
        } else if (invoiceType == 'مرتجع') {
          customer.balance += total;
        }
        await customersProvider.updateCustomer(customer);
      }

      // ✅ تحديث الصندوق للمرتجع (لأن النقدي هيتعمل تلقائي في InvoicesProvider)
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

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final customersProvider = context.watch<CustomersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();
    final paymentsProvider = context.watch<PaymentsProvider>();
    
    final selectedCustomer = selectedCustomerId != null
        ? customersProvider.getCustomerById(selectedCustomerId!)
        : null;

    // ✅ جلب حركات العميل (فواتير + مدفوعات)
    List<Map<String, dynamic>> customerTransactions = [];
    if (selectedCustomerId != null) {
      final customerInvoices = invoicesProvider.invoices
          .where((inv) => inv.customerId == selectedCustomerId)
          .map((inv) => {
                'type': 'invoice',
                'date': inv.date,
                'amount': inv.total,
                'invoiceType': inv.type,
                'invoiceNo': inv.invoiceNo,
              })
          .toList();

      // ✅ المدفوعات (القبض والصرف)
      final customerPayments = paymentsProvider.payments
          .where((pay) =>
              pay.partyId == selectedCustomerId && 
              pay.partyType == Payment.partyCustomer &&
              (pay.type == Payment.typeReceipt || pay.type == Payment.typePayment))
          .map((pay) => {
                'type': pay.type, // 'receipt' أو 'payment'
                'date': pay.date,
                'amount': pay.amount,
              })
          .toList();

      customerTransactions = [...customerInvoices, ...customerPayments]
        ..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    }
        return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة بيع جديدة'),
        backgroundColor: Colors.green[700],
        actions: [
          if (_isSaving)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveInvoice,
              tooltip: 'حفظ الفاتورة',
            ),
        ],
      ),
      body: Row(
        children: [
          // ✅ Panel الشمال: سجل العمليات
          Container(
            width: 280,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.green[50]!, Colors.green[100]!],
              ),
              border: Border(right: BorderSide(color: Colors.green[200]!, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green[700],
                    borderRadius: const BorderRadius.only(
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'سجل العمليات',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (selectedCustomerId == null)
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_outline, size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'اختر عميل أولاً',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (customerTransactions.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'لا توجد عمليات سابقة',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: customerTransactions.length,
                      itemBuilder: (context, index) {
                        final transaction = customerTransactions[index];
                        final isInvoice = transaction['type'] == 'invoice';
                        final isReceipt = transaction['type'] == 'receipt';
                        final isPayment = transaction['type'] == 'payment';
                        final date = transaction['date'] as DateTime;
                        final amount = transaction['amount'] as double;

                        IconData icon;
                        Color bgColor;
                        Color iconColor;
                        String label;
                        Color amountColor;
                        String prefix;

                        if (isInvoice) {
                          icon = Icons.receipt;
                          bgColor = Colors.blue[100]!;
                          iconColor = Colors.blue;
                          label = 'فاتورة #${transaction['invoiceNo']}';
                          amountColor = Colors.red;
                          prefix = '+';
                        } else if (isReceipt) {
                          icon = Icons.arrow_downward;
                          bgColor = Colors.green[100]!;
                          iconColor = Colors.green;
                          label = 'سند قبض';
                          amountColor = Colors.green;
                          prefix = '-';
                        } else { // isPayment
                          icon = Icons.arrow_upward;
                          bgColor = Colors.orange[100]!;
                          iconColor = Colors.orange;
                          label = 'سند صرف';
                          amountColor = Colors.orange;
                          prefix = '+';
                        }

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: bgColor,
                                  child: Icon(icon, color: iconColor, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${date.day}/${date.month}/${date.year}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '$prefix${amount.toStringAsFixed(2)} ج',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: amountColor,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // ✅ الجانب الأيمن: الفاتورة
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // === معلومات العميل والفاتورة ===
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  decoration: InputDecoration(
                                    labelText: 'العميل',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    isDense: true,
                                    prefixIcon: const Icon(Icons.person),
                                  ),
                                  value: selectedCustomerId,
                                  items: customersProvider.customers.map((c) {
                                    return DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    setState(() => selectedCustomerId = val);
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (selectedCustomer != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selectedCustomer.balance.abs() > 0.01
                                        ? ((-selectedCustomer.balance) > 0
                                            ? Colors.red[50]
                                            : Colors.green[50])
                                        : Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: selectedCustomer.balance.abs() > 0.01
                                          ? ((-selectedCustomer.balance) > 0
                                              ? Colors.red
                                              : Colors.green)
                                          : Colors.grey,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'الرصيد',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        selectedCustomer.balance.abs() < 0.01
                                            ? '0.00 ج'
                                            : '${(-selectedCustomer.balance).toStringAsFixed(2)} ج',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: selectedCustomer.balance.abs() < 0.01
                                              ? Colors.grey
                                              : ((-selectedCustomer.balance) > 0
                                                  ? Colors.red
                                                  : Colors.green),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          Row(
                            children: [
                              const Text(
                                'نوع العميل:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Row(
                                  children: [
                                    Radio<String>(
                                      value: 'قطاعي',
                                      groupValue: customerType,
                                      onChanged: (val) {
                                        setState(() {
                                          customerType = val!;
                                          for (var item in lineItems) {
                                            final product = item['selectedProduct'] as Product?;
                                            if (product != null) {
                                              item['priceController'].text = 
                                                  product.salePrice.toString();
                                            }
                                          }
                                        });
                                      },
                                    ),
                                    const Text('قطاعي'),
                                    const SizedBox(width: 24),
                                    Radio<String>(
                                      value: 'تجاري',
                                      groupValue: customerType,
                                      onChanged: (val) {
                                        setState(() {
                                          customerType = val!;
                                          for (var item in lineItems) {
                                            final product = item['selectedProduct'] as Product?;
                                            if (product != null) {
                                              item['priceController'].text = 
                                                  product.wholesalePrice.toString();
                                            }
                                          }
                                        });
                                      },
                                    ),
                                    const Text('تجاري (جملة)'),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Text('نوع الفاتورة:'),
                              const SizedBox(width: 8),
                              DropdownButton<String>(
                                value: invoiceType,
                                items: invoiceTypes
                                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                    .toList(),
                                onChanged: (v) => setState(() => invoiceType = v!),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // === جدول المنتجات ===
                  Expanded(
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SingleChildScrollView(
                            child: DataTable(
                              border: TableBorder.all(color: Colors.grey[300]!),
                              columnSpacing: 12,
                              headingRowColor: WidgetStateProperty.all(Colors.green[50]),
                              columns: const [
                                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('المنتج', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('الوصف', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('السعر', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold))),
                              ],
                              rows: List.generate(lineItems.length, (index) {
                                final item = lineItems[index];
                                double qty = double.tryParse(item['qtyController'].text) ?? 0;
                                double price = double.tryParse(item['priceController'].text) ?? 0;
                                double amount = qty * price;
                                
                                return DataRow(
                                  cells: [
                                    DataCell(Text('${index + 1}')),
                                    DataCell(
                                      SizedBox(
                                        width: 200,
                                        child: TypeAheadFormField<Product>(
                                          textFieldConfiguration: TextFieldConfiguration(
                                            controller: item['productController'],
                                            decoration: const InputDecoration(
                                              hintText: 'اكتب اسم المنتج...',
                                              border: InputBorder.none,
                                            ),
                                          ),
                                          suggestionsCallback: (pattern) {
                                            if (pattern.isEmpty) return [];
                                            return productsProvider.products
                                                .where((p) => p.name.toLowerCase().contains(pattern.toLowerCase()))
                                                .take(5)
                                                .toList();
                                          },
                                          itemBuilder: (context, Product product) {
                                            return ListTile(
                                              title: Text(product.name),
                                              subtitle: Text(
                                                customerType == 'تجاري'
                                                    ? '${product.wholesalePrice} ج (جملة) - متاح: ${product.quantity}'
                                                    : '${product.salePrice} ج - متاح: ${product.quantity}',
                                              ),
                                            );
                                          },
                                          onSuggestionSelected: (Product product) {
                                            _selectProduct(index, product);
                                          },
                                          noItemsFoundBuilder: (context) {
                                            return const Padding(
                                              padding: EdgeInsets.all(8.0),
                                              child: Text('لا توجد نتائج'),
                                            );
                                          },
                                          autoFlipDirection: true,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 150,
                                        child: TextField(
                                          controller: item['descController'],
                                          decoration: const InputDecoration(border: InputBorder.none),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 60,
                                        child: TextField(
                                          controller: item['qtyController'],
                                          keyboardType: TextInputType.number,
                                          textAlign: TextAlign.center,
                                          decoration: const InputDecoration(border: InputBorder.none),
                                          onChanged: (_) => setState(() {}),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 80,
                                        child: TextField(
                                          controller: item['priceController'],
                                          keyboardType: TextInputType.number,
                                          textAlign: TextAlign.center,
                                          decoration: const InputDecoration(border: InputBorder.none),
                                          onChanged: (_) => setState(() {}),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        amount.toStringAsFixed(2),
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // === الإجمالي والأزرار ===
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green[700]!, width: 2),
                        ),
                        child: Text(
                          'الإجمالي: ${total.toStringAsFixed(2)} ج',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveInvoice,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _confirmCancel,
                            icon: const Icon(Icons.cancel),
                            label: const Text('إلغاء'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red[600],
                              side: BorderSide(color: Colors.red[600]!),
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
