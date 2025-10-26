import 'package:flutter/material.dart';

class UsersPerformanceReportScreen extends StatefulWidget {
  const UsersPerformanceReportScreen({Key? key}) : super(key: key);

  @override
  State<UsersPerformanceReportScreen> createState() =>
      _UsersPerformanceReportScreenState();
}

class _UsersPerformanceReportScreenState
    extends State<UsersPerformanceReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // بيانات أداء المستخدمين (تجريبية)
  final List<Map<String, dynamic>> usersPerformance = [
    {
      'name': 'أحمد الكاشير',
      'role': 'كاشير',
      'invoices': 45,
      'sales': 67500.0,
      'returns': 2,
      'returnsAmount': 1200.0,
    },
    {
      'name': 'محمد البائع',
      'role': 'بائع',
      'invoices': 38,
      'sales': 52300.0,
      'returns': 5,
      'returnsAmount': 3400.0,
    },
    {
      'name': 'سارة المحاسبة',
      'role': 'محاسب',
      'invoices': 12,
      'sales': 18900.0,
      'returns': 1,
      'returnsAmount': 500.0,
    },
    {
      'name': 'علي المخزن',
      'role': 'أمين مخزن',
      'invoices': 0,
      'sales': 0.0,
      'returns': 0,
      'returnsAmount': 0.0,
    },
  ];

  // حركات تفصيلية لكل مستخدم (مثال)
  final Map<String, List<Map<String, dynamic>>> userTransactions = {
    'أحمد الكاشير': [
      {
        'date': '2025-10-24',
        'invoice': '10012',
        'customer': 'عميل أحمد',
        'amount': 1750.0,
        'type': 'بيع'
      },
      {
        'date': '2025-10-23',
        'invoice': '10013',
        'customer': 'عميل صالح',
        'amount': 2200.0,
        'type': 'بيع'
      },
      {
        'date': '2025-10-22',
        'invoice': 'R001',
        'customer': 'عميل محمد',
        'amount': 600.0,
        'type': 'مرتجع'
      },
    ],
    'محمد البائع': [
      {
        'date': '2025-10-24',
        'invoice': '10015',
        'customer': 'عميل نور',
        'amount': 1990.0,
        'type': 'بيع'
      },
      {
        'date': '2025-10-21',
        'invoice': 'R002',
        'customer': 'عميل إبراهيم',
        'amount': 1200.0,
        'type': 'مرتجع'
      },
    ],
  };

  final List<String> tabs = ['ملخص الأداء', 'التفاصيل'];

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
    final totalSales =
        usersPerformance.fold<double>(0.0, (a, b) => a + (b['sales'] ?? 0.0));
    final totalInvoices =
        usersPerformance.fold<double>(0, (a, b) => a + (b['invoices'] ?? 0));

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير أداء المستخدمين'),
        backgroundColor: Colors.red[700],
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
          // كروت ملخص عام
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _summaryCard(
                      'عدد الموظفين', usersPerformance.length.toString(), Colors.blue),
                  _summaryCard(
                      'إجمالي المبيعات', totalSales.toStringAsFixed(0), Colors.green),
                  _summaryCard('إجمالي الفواتير', totalInvoices.toString(),
                      Colors.orange),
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
                buildSummaryView(),
                buildDetailsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // عرض ملخص أداء كل موظف
  Widget buildSummaryView() {
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Container(
          color: Colors.grey[200],
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: const Row(
            children: [
              Expanded(flex: 3, child: Text('اسم الموظف', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('الوظيفة', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('عدد الفواتير', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('المبيعات', textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('المرتجعات', textAlign: TextAlign.center)),
            ],
          ),
        ),
        ...usersPerformance.map(
          (user) => Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.blue[100],
                          child: Text(
                            user['name'][0],
                            style: TextStyle(
                                color: Colors.blue[800],
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${user['name']}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                      flex: 2,
                      child: Text('${user['role']}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[700]))),
                  Expanded(
                      flex: 2,
                      child: Text('${user['invoices']}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(
                      flex: 2,
                      child: Text('${user['sales'].toStringAsFixed(0)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.green, fontWeight: FontWeight.bold))),
                  Expanded(
                      flex: 2,
                      child: Text('${user['returns']}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.red, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }

  // عرض تفاصيل حركات الموظفين
  Widget buildDetailsView() {
    return ListView(
      padding: const EdgeInsets.all(10),
      children: usersPerformance.map((user) {
        final transactions = userTransactions[user['name']] ?? [];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: Colors.red[100],
              child: Text(
                user['name'][0],
                style: TextStyle(
                    color: Colors.red[800], fontWeight: FontWeight.bold),
              ),
            ),
            title: Text('${user['name']}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${user['role']} - ${user['invoices']} فاتورة'),
            children: transactions.isEmpty
                ? [
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Text('لا توجد حركات لهذا الموظف',
                          style: TextStyle(color: Colors.grey)),
                    )
                  ]
                : [
                    Container(
                      color: Colors.grey[100],
                      padding: const EdgeInsets.all(8),
                      child: const Row(
                        children: [
                          Expanded(child: Text('التاريخ', textAlign: TextAlign.center)),
                          Expanded(child: Text('الفاتورة', textAlign: TextAlign.center)),
                          Expanded(child: Text('العميل', textAlign: TextAlign.center)),
                          Expanded(child: Text('القيمة', textAlign: TextAlign.center)),
                          Expanded(child: Text('النوع', textAlign: TextAlign.center)),
                        ],
                      ),
                    ),
                    ...transactions.map(
                      (trans) => Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Expanded(child: Text('${trans['date']}', textAlign: TextAlign.center)),
                            Expanded(child: Text('${trans['invoice']}', textAlign: TextAlign.center)),
                            Expanded(child: Text('${trans['customer']}', textAlign: TextAlign.center)),
                            Expanded(child: Text('${trans['amount']}', textAlign: TextAlign.center)),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: trans['type'] == 'بيع'
                                      ? Colors.green.withOpacity(0.2)
                                      : Colors.red.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${trans['type']}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: trans['type'] == 'بيع'
                                        ? Colors.green[800]
                                        : Colors.red[800],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  ],
          ),
        );
      }).toList(),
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
