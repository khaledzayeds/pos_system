import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/customers_provider.dart';
import '../providers/invoices_provider.dart';
import '../models/customer.dart';
import '../models/invoice.dart';
import 'add_customer_screen.dart';
import 'add_sale_screen.dart';
import 'return_invoice_screen.dart';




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
    final invoicesProvider = context.watch<InvoicesProvider>();
    
    // فلترة الفواتير حسب النوع
    final filteredInvoices = invoicesProvider.invoices
        .where((inv) => inv.type == status)
        .toList();
    
    if (filteredInvoices.isEmpty) {
      return const Center(
        child: Text(
          'لا يوجد فواتير بعد',
          style: TextStyle(fontSize: 18, color: Colors.grey)
        )
      );
    }
    
    return ListView.builder(
      itemCount: filteredInvoices.length,
      itemBuilder: (ctx, i) {
        final invoice = filteredInvoices[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            onTap: () => _showInvoiceOptions(invoice),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // === رقم الفاتورة (أيقونة) ===
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '#${invoice.invoiceNo}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          invoice.type,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // === معلومات الفاتورة ===
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          invoice.customerName ?? 'عميل غير معروف',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'التاريخ: ${invoice.date.day}/${invoice.date.month}/${invoice.date.year}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // === الإجمالي ===
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${invoice.total.toStringAsFixed(2)} ج',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green[200]!),
                        ),
                        child: Text(
                          'عرض',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.green[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
                    // ✅ عكس إشارة الرصيد للعرض
                    final displayBalance = -customer.balance;
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: displayBalance > 0 ? Colors.red : Colors.green,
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
                              '${displayBalance.abs().toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: displayBalance > 0 ? Colors.red : Colors.green,
                              ),
                            ),
                            Text(
                              displayBalance > 0 ? 'عليه' : 'له',
                              style: const TextStyle(fontSize: 12),
                            ),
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

  void _showInvoiceOptions(Invoice invoice) {
    final invoicesProvider = context.read<InvoicesProvider>();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات الفاتورة'),
        content: Text(
          'فاتورة رقم: ${invoice.invoiceNo}\n'
          'العميل: ${invoice.customerName}\n'
          'الإجمالي: ${invoice.total.toStringAsFixed(2)} ج',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showInvoiceDetails(invoice, invoicesProvider);
            },
            child: const Text('عرض التفاصيل'),
          ),
          if (invoice.type != 'مرتجع')
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReturnInvoiceScreen(originalInvoice: invoice),
                  ),
                );
              },
              child: const Text('مرتجع', style: TextStyle(color: Colors.orange)),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('قيد التطوير: طباعة')),
              );
            },
            child: const Text('طباعة'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _showInvoiceDetails(Invoice invoice, InvoicesProvider provider) {
    final items = provider.getInvoiceItems(invoice.id);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('العميل: ${invoice.customerName}'),
              Text('التاريخ: ${invoice.date.year}-${invoice.date.month}-${invoice.date.day}'),
              Text('النوع: ${invoice.type}'),
              const Divider(),
              const Text('البنود:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '${item.productName} - الكمية: ${item.quantity} × ${item.price.toStringAsFixed(2)} = ${item.amount.toStringAsFixed(2)} ج',
                ),
              )),
              const Divider(),
              Text(
                'الإجمالي: ${invoice.total.toStringAsFixed(2)} ج',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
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
