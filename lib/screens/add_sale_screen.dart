import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({Key? key}) : super(key: key);

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  final List<Map<String, dynamic>> products = [
    {'name': 'منتج 1', 'rate': 70.0, 'description': 'ممتاز A'},
    {'name': 'منتج 2', 'rate': 50.0, 'description': 'ثاني'},
    {'name': 'منتج 3', 'rate': 120.0, 'description': 'ثالث'},
    {'name': 'منتج 70', 'rate': 250.0, 'description': 'غالي'},
  ];

  final List<Map<String, dynamic>> customers = [
    {'name': 'أحمد', 'balance': 520.0},
    {'name': 'عبدالله', 'balance': -100.0},
    {'name': 'عميل كاش', 'balance': 0.0},
  ];

  final List<Map<String, dynamic>> lineItems = [
    {'controller': TextEditingController(), 'description': '', 'qty': 1, 'rate': 0.0, 'amount': 0.0},
  ];

  String? invoiceCustomer;
  double customerBalance = 0;
  String invoiceType = 'نقدي';

  double get total => lineItems.fold(0.0, (sum, item) => sum + (item['amount'] ?? 0.0));

  void _autoAddRow(int idx) {
    final c = lineItems[idx]['controller'] as TextEditingController;
    if (idx == lineItems.length - 1 && c.text.isNotEmpty) {
      setState(() {
        lineItems.add({'controller': TextEditingController(), 'description': '', 'qty': 1, 'rate': 0.0, 'amount': 0.0});
      });
    }
  }

  @override
  void dispose() {
    for (var l in lineItems) {
      (l['controller'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('إضافة فاتورة بيع (احترافية)'),
      backgroundColor: Colors.green[700],
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // اسم العميل/ الرصيد/ نوع الفاتورة
          Row(
            children: [
              SizedBox(
                width: 170,
                child: TypeAheadFormField<Map<String, dynamic>>(
                  textFieldConfiguration: TextFieldConfiguration(
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (val) {
                      setState(() {
                        invoiceCustomer = val;
                        customerBalance = 0;
                      });
                    },
                  ),
                  suggestionsCallback: (pattern) => customers
                    .where((c) => c['name'].contains(pattern))
                    .toList(),
                  itemBuilder: (context, suggestion) => ListTile(
                    title: Text(suggestion['name']),
                  ),
                  onSuggestionSelected: (suggestion) {
                    setState(() {
                      invoiceCustomer = suggestion['name'];
                      customerBalance = suggestion['balance'] ?? 0.0;
                    });
                  },
                  noItemsFoundBuilder: (ctx) => const SizedBox(),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'الرصيد: ${customerBalance.toStringAsFixed(2)} ج',
                style: TextStyle(fontWeight: FontWeight.bold, color: customerBalance >= 0 ? Colors.green : Colors.red),
              ),
              const Spacer(),
              const Text('نوع الفاتورة:'),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: invoiceType,
                items: ['نقدي', 'آجل'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => invoiceType = v!),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // الجدول
          Container(
            decoration: BoxDecoration(color: Colors.grey[50], border: Border.all(color: Colors.grey[300]!)),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('المنتج/الخدمة', textAlign: TextAlign.center)),
                Expanded(flex: 3, child: Text('الوصف', textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('الكمية', textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('السعر', textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('الإجمالي', textAlign: TextAlign.center)),
                Expanded(flex: 1, child: SizedBox.shrink()),
              ],
            ),
          ),
          const SizedBox(height: 4),
          
          // جدول Editable مع AutoComplete
          Expanded(
            child: ListView.builder(
              itemCount: lineItems.length,
              itemBuilder: (ctx, idx) {
                final item = lineItems[idx];
                return Row(
                  children: [
                    // AutoComplete اسم المنتج
                    Expanded(
                      flex: 3,
                      child: TypeAheadFormField<Map<String, dynamic>>(
                        textFieldConfiguration: TextFieldConfiguration(
                          controller: item['controller'],
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'منتج...',
                            isDense: true,
                          ),
                          onChanged: (val) {
                            item['name'] = val;
                            _autoAddRow(idx);
                          },
                        ),
                        suggestionsCallback: (pattern) =>
                          products.where((p) => p['name'].contains(pattern)).toList(),
                        itemBuilder: (context, suggestion) =>
                          ListTile(title: Text(suggestion['name'])),
                        onSuggestionSelected: (suggestion) {
                          setState(() {
                            item['controller'].text = suggestion['name'];
                            item['name'] = suggestion['name'];
                            item['rate'] = suggestion['rate'];
                            item['description'] = suggestion['description'];
                            item['amount'] = (item['qty'] ?? 1) * (item['rate'] ?? 0.0);
                          });
                        },
                        noItemsFoundBuilder: (ctx) => const SizedBox(),
                      ),
                    ),
                    // Description
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        initialValue: item['description'],
                        decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        onChanged: (val) => setState(() => item['description'] = val),
                      ),
                    ),
                    // الكمية
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: item['qty'].toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        textAlign: TextAlign.center,
                        onChanged: (val) {
                          setState(() {
                            item['qty'] = int.tryParse(val) ?? 1;
                            item['amount'] = (item['qty'] ?? 1) * (item['rate'] ?? 0.0);
                          });
                          _autoAddRow(idx);
                        },
                      ),
                    ),
                    // السعر
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: item['rate'].toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        textAlign: TextAlign.center,
                        onChanged: (val) {
                          setState(() {
                            item['rate'] = double.tryParse(val) ?? 0.0;
                            item['amount'] = (item['qty'] ?? 1) * (item['rate'] ?? 0.0);
                          });
                          _autoAddRow(idx);
                        },
                      ),
                    ),
                    // الإجمالي
                    Expanded(
                      flex: 2,
                      child: Text(
                        (item['amount'] ?? 0.0).toStringAsFixed(2),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    // حذف (عدا آخر سطر الفاضي)
                    Expanded(
                      flex: 1,
                      child: idx != lineItems.length - 1
                          ? IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => setState(() => lineItems.removeAt(idx)),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                );
              },
            ),
          ),
          // سطر النهائي
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('الإجمالي: ${total.toStringAsFixed(2)} ج',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
              OutlinedButton.icon(
                icon: const Icon(Icons.save_alt, color: Colors.green),
                label: const Text('حفظ الفاتورة', style: TextStyle(color: Colors.green)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سيتم الحفظ قريباً')));
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.green),
                  backgroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
