import 'package:flutter/material.dart';

class InventoryMovementReportScreen extends StatefulWidget {
  const InventoryMovementReportScreen({Key? key}) : super(key: key);

  @override
  State<InventoryMovementReportScreen> createState() =>
      _InventoryMovementReportScreenState();
}

class _InventoryMovementReportScreenState
    extends State<InventoryMovementReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // بيانات حركة المخزون تجريبية
  final List<Map<String, dynamic>> inventoryData = [
    {
      'date': '2025-10-24',
      'product': 'منتج 1',
      'type': 'وارد', // وارد/صادر/جرد/تسوية
      'quantity': 50,
      'note': 'شراء من مورد محمد',
    },
    {
      'date': '2025-10-24',
      'product': 'منتج 2',
      'type': 'صادر',
      'quantity': 30,
      'note': 'بيع لعميل أحمد',
    },
    {
      'date': '2025-10-23',
      'product': 'منتج 1',
      'type': 'صادر',
      'quantity': 15,
      'note': 'بيع لعميل صالح',
    },
    {
      'date': '2025-10-22',
      'product': 'منتج 3',
      'type': 'وارد',
      'quantity': 100,
      'note': 'شراء من شركة الاستيراد',
    },
    {
      'date': '2025-10-21',
      'product': 'منتج 2',
      'type': 'جرد',
      'quantity': 5,
      'note': 'تسوية جرد شهري',
    },
    {
      'date': '2025-10-20',
      'product': 'منتج 1',
      'type': 'وارد',
      'quantity': 25,
      'note': 'إرجاع من عميل',
    },
  ];

  final List<String> tabs = ['كل الحركات', 'وارد', 'صادر', 'جرد/تسوية'];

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
    final totalIn = inventoryData
        .where((row) => row['type'] == 'وارد')
        .fold<num>(0, (a, b) => a + b['quantity']);
    final totalOut = inventoryData
        .where((row) => row['type'] == 'صادر')
        .fold<num>(0, (a, b) => a + b['quantity']);
    final totalAdjustment = inventoryData
        .where((row) => row['type'] == 'جرد')
        .fold<num>(0, (a, b) => a + b['quantity']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير حركة المخزون'),
        backgroundColor: Colors.orange[700],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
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
                  _summaryCard(
                      'إجمالي الوارد', '$totalIn', Colors.green),
                  _summaryCard(
                      'إجمالي الصادر', '$totalOut', Colors.red),
                  _summaryCard('التسويات', '$totalAdjustment',
                      Colors.orange),
                  _summaryCard('عدد الحركات',
                      inventoryData.length.toString(), Colors.blue),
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
                buildInventoryList(inventoryData),
                buildInventoryList(
                    inventoryData.where((row) => row['type'] == 'وارد').toList()),
                buildInventoryList(
                    inventoryData.where((row) => row['type'] == 'صادر').toList()),
                buildInventoryList(
                    inventoryData.where((row) => row['type'] == 'جرد').toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildInventoryList(List<Map<String, dynamic>> filteredData) {
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Container(
          color: Colors.grey[200],
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: const Row(
            children: [
              Expanded(flex: 2, child: Text('التاريخ', textAlign: TextAlign.center)),
              Expanded(flex: 3, child: Text('المنتج', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('النوع', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('الكمية', textAlign: TextAlign.center)),
              Expanded(flex: 3, child: Text('ملاحظات', textAlign: TextAlign.center)),
            ],
          ),
        ),
        ...filteredData.map(
          (row) => Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                      flex: 2,
                      child:
                          Text('${row['date']}', textAlign: TextAlign.center)),
                  Expanded(
                      flex: 3,
                      child: Text('${row['product']}',
                          textAlign: TextAlign.center)),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: row['type'] == 'وارد'
                            ? Colors.green.withOpacity(0.2)
                            : row['type'] == 'صادر'
                                ? Colors.red.withOpacity(0.2)
                                : Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${row['type']}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: row['type'] == 'وارد'
                              ? Colors.green[800]
                              : row['type'] == 'صادر'
                                  ? Colors.red[800]
                                  : Colors.orange[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                      flex: 2,
                      child: Text('${row['quantity']}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(
                      flex: 3,
                      child: Text('${row['note']}',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.grey[700]))),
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
            Text(title,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
