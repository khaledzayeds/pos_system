import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

class SupplierAccountStatementScreen extends StatefulWidget {
  const SupplierAccountStatementScreen({Key? key}) : super(key: key);

  @override
  State<SupplierAccountStatementScreen> createState() =>
      _SupplierAccountStatementScreenState();
}

class _SupplierAccountStatementScreenState
    extends State<SupplierAccountStatementScreen> {
  final TextEditingController _supplierController = TextEditingController();

  // قائمة الموردين
  final List<Map<String, dynamic>> suppliers = [
    {'name': 'مورد محمد', 'balance': -3200.0},
    {'name': 'شركة الاستيراد', 'balance': -5400.0},
    {'name': 'مورد كاش', 'balance': 0.0},
    {'name': 'مورد الجملة', 'balance': -7200.0},
  ];

  // حركات المورد (تجريبية)
  Map<String, List<Map<String, dynamic>>> supplierTransactions = {
    'مورد محمد': [
      {
        'date': '2025-10-23',
        'type': 'فاتورة شراء',
        'invoice': '8001',
        'debit': 0.0,
        'credit': 3200.0,
      },
      {
        'date': '2025-10-15',
        'type': 'فاتورة شراء',
        'invoice': '8005',
        'debit': 0.0,
        'credit': 2100.0,
      },
      {
        'date': '2025-10-18',
        'type': 'دفعة نقدية',
        'invoice': '-',
        'debit': 2100.0,
        'credit': 0.0,
      },
    ],
    'شركة الاستيراد': [
      {
        'date': '2025-10-22',
        'type': 'فاتورة شراء',
        'invoice': '8002',
        'debit': 0.0,
        'credit': 5400.0,
      },
    ],
    'مورد الجملة': [
      {
        'date': '2025-10-18',
        'type': 'فاتورة شراء',
        'invoice': '8004',
        'debit': 0.0,
        'credit': 7200.0,
      },
    ],
  };

  String? selectedSupplier;
  double supplierBalance = 0.0;
  List<Map<String, dynamic>> transactions = [];

  @override
  void dispose() {
    _supplierController.dispose();
    super.dispose();
  }

  void _loadSupplierData(String supplierName) {
    setState(() {
      selectedSupplier = supplierName;
      final supplier = suppliers.firstWhere((s) => s['name'] == supplierName,
          orElse: () => {'balance': 0.0});
      supplierBalance = supplier['balance'] ?? 0.0;
      transactions = supplierTransactions[supplierName] ?? [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalDebit =
        transactions.fold<double>(0.0, (a, b) => a + (b['debit'] ?? 0.0));
    final totalCredit =
        transactions.fold<double>(0.0, (a, b) => a + (b['credit'] ?? 0.0));

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف حساب مورد'),
        backgroundColor: Colors.deepPurple[700],
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: تصدير PDF'))),
            icon: const Icon(Icons.picture_as_pdf),
          ),
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: طباعة'))),
            icon: const Icon(Icons.print),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // بحث عن المورد
            Row(
              children: [
                SizedBox(
                  width: 280,
                  child: TypeAheadFormField<Map<String, dynamic>>(
                    textFieldConfiguration: TextFieldConfiguration(
                      controller: _supplierController,
                      decoration: const InputDecoration(
                        labelText: 'ابحث عن المورد',
                        prefixIcon: Icon(Icons.supervisor_account),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    suggestionsCallback: (pattern) => suppliers
                        .where((s) => s['name'].contains(pattern))
                        .toList(),
                    itemBuilder: (context, suggestion) => ListTile(
                      leading: const Icon(Icons.business),
                      title: Text(suggestion['name']),
                      subtitle: Text(
                          'الرصيد: ${suggestion['balance'].toStringAsFixed(2)} ج'),
                    ),
                    onSuggestionSelected: (suggestion) {
                      _supplierController.text = suggestion['name'];
                      _loadSupplierData(suggestion['name']);
                    },
                    noItemsFoundBuilder: (ctx) => const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text('لا يوجد موردين'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (selectedSupplier != null)
                  Expanded(
                    child: Card(
                      color: supplierBalance <= 0
                          ? Colors.red[50]
                          : Colors.green[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المورد: $selectedSupplier',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(
                              'الرصيد: ${supplierBalance.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: supplierBalance <= 0
                                      ? Colors.red[800]
                                      : Colors.green[800]),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              supplierBalance < 0 ? 'لنا عليه' : 'له علينا',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey[700]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // ملخص الحركات
            if (selectedSupplier != null && transactions.isNotEmpty) ...[
              Row(
                children: [
                  _summaryCard('إجمالي المشتريات',
                      totalCredit.toStringAsFixed(2), Colors.red),
                  _summaryCard('إجمالي المدفوعات',
                      totalDebit.toStringAsFixed(2), Colors.green),
                  _summaryCard('عدد الحركات', transactions.length.toString(),
                      Colors.blue),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // جدول الحركات
            if (selectedSupplier != null && transactions.isNotEmpty)
              Expanded(
                child: Card(
                  elevation: 2,
                  child: ListView(
                    padding: const EdgeInsets.all(10),
                    children: [
                      Container(
                        color: Colors.grey[200],
                        padding: const EdgeInsets.symmetric(
                            vertical: 9, horizontal: 6),
                        child: const Row(
                          children: [
                            Expanded(
                                flex: 2,
                                child: Text('التاريخ',
                                    textAlign: TextAlign.center)),
                            Expanded(
                                flex: 3,
                                child:
                                    Text('النوع', textAlign: TextAlign.center)),
                            Expanded(
                                flex: 2,
                                child: Text('رقم الفاتورة',
                                    textAlign: TextAlign.center)),
                            Expanded(
                                flex: 2,
                                child:
                                    Text('مدين', textAlign: TextAlign.center)),
                            Expanded(
                                flex: 2,
                                child:
                                    Text('دائن', textAlign: TextAlign.center)),
                          ],
                        ),
                      ),
                      ...transactions.map(
                        (row) => Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: 4),
                            child: Row(
                              children: [
                                Expanded(
                                    flex: 2,
                                    child: Text('${row['date']}',
                                        textAlign: TextAlign.center)),
                                Expanded(
                                    flex: 3,
                                    child: Text('${row['type']}',
                                        textAlign: TextAlign.center)),
                                Expanded(
                                    flex: 2,
                                    child: Text('${row['invoice']}',
                                        textAlign: TextAlign.center)),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    row['debit'] > 0 ? '${row['debit']}' : '-',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    row['credit'] > 0
                                        ? '${row['credit']}'
                                        : '-',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              )
            else if (selectedSupplier != null && transactions.isEmpty)
              const Expanded(
                child: Center(
                    child: Text('لا توجد حركات لهذا المورد',
                        style: TextStyle(fontSize: 16, color: Colors.grey))),
              )
            else
              const Expanded(
                child: Center(
                    child: Text('اختر مورداً لعرض كشف حسابه',
                        style: TextStyle(fontSize: 16, color: Colors.grey))),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        margin: const EdgeInsetsDirectional.only(end: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        elevation: 1.5,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold, color: color)),
              Text(title,
                  style: const TextStyle(fontSize: 11),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
