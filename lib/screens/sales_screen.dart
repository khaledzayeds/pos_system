import 'package:flutter/material.dart';
import 'add_sale_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({Key? key}) : super(key: key);

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // قائمة فواتير وهمية (dummy)
  List<Map<String, String>> dummyInvoices = [
    {
      'no': '1001',
      'customer': 'عميل أحمد',
      'date': '2025-10-20',
      'total': '950',
      'status': 'نقدي'
    },
    {
      'no': '1002',
      'customer': 'بيع لمحمود',
      'date': '2025-10-19',
      'total': '420',
      'status': 'آجل'
    },
    {
      'no': '1003',
      'customer': 'Mostafa',
      'date': '2025-10-16',
      'total': '300',
      'status': 'مرتجع'
    },
  ];

  // Tabs
  final List<String> tabs = [
    'كل الفواتير',
    'نقدي',
    'آجل',
    'مرتجع',
    'أرشيف'
  ];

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

  void _comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('قيد التطوير - Coming Soon')),
    );
  }

 void _addSale() {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const AddSaleScreen()),
  );
}

  void _invoiceOptionsDialog(Map<String, String> invoice) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات الفاتورة'),
        content: Text('فاتورة رقم: ${invoice['no']} للعميل: ${invoice['customer']}'),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('قيد التطوير: عرض الفاتورة!')),
                );
              },
              child: const Text('عرض', style: TextStyle(color: Colors.teal))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('قيد التطوير: تعديل!')),
                );
              },
              child: const Text('تعديل', style: TextStyle(color: Colors.blue))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('قيد التطوير: حذف!')),
                );
              },
              child: const Text('حذف', style: TextStyle(color: Colors.red))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('قيد التطوير: طباعة!')),
                );
              },
              child: const Text('طباعة', style: TextStyle(color: Colors.orange))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
              },
              child: const Text('إلغاء')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.green[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green[700],
            tabs: tabs.map((e) => Tab(text: e)).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addSale,
              icon: Icon(Icons.point_of_sale, color: Colors.green[700]),
              label: Text(
                'إضافة فاتورة بيع جديدة',
                style: TextStyle(
                  color: Colors.green[700], fontWeight: FontWeight.bold, fontSize: 16),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.green[700]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.white,
                elevation: 0,
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: tabs.map((tabName) {
              // تصفية حسب التاب أو اظهاره كما هو الآن
              List<Map<String, String>> filtered = tabName == 'كل الفواتير'
                  ? dummyInvoices
                  : dummyInvoices.where((inv) => inv['status'] == tabName).toList();
              return filtered.isEmpty
                  ? const Center(child: Text('لا يوجد فواتير بعد.', style: TextStyle(fontSize: 18, color: Colors.grey)))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final invoice = filtered[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.green[700],
                              child: Text(
                                invoice['no']!,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text('${invoice['customer']}'),
                            subtitle: Text('تاريخ: ${invoice['date']}  – إجمالي: ${invoice['total']} جنيه'),
                            trailing: Text(invoice['status'] ?? '', style: TextStyle(fontSize: 13, color: Colors.green[700])),
                            onTap: () => _invoiceOptionsDialog(invoice),
                          ),
                        );
                      });
            }).toList(),
          ),
        )
      ],
    );
  }
}
