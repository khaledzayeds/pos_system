import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import '../providers/products_provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';
import '../models/product.dart';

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
      lineItems[index]['priceController'].text = product.purchasePrice.toString();
    });
  }

  Future<void> _savePurchase() async {
    if (_isSaving) return;

    final suppliersProvider = context.read<SuppliersProvider>();
    final productsProvider = context.read<ProductsProvider>();
    final invoicesProvider = context.read<InvoicesProvider>();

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
          'costPrice': price, // في الشراء، السعر هو التكلفة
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
    );

    if (result['success']) {
      for (var item in validItems) {
        final product = productsProvider.getProductById(item['productId']);
        if (product != null) {
          int newQty = invoiceType == 'مرتجع' 
              ? product.quantity - (item['quantity'] as int)
              : product.quantity + (item['quantity'] as int);
          
          await productsProvider.updateQuantity(product.id, newQty);
        }
      }

      if (supplier != null) {
        if (invoiceType == 'آجل') {
          supplier.balance += total;
        } else if (invoiceType == 'مرتجع') {
          supplier.balance -= total;
        }
        await suppliersProvider.updateSupplier(supplier);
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
    final suppliersProvider = context.watch<SuppliersProvider>();
    final selectedSupplier = selectedSupplierId != null
        ? suppliersProvider.getSupplierById(selectedSupplierId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة شراء جديدة'),
        backgroundColor: Colors.blue[700],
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
              onPressed: _savePurchase,
              tooltip: 'حفظ الفاتورة',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'المورد',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            initialValue: selectedSupplierId,
                            items: suppliersProvider.suppliers.map((s) {
                              return DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() => selectedSupplierId = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (selectedSupplier != null)
                          Text(
                            'الرصيد: ${selectedSupplier.balance.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selectedSupplier.balance >= 0
                                  ? Colors.blue
                                  : Colors.red,
                            ),
                          ),
                        const Spacer(),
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
            
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    border: TableBorder.all(color: Colors.grey[300]!),
                    columnSpacing: 12,
                    headingRowColor: WidgetStateProperty.all(Colors.grey[200]),
                    columns: const [
                      DataColumn(label: Text('#')),
                      DataColumn(label: Text('المنتج')),
                      DataColumn(label: Text('الوصف')),
                      DataColumn(label: Text('الكمية')),
                      DataColumn(label: Text('السعر')),
                      DataColumn(label: Text('الإجمالي')),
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
                                    subtitle: Text('${product.purchasePrice} ج'),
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
            
            const SizedBox(height: 16),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الإجمالي: ${total.toStringAsFixed(2)} ج',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : _savePurchase,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.save, color: Colors.blue[700]),
                      label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue[700],
                        side: BorderSide(color: Colors.blue[700]!),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : _confirmCancel,
                      icon: Icon(Icons.cancel, color: Colors.red[600]),
                      label: const Text('إلغاء'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[600],
                        side: BorderSide(color: Colors.red[600]!),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
