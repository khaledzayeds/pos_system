import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

class CustomerAccountStatementScreen extends StatefulWidget {
  const CustomerAccountStatementScreen({Key? key}) : super(key: key);

  @override
  State<CustomerAccountStatementScreen> createState() =>
      _CustomerAccountStatementScreenState();
}

class _CustomerAccountStatementScreenState
    extends State<CustomerAccountStatementScreen> {
  final TextEditingController _customerController = TextEditingController();

  // قائمة العملاء
  final List<Map<String, dynamic>> customers = [
    {'name': 'أحمد محمد', 'balance': 1200.0},
    {'name': 'صالح علي', 'balance': -500.0},
    {'name': 'محمد إبراهيم', 'balance': 0.0},
    {'name': 'نور الدين', 'balance': 3400.0},
  ];

  // حركات العميل (تجريبية)
  Map<String, List<Map<String, dynamic>>> customerTransactions = {
    'أحمد محمد': [
      {
        'date': '2025-10-24',
        'type': 'فاتورة بيع',
        'invoice': '10012',
        'debit': 1750.0,
        'credit': 0.0,
      },
      {
        'date': '2025-10-20',
        'type': 'دفعة نقدية',
        'invoice': '-',
        'debit': 0.0,
        'credit': 550.0,
      },
    ],
    'صالح علي': [
      {
        'date': '2025-10-23',
        'type': 'فاتورة بيع',
        'invoice': '10013',
        'debit': 2200.0,
        'credit': 0.0,
      },
      {
        'date': '2025-10-21',
        'type': 'دفعة نقدية',
        'invoice': '-',
        'debit': 0.0,
        'credit': 2700.0,
      },
    ],
    'نور الدين': [
      {
        'date': '2025-10-19',
        'type': 'فاتورة بيع',
        'invoice': '10016',
        'debit': 4900.0,
        'credit': 0.0,
      },
      {
        'date': '2025-10-18',
        'type': 'دفعة نقدية',
        'invoice': '-',
        'debit': 0.0,
        'credit': 1500.0,
      },
    ],
  };

  String? selectedCustomer;
  double customerBalance = 0.0;
  List<Map<String, dynamic>> transactions = [];

  @override
  void dispose() {
    _customerController.dispose();
    super.dispose();
  }

  void _loadCustomerData(String customerName) {
    setState(() {
      selectedCustomer = customerName;
      final customer = customers.firstWhere((c) => c['name'] == customerName,
          orElse: () => {'balance': 0.0});
      customerBalance = customer['balance'] ?? 0.0;
      transactions = customerTransactions[customerName] ?? [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalDebit = transactions.fold<double>(0.0, (a, b) => a + (b['debit'] ?? 0.0));
    final totalCredit = transactions.fold<double>(0.0, (a, b) => a + (b['credit'] ?? 0.0));

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف حساب عميل'),
        backgroundColor: Colors.teal[700],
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
            // بحث عن العميل
            Row(
              children: [
                SizedBox(
                  width: 280,
                  child: TypeAheadFormField<Map<String, dynamic>>(
                    textFieldConfiguration: TextFieldConfiguration(
                      controller: _customerController,
                      decoration: const InputDecoration(
                        labelText: 'ابحث عن العميل',
                        prefixIcon: Icon(Icons.person_search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    suggestionsCallback: (pattern) => customers
                        .where((c) => c['name'].contains(pattern))
                        .toList(),
                    itemBuilder: (context, suggestion) => ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(suggestion['name']),
                      subtitle: Text(
                          'الرصيد: ${suggestion['balance'].toStringAsFixed(2)} ج'),
                    ),
                    onSuggestionSelected: (suggestion) {
                      _customerController.text = suggestion['name'];
                      _loadCustomerData(suggestion['name']);
                    },
                    noItemsFoundBuilder: (ctx) => const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text('لا يوجد عملاء'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (selectedCustomer != null)
                  Expanded(
                    child: Card(
                      color: customerBalance >= 0
                          ? Colors.green[50]
                          : Colors.red[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('العميل: $selectedCustomer',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(
                              'الرصيد: ${customerBalance.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: customerBalance >= 0
                                      ? Colors.green[800]
                                      : Colors.red[800]),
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
            if (selectedCustomer != null && transactions.isNotEmpty) ...[
              Row(
                children: [
                  _summaryCard('إجمالي المبيعات', totalDebit.toStringAsFixed(2),
                      Colors.red),
                  _summaryCard('إجمالي المدفوعات',
                      totalCredit.toStringAsFixed(2), Colors.green),
                  _summaryCard(
                      'عدد الحركات', transactions.length.toString(), Colors.blue),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // جدول الحركات
            if (selectedCustomer != null && transactions.isNotEmpty)
              Expanded(
                child: Card(
                  elevation: 2,
                  child: ListView(
                    padding: const EdgeInsets.all(10),
                    children: [
                      Container(
                        color: Colors.grey[200],
                        padding:
                            const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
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
                                    row['debit'] > 0
                                        ? '${row['debit']}'
                                        : '-',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.red,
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
                                        color: Colors.green,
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
            else if (selectedCustomer != null && transactions.isEmpty)
              const Expanded(
                child: Center(
                    child: Text('لا توجد حركات لهذا العميل',
                        style: TextStyle(fontSize: 16, color: Colors.grey))),
              )
            else
              const Expanded(
                child: Center(
                    child: Text('اختر عميلاً لعرض كشف حسابه',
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
