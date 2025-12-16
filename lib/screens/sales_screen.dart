import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/customers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/products_provider.dart';
import '../../models/customer.dart';
import '../../models/invoice.dart';
import '../../models/payment.dart';

import 'add_customer_screen.dart';
import 'add_sale_screen.dart';
import 'return_invoice_screen.dart';
import '../../services/pdf_service.dart'; // تأكد إنك عملت ملف الـ Service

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
        // 1. شريط التبويبات العلوي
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
        
        // 2. زر إضافة فاتورة جديدة
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddSaleScreen()),
                );
              },
              icon: const Icon(Icons.point_of_sale, color: Colors.white),
              label: const Text(
                'إضافة فاتورة بيع جديدة',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ),

        // 3. محتوى التبويبات
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSalesTab('نقدي'),
              _buildSalesTab('آجل'),
              _buildSalesTab('مرتجع'),
              _buildCustomersTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // تبويب الفواتير (نقدي/آجل/مرتجع)
  // ==========================================
  Widget _buildSalesTab(String status) {
    final invoicesProvider = context.watch<InvoicesProvider>();
    
    // فلتر الفواتير حسب النوع (واستبعاد فواتير الشراء)
    final filteredInvoices = invoicesProvider.invoices
        .where((inv) => inv.type == status && !inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // الأحدث أولاً
    
    if (filteredInvoices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'لا يوجد فواتير بيع $status بعد',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: filteredInvoices.length,
      itemBuilder: (ctx, i) {
        final invoice = filteredInvoices[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: Colors.green[700],
              radius: 28,
              child: FittedBox(
                child: Text(
                  '${invoice.invoiceNo}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            title: Text(
              invoice.customerName ?? 'عميل غير معروف',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'تاريخ: ${DateFormat('yyyy-MM-dd').format(invoice.date)}\n'
                'إجمالي: ${invoice.total.toStringAsFixed(2)} ج',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            trailing: const Icon(Icons.more_vert),
            onTap: () => _showSaleOptions(invoice),
          ),
        );
      },
    );
  }

  // ==========================================
  // تبويب العملاء
  // ==========================================
  Widget _buildCustomersTab() {
    final provider = context.watch<CustomersProvider>();
    
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
              );
            },
            icon: const Icon(Icons.person_add, color: Colors.white),
            label: const Text('إضافة عميل جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
        Expanded(
          child: provider.customers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text('لا يوجد عملاء بعد', style: TextStyle(fontSize: 18, color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: provider.customers.length,
                  itemBuilder: (context, i) {
                    final customer = provider.customers[i];
                    final balance = -customer.balance; // عكس الإشارة لأن (سالب = عليه، موجب = له) في نظامك
                    final balanceAbs = balance.abs();
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: balanceAbs < 0.01
                              ? Colors.grey
                              : (balance > 0 ? Colors.red : Colors.green),
                          radius: 28,
                          child: Text(
                            customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Text('الهاتف: ${customer.phone ?? "لا يوجد"}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              balanceAbs < 0.01 ? '0.00 ج' : '${balance.toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: balanceAbs < 0.01
                                    ? Colors.grey
                                    : (balance > 0 ? Colors.red : Colors.green),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              balanceAbs < 0.01 ? 'متصفر' : (balance > 0 ? 'عليه' : 'له'),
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

  // ==========================================
  // خيارات الفاتورة (عرض، طباعة، مرتجع، حذف)
  // ==========================================
  void _showSaleOptions(Invoice invoice) {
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
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _showSaleDetails(invoice);
            },
            icon: const Icon(Icons.visibility),
            label: const Text('تفاصيل'),
          ),
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              // استدعاء خدمة الطباعة الجديدة
              final invoicesProvider = context.read<InvoicesProvider>();
              final items = invoicesProvider.getInvoiceItems(invoice.id);
              await PdfService.printInvoice(invoice, items);
            },
            icon: const Icon(Icons.print),
            label: const Text('طباعة'),
          ),
          if (invoice.type != 'مرتجع')
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReturnInvoiceScreen(originalInvoice: invoice)),
                );
              },
              icon: const Icon(Icons.assignment_return, color: Colors.orange),
              label: const Text('مرتجع', style: TextStyle(color: Colors.orange)),
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(invoice);
            },
            icon: const Icon(Icons.delete, color: Colors.red),
            label: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  // عرض تفاصيل الفاتورة (للقراءة فقط)
  void _showSaleDetails(Invoice invoice) {
    final invoicesProvider = context.read<InvoicesProvider>();
    final items = invoicesProvider.getInvoiceItems(invoice.id);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العميل: ${invoice.customerName}'),
                Text('التاريخ: ${DateFormat('yyyy-MM-dd').format(invoice.date)}'),
                const Divider(),
                ...items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(item.productName ?? '')),
                      Text('${item.quantity} × ${item.price} = ${item.amount.toStringAsFixed(2)}'),
                    ],
                  ),
                )),
                const Divider(),
                Text(
                  'الإجمالي: ${invoice.total.toStringAsFixed(2)} ج',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green),
                ),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))],
      ),
    );
  }

  // تأكيد حذف الفاتورة
  void _confirmDelete(Invoice invoice) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذه الفاتورة؟ سيتم استرجاع الكميات للمخزون.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لا')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteInvoice(invoice);
            },
            child: const Text('نعم، احذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // تنفيذ الحذف
  Future<void> _deleteInvoice(Invoice invoice) async {
    final invoicesProvider = context.read<InvoicesProvider>();
    final customersProvider = context.read<CustomersProvider>();
    final productsProvider = context.read<ProductsProvider>();

    final items = invoicesProvider.getInvoiceItems(invoice.id);

    // 1. استرجاع المخزون
    for (var item in items) {
      final product = productsProvider.getProductById(item.productId);
      if (product != null) {
        final newQty = invoice.type == 'مرتجع'
            ? product.quantity - item.quantity // لو بحذف مرتجع، الكمية تقل من المخزن
            : product.quantity + item.quantity; // لو بحذف بيع، الكمية ترجع للمخزن
        await productsProvider.updateQuantity(product.id, newQty);
      }
    }

    // 2. تعديل رصيد العميل
    final customer = customersProvider.getCustomerById(invoice.customerId);
    if (customer != null) {
      if (invoice.type == 'آجل') {
        customer.balance += invoice.total; // العميل كان عليه فلوس، لما نحذف الفاتورة الدين يقل (يعني الرصيد يزيد ناحية الموجب)
      } else if (invoice.type == 'مرتجع') {
        customer.balance -= invoice.total;
      }
      await customersProvider.updateCustomer(customer);
    }

    // 3. حذف الفاتورة نفسها
    await invoicesProvider.deleteInvoice(invoice.id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الفاتورة بنجاح'), backgroundColor: Colors.green),
      );
    }
  }

  // ==========================================
  // خيارات العميل (كشف حساب، تعديل، حذف)
  // ==========================================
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
              _showCustomerStatement(customer);
            },
            child: const Text('كشف الحساب'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddCustomerScreen(customer: customer)),
              );
            },
            child: const Text('تعديل'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // حذف العميل
              final provider = context.read<CustomersProvider>();
              await provider.deleteCustomer(customer.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف العميل')));
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  // عرض كشف حساب العميل
  void _showCustomerStatement(Customer customer) {
    final invoicesProvider = context.read<InvoicesProvider>();
    final paymentsProvider = context.read<PaymentsProvider>();

    final customerInvoices = invoicesProvider.invoices
        .where((inv) => inv.customerId == customer.id && !inv.type.startsWith('شراء'))
        .toList();

    final customerPayments = paymentsProvider.payments
        .where((pay) => pay.partyId == customer.id && pay.partyType == Payment.partyCustomer)
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('كشف حساب: ${customer.name}'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الرصيد:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        '${(-customer.balance).toStringAsFixed(2)} ج',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: (-customer.balance) > 0 ? Colors.red : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                const Text('آخر الفواتير:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...customerInvoices.take(5).map((inv) => ListTile(
                  title: Text('فاتورة #${inv.invoiceNo}'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(inv.date)),
                  trailing: Text('${inv.total} ج'),
                  dense: true,
                )),
                const Divider(),
                const Text('آخر المدفوعات:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...customerPayments.take(5).map((pay) => ListTile(
                  title: Text(pay.type == 'receipt' ? 'قبض' : 'صرف'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(pay.date)),
                  trailing: Text('${pay.amount} ج', style: const TextStyle(color: Colors.green)),
                  dense: true,
                )),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
      ),
    );
  }
}
