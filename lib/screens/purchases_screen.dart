import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';
import '../models/supplier.dart';
import '../models/invoice.dart';
import 'add_supplier_screen.dart';
import 'add_purchase_screen.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({Key? key}) : super(key: key);

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> tabs = ['نقدي', 'آجل', 'مرتجع', 'الموردين'];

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
            labelColor: Colors.blue[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue[700],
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
                  MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
                );
              },
              icon: Icon(Icons.shopping_cart, color: Colors.blue[700]),
              label: Text(
                'إضافة فاتورة شراء جديدة',
                style: TextStyle(
                  color: Colors.blue[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 16
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.blue[700]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPurchasesTab('شراء-نقدي'),
              _buildPurchasesTab('شراء-آجل'),
              _buildPurchasesTab('شراء-مرتجع'),
              _buildSuppliersTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPurchasesTab(String status) {
    final invoicesProvider = context.watch<InvoicesProvider>();
    
    // فلترة فواتير الشراء حسب النوع
    final filteredInvoices = invoicesProvider.invoices
        .where((inv) => inv.type == status)
        .toList();
    
    if (filteredInvoices.isEmpty) {
      return const Center(
        child: Text(
          'لا يوجد فواتير شراء بعد',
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
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue[700],
              child: Text(
                '${invoice.invoiceNo}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            title: Text(invoice.customerName ?? 'مورد غير معروف'),
            subtitle: Text(
              'تاريخ: ${invoice.date.year}-${invoice.date.month}-${invoice.date.day}\n'
              'إجمالي: ${invoice.total.toStringAsFixed(2)} ج',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  invoice.type.replaceAll('شراء-', ''),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700]
                  ),
                ),
              ],
            ),
            isThreeLine: true,
            onTap: () => _showPurchaseOptions(invoice),
          ),
        );
      },
    );
  }

  Widget _buildSuppliersTab() {
    final provider = context.watch<SuppliersProvider>();
    
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddSupplierScreen()),
              );
            },
            icon: Icon(Icons.person_add, color: Colors.blue[700]),
            label: Text(
              'إضافة مورد جديد',
              style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.blue[700]!),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        Expanded(
          child: provider.suppliers.isEmpty
              ? const Center(
                  child: Text('لا يوجد موردين بعد', style: TextStyle(fontSize: 18, color: Colors.grey)),
                )
              : ListView.builder(
                  itemCount: provider.suppliers.length,
                  itemBuilder: (context, i) {
                    final supplier = provider.suppliers[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: supplier.balance >= 0 ? Colors.blue : Colors.red,
                          child: Text(
                            supplier.name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(supplier.name),
                        subtitle: Text('الهاتف: ${supplier.phone ?? "لا يوجد"}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${supplier.balance.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: supplier.balance >= 0 ? Colors.blue : Colors.red,
                              ),
                            ),
                            Text(supplier.balanceStatus, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        onTap: () => _showSupplierOptions(supplier),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showPurchaseOptions(Invoice invoice) {
    final invoicesProvider = context.read<InvoicesProvider>();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات فاتورة الشراء'),
        content: Text(
          'فاتورة رقم: ${invoice.invoiceNo}\n'
          'المورد: ${invoice.customerName}\n'
          'الإجمالي: ${invoice.total.toStringAsFixed(2)} ج',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showPurchaseDetails(invoice, invoicesProvider);
            },
            child: const Text('عرض التفاصيل'),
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

  void _showPurchaseDetails(Invoice invoice, InvoicesProvider provider) {
    final items = provider.getInvoiceItems(invoice.id);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة شراء رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المورد: ${invoice.customerName}'),
              Text('التاريخ: ${invoice.date.year}-${invoice.date.month}-${invoice.date.day}'),
              Text('النوع: ${invoice.type.replaceAll('شراء-', '')}'),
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

  void _showSupplierOptions(Supplier supplier) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات المورد'),
        content: Text('المورد: ${supplier.name}'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddSupplierScreen(supplier: supplier),
                ),
              );
            },
            child: const Text('تعديل'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<SuppliersProvider>();
              final success = await provider.deleteSupplier(supplier.id);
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
