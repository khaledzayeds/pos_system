import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import '../providers/products_provider.dart';
import '../providers/customers_provider.dart';
import '../models/product.dart';
import '../models/customer.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({Key? key}) : super(key: key);

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  String? selectedCustomerId;
  String invoiceType = 'نقدي';
  DateTime invoiceDate = DateTime.now();
  
  // 6 صفوف جاهزة في البداية
  List<Map<String, dynamic>> lineItems = List.generate(6, (index) => {
    'productController': TextEditingController(),
    'descController': TextEditingController(),
    'qtyController': TextEditingController(text: '1'),
    'priceController': TextEditingController(),
    'selectedProduct': null,
    'amount': 0.0,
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
      lineItems[index]['priceController'].text = product.salePrice.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final customersProvider = context.watch<CustomersProvider>();
    final selectedCustomer = selectedCustomerId != null
        ? customersProvider.getCustomerById(selectedCustomerId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة بيع جديدة'),
        backgroundColor: Colors.green[700],
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قيد التطوير: سيتم الحفظ')),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // معلومات الفاتورة والعميل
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
                              labelText: 'العميل',
                              border: OutlineInputBorder(),
                              isDense: true,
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
                          Text(
                            'الرصيد: ${selectedCustomer.balance.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selectedCustomer.balance >= 0
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                        const Spacer(),
                        const Text('نوع الفاتورة:'),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: invoiceType,
                          items: ['نقدي', 'آجل']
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
            
            // جدول المنتجات
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    border: TableBorder.all(color: Colors.grey[300]!),
                    columnSpacing: 12,
                    headingRowColor: MaterialStateProperty.all(Colors.grey[200]),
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
                                    subtitle: Text('${product.salePrice} ج'),
                                  );
                                },
                                onSuggestionSelected: (Product product) {
                                  _selectProduct(index, product);
                                },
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
            
            // الإجمالي والحفظ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الإجمالي: ${total.toStringAsFixed(2)} ج',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('قيد التطوير: سيتم الحفظ')),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green[700],
                        side: BorderSide(color: Colors.green[700]!),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                      ),
                      child: const Text('حفظ'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[600],
                        side: BorderSide(color: Colors.red[600]!),
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                      ),
                      child: const Text('إلغاء'),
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
