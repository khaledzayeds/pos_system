import 'package:flutter/material.dart';

class InventoryReportScreen extends StatefulWidget {
  const InventoryReportScreen({Key? key}) : super(key: key);

  @override
  State<InventoryReportScreen> createState() => _InventoryReportScreenState();
}

class _InventoryReportScreenState extends State<InventoryReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // بيانات المخزون (تجريبية)
  final List<Map<String, dynamic>> inventoryData = [
    {
      'product': 'منتج 1',
      'category': 'فئة أ',
      'quantity': 120,
      'minQuantity': 50,
      'price': 70.0,
      'totalValue': 8400.0,
    },
    {
      'product': 'منتج 2',
      'category': 'فئة أ',
      'quantity': 25,
      'minQuantity': 30,
      'price': 90.0,
      'totalValue': 2250.0,
    },
    {
      'product': 'منتج 3',
      'category': 'فئة ب',
      'quantity': 200,
      'minQuantity': 100,
      'price': 125.0,
      'totalValue': 25000.0,
    },
    {
      'product': 'منتج 4',
      'category': 'فئة ب',
      'quantity': 5,
      'minQuantity': 20,
      'price': 150.0,
      'totalValue': 750.0,
    },
    {
      'product': 'منتج 5',
      'category': 'فئة ج',
      'quantity': 80,
      'minQuantity': 40,
      'price': 45.0,
      'totalValue': 3600.0,
    },
    {
      'product': 'منتج 6',
      'category': 'فئة ج',
      'quantity': 0,
      'minQuantity': 10,
      'price': 200.0,
      'totalValue': 0.0,
    },
  ];

  final List<String> tabs = ['كل المنتجات', 'ناقص', 'نفذ'];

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
    final totalItems = inventoryData.length;
    final totalQuantity =
        inventoryData.fold<int>(0, (a, b) => a + (b['quantity'] as int));
    final totalValue = inventoryData.fold<double>(
        0.0, (a, b) => a + (b['totalValue'] as double));
    final lowStock = inventoryData
        .where((item) =>
            (item['quantity'] as int) < (item['minQuantity'] as int) &&
            (item['quantity'] as int) > 0)
        .length;
    final outOfStock =
        inventoryData.where((item) => (item['quantity'] as int) == 0).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير جرد المخزون'),
        backgroundColor: Colors.brown[700],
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
                  _summaryCard(
                      'عدد الأصناف', totalItems.toString(), Colors.blue),
                  _summaryCard('إجمالي الكميات', totalQuantity.toString(),
                      Colors.teal),
                  _summaryCard('قيمة المخزون',
                      totalValue.toStringAsFixed(0), Colors.green),
                  _summaryCard('ناقص', lowStock.toString(), Colors.orange),
                  _summaryCard('نفذ', outOfStock.toString(), Colors.red),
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
                buildInventoryList(inventoryData
                    .where((item) =>
                        (item['quantity'] as int) <
                            (item['minQuantity'] as int) &&
                        (item['quantity'] as int) > 0)
                    .toList()),
                buildInventoryList(inventoryData
                    .where((item) => (item['quantity'] as int) == 0)
                    .toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildInventoryList(List<Map<String, dynamic>> filteredData) {
    if (filteredData.isEmpty) {
      return const Center(
        child: Text('لا توجد منتجات في هذه الفئة',
            style: TextStyle(fontSize: 16, color: Colors.grey)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Container(
          color: Colors.grey[200],
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: const Row(
            children: [
              Expanded(
                  flex: 3,
                  child: Text('اسم المنتج', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2, child: Text('الفئة', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2,
                  child: Text('الكمية المتوفرة', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2,
                  child: Text('الحد الأدنى', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2, child: Text('السعر', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2,
                  child: Text('القيمة الإجمالية', textAlign: TextAlign.center)),
              Expanded(
                  flex: 2, child: Text('الحالة', textAlign: TextAlign.center)),
            ],
          ),
        ),
        ...filteredData.map(
          (item) {
            final quantity = item['quantity'] as int;
            final minQuantity = item['minQuantity'] as int;
            String status = 'جيد';
            Color statusColor = Colors.green;

            if (quantity == 0) {
              status = 'نفذ';
              statusColor = Colors.red;
            } else if (quantity < minQuantity) {
              status = 'ناقص';
              statusColor = Colors.orange;
            }

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                        flex: 3,
                        child: Text('${item['product']}',
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(
                        flex: 2,
                        child: Text('${item['category']}',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[700]))),
                    Expanded(
                      flex: 2,
                      child: Text('$quantity',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: statusColor)),
                    ),
                    Expanded(
                        flex: 2,
                        child: Text('$minQuantity',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[600]))),
                    Expanded(
                        flex: 2,
                        child: Text('${item['price']}',
                            textAlign: TextAlign.center)),
                    Expanded(
                        flex: 2,
                        child: Text(
                            (item['totalValue'] as double).toStringAsFixed(0),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.teal))),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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
