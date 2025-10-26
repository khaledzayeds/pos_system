import 'package:flutter/material.dart';
import 'add_purchase_screen.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({Key? key}) : super(key: key);

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // قائمة فواتير شراء وهمية (dummy)
  List<Map<String, String>> dummyPurchases = [
    {
      'no': '8001',
      'supplier': 'مورد محمد',
      'date': '2025-10-15',
      'total': '740',
      'status': 'كاش'
    },
    {
      'no': '8002',
      'supplier': 'شركة الاستيراد',
      'date': '2025-10-10',
      'total': '3120',
      'status': 'آجل'
    },
    {
      'no': '8003',
      'supplier': 'مورد كاش',
      'date': '2025-09-29',
      'total': '180',
      'status': 'كاش'
    },
  ];

  final List<String> tabs = ['كل الفواتير', 'كاش', 'آجل', 'مرتجع', 'أرشيف'];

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

  void _addPurchase() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
    );
  }

  void _purchaseOptionsDialog(Map<String, String> purchase) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات الفاتورة'),
        content: Text('فاتورة رقم: ${purchase['no']} للمورد: ${purchase['supplier']}'),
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
        // TabBar
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.blue[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue[700],
            tabs: tabs.map((e) => Tab(text: e)).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addPurchase,
              icon: Icon(Icons.add_shopping_cart, color: Colors.blue[700]),
              label: Text(
                'إضافة فاتورة مشتريات جديدة',
                style: TextStyle(
                  color: Colors.blue[700], fontWeight: FontWeight.bold, fontSize: 16),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.blue[700]!),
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
              List<Map<String, String>> filtered = tabName == 'كل الفواتير'
                  ? dummyPurchases
                  : dummyPurchases.where((inv) => inv['status'] == tabName).toList();
              return filtered.isEmpty
                  ? const Center(child: Text('لا يوجد فواتير بعد.', style: TextStyle(fontSize: 18, color: Colors.grey)))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final purchase = filtered[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue[700],
                              child: Text(
                                purchase['no']!,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text('${purchase['supplier']}'),
                            subtitle: Text('تاريخ: ${purchase['date']}  – إجمالي: ${purchase['total']} ج'),
                            trailing: Text(purchase['status'] ?? '', style: TextStyle(fontSize: 13, color: Colors.blue[700])),
                            onTap: () => _purchaseOptionsDialog(purchase),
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
