import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/customers_provider.dart';
import '../models/customer.dart';
import 'add_customer_screen.dart';
import 'add_sale_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({Key? key}) : super(key: key);

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> tabs = ['نقدي', 'آجل', 'مرتجع', 'العملاء'];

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
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.green[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green[700],
            isScrollable: true,
            tabs: tabs.map((e) => Tab(text: e)).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddSaleScreen()),
                );
              },
              icon: Icon(Icons.point_of_sale, color: Colors.green[700]),
              label: Text(
                'إضافة فاتورة بيع جديدة',
                style: TextStyle(
                  color: Colors.green[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 16
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.green[700]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildInvoicesTab('نقدي'),
              _buildInvoicesTab('آجل'),
              _buildInvoicesTab('مرتجع'),
              _buildCustomersTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInvoicesTab(String status) {
    return const Center(
      child: Text(
        'لا يوجد فواتير بعد',
        style: TextStyle(fontSize: 18, color: Colors.grey)
      )
    );
  }

  Widget _buildCustomersTab() {
    final provider = context.watch<CustomersProvider>();
    
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
              );
            },
            icon: Icon(Icons.person_add, color: Colors.green[700]),
            label: Text(
              'إضافة عميل جديد',
              style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.green[700]!),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        Expanded(
          child: provider.customers.isEmpty
              ? const Center(
                  child: Text('لا يوجد عملاء بعد', style: TextStyle(fontSize: 18, color: Colors.grey)),
                )
              : ListView.builder(
                  itemCount: provider.customers.length,
                  itemBuilder: (context, i) {
                    final customer = provider.customers[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: customer.balance >= 0 ? Colors.green : Colors.red,
                          child: Text(
                            customer.name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(customer.name),
                        subtitle: Text('الهاتف: ${customer.phone ?? "لا يوجد"}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${customer.balance.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: customer.balance >= 0 ? Colors.green : Colors.red,
                              ),
                            ),
                            Text(customer.balanceStatus, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        onTap: () => _showCustomerOptions(customer),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showCustomerOptions(Customer customer) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات العميل'),
        content: Text('العميل: ${customer.name}'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddCustomerScreen(customer: customer),
                ),
              );
            },
            child: const Text('تعديل'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<CustomersProvider>();
              final success = await provider.deleteCustomer(customer.id);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم الحذف بنجاح')),
                );
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
  }
}
