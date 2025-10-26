import 'package:flutter/material.dart';

class PurchasesReportScreen extends StatefulWidget {
  const PurchasesReportScreen({Key? key}) : super(key: key);

  @override
  State<PurchasesReportScreen> createState() => _PurchasesReportScreenState();
}

class _PurchasesReportScreenState extends State<PurchasesReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // بيانات مشتريات تجريبية
  final List<Map<String, dynamic>> purchasesData = [
    {
      'invoice': '8001',
      'supplier': 'مورد محمد',
      'date': '2025-10-23',
      'amount': 3200,
      'paid': true,
    },
    {
      'invoice': '8002',
      'supplier': 'شركة الاستيراد',
      'date': '2025-10-22',
      'amount': 5400,
      'paid': false,
    },
    {
      'invoice': '8003',
      'supplier': 'مورد كاش',
      'date': '2025-10-20',
      'amount': 1800,
      'paid': true,
    },
    {
      'invoice': '8004',
      'supplier': 'مورد الجملة',
      'date': '2025-10-18',
      'amount': 7200,
      'paid': false,
    },
    {
      'invoice': '8005',
      'supplier': 'مورد محمد',
      'date': '2025-10-15',
      'amount': 2100,
      'paid': true,
    },
  ];

  final List<String> tabs = ['كل الفواتير', 'المدفوعة', 'الآجلة'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSum = purchasesData.fold<num>(0, (a, b) => a + b['amount']);
    final paidSum = purchasesData
        .where((row) => row['paid'] == true)
        .fold<num>(0, (a, b) => a + b['amount']);
    final unpaidSum = totalSum - paidSum;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المشتريات'),
        backgroundColor: Colors.blue[700],
        bottom: TabBar(
          controller: _tabController,
          tabs: tabs.map((e) => Tab(text: e)).toList(),
        ),
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: تصدير Excel'))),
            icon: const Icon(Icons.file_download),
          ),
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قريبًا: طباعة'))),
            icon: const Icon(Icons.print),
          ),
        ],
      ),
      body: Column(
        children: [
          // كروت ملخص
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _summaryCard('عدد الفواتير', purchasesData.length.toString(), Colors.blue),
                  _summaryCard('الإجمالي', '$totalSum ج', Colors.teal),
                  _summaryCard('المدفوع', '$paidSum ج', Colors.green),
                  _summaryCard('غير مدفوع', '$unpaidSum ج', Colors.redAccent),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          // TabBarView
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                buildPurchasesList(purchasesData),
                buildPurchasesList(purchasesData.where((row) => row['paid']).toList()),
                buildPurchasesList(purchasesData.where((row) => !row['paid']).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPurchasesList(List<Map<String, dynamic>> filteredPurchases) {
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Container(
          color: Colors.grey[200],
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: const Row(
            children: [
              Expanded(flex: 2, child: Text('رقم الفاتورة', textAlign: TextAlign.center)),
              Expanded(flex: 3, child: Text('اسم المورد', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('التاريخ', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('القيمة', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('الحالة', textAlign: TextAlign.center)),
            ],
          ),
        ),
        ...filteredPurchases.map(
          (row) => Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                      flex: 2,
                      child: Text('${row['invoice']}',
                          textAlign: TextAlign.center)),
                  Expanded(
                      flex: 3,
                      child: Text('${row['supplier']}',
                          textAlign: TextAlign.center)),
                  Expanded(
                      flex: 2,
                      child:
                          Text('${row['date']}', textAlign: TextAlign.center)),
                  Expanded(
                      flex: 2,
                      child: Text('${row['amount']}',
                          textAlign: TextAlign.center)),
                  Expanded(
                    flex: 2,
                    child: Text(
                      row['paid'] ? 'مدفوع' : 'آجل',
                      style: TextStyle(
                          color: row['paid'] ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }

  Widget _summaryCard(String title, String value, Color color) {
    return Card(
      margin: const EdgeInsetsDirectional.only(end: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      elevation: 1.5,
      child: Container(
        width: 110,
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
