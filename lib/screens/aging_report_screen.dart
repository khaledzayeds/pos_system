import 'package:flutter/material.dart';

class AgingReportScreen extends StatefulWidget {
  const AgingReportScreen({Key? key}) : super(key: key);

  @override
  State<AgingReportScreen> createState() => _AgingReportScreenState();
}

class _AgingReportScreenState extends State<AgingReportScreen> {
  // بيانات تجريبية لأعمار الديون
  final List<Map<String, dynamic>> agingData = [
    {
      'customer': 'عميل أحمد علي',
      'current': 1500.0,
      'days30': 800.0,
      'days60': 0.0,
      'days90': 500.0,
      'over90': 200.0,
    },
    {
      'customer': 'عميل محمد صالح',
      'current': 2200.0,
      'days30': 0.0,
      'days60': 1200.0,
      'days90': 0.0,
      'over90': 0.0,
    },
    {
      'customer': 'عميل إبراهيم حسن',
      'current': 0.0,
      'days30': 950.0,
      'days60': 400.0,
      'days90': 300.0,
      'over90': 1500.0,
    },
    {
      'customer': 'عميل نور الدين',
      'current': 4900.0,
      'days30': 0.0,
      'days60': 0.0,
      'days90': 0.0,
      'over90': 0.0,
    },
    {
      'customer': 'عميل خالد عمر',
      'current': 0.0,
      'days30': 1100.0,
      'days60': 700.0,
      'days90': 900.0,
      'over90': 2200.0,
    },
  ];

  @override
  Widget build(BuildContext context) {
    // حساب الإجماليات
    double totalCurrent = agingData.fold(0.0, (s, e) => s + e['current']);
    double total30 = agingData.fold(0.0, (s, e) => s + e['days30']);
    double total60 = agingData.fold(0.0, (s, e) => s + e['days60']);
    double total90 = agingData.fold(0.0, (s, e) => s + e['days90']);
    double totalOver90 = agingData.fold(0.0, (s, e) => s + e['over90']);
    double grandTotal = totalCurrent + total30 + total60 + total90 + totalOver90;

    return Scaffold(
      appBar: AppBar(
        title: const Text('أعمار الديون'),
        backgroundColor: Colors.deepOrange[700],
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: تصدير Excel...'))),
            icon: const Icon(Icons.file_download),
          ),
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: طباعة...'))),
            icon: const Icon(Icons.print),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // فلاتر
            Wrap(
              spacing: 9,
              runSpacing: 4,
              children: [
                SizedBox(
                  width: 200,
                  child: TextFormField(
                    decoration: const InputDecoration(
                      labelText: "بحث عن عميل...",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.tune, size: 17),
                  label: const Text('تصفية'),
                ),
              ],
            ),
            const Divider(height: 30),

            // ملخص الإجماليات
            const Text('ملخص أعمار الديون',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _summaryCard('حالي', totalCurrent, Colors.green),
                  _summaryCard('30 يوم', total30, Colors.blue),
                  _summaryCard('60 يوم', total60, Colors.orange),
                  _summaryCard('90 يوم', total90, Colors.deepOrange),
                  _summaryCard('+90 يوم', totalOver90, Colors.red),
                  _summaryCard('الإجمالي', grandTotal, Colors.purple),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // جدول التفاصيل
            Expanded(
              child: Card(
                elevation: 2,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowColor: MaterialStateProperty.all(Colors.grey[200]),
                      columns: const [
                        DataColumn(label: Text('اسم العميل')),
                        DataColumn(label: Text('حالي')),
                        DataColumn(label: Text('30 يوم')),
                        DataColumn(label: Text('60 يوم')),
                        DataColumn(label: Text('90 يوم')),
                        DataColumn(label: Text('+90 يوم')),
                        DataColumn(label: Text('الإجمالي')),
                      ],
                      rows: agingData.map((row) {
                        double rowTotal = (row['current'] ?? 0.0) +
                            (row['days30'] ?? 0.0) +
                            (row['days60'] ?? 0.0) +
                            (row['days90'] ?? 0.0) +
                            (row['over90'] ?? 0.0);
                        return DataRow(cells: [
                          DataCell(Text('${row['customer']}')),
                          DataCell(Text('${row['current']}')),
                          DataCell(Text('${row['days30']}')),
                          DataCell(Text('${row['days60']}')),
                          DataCell(Text('${row['days90']}')),
                          DataCell(Text('${row['over90']}',
                              style: TextStyle(
                                  color: row['over90'] > 0
                                      ? Colors.red
                                      : Colors.black))),
                          DataCell(Text('$rowTotal',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold))),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String title, double value, Color color) {
    return Card(
      margin: const EdgeInsetsDirectional.only(end: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      elevation: 1.5,
      child: Container(
        width: 100,
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${value.toStringAsFixed(0)} ج',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
