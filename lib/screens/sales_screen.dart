import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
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

  Widget _buildSalesTab(String status) {
    final invoicesProvider = context.watch<InvoicesProvider>();
    
    final filteredInvoices = invoicesProvider.invoices
        .where((inv) => inv.type == status && !inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: Colors.green[700],
              radius: 28,
              child: Text(
                '${invoice.invoiceNo}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              invoice.customerName ?? 'عميل غير معروف',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'تاريخ: ${invoice.date.day}/${invoice.date.month}/${invoice.date.year}\n'
                'إجمالي: ${invoice.total.toStringAsFixed(2)} ج',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[700]!),
              ),
              child: Text(
                invoice.type,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[700],
                ),
              ),
            ),
            isThreeLine: true,
            onTap: () => _showSaleOptions(invoice),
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
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
              );
            },
            icon: const Icon(Icons.person_add, color: Colors.white),
            label: const Text(
              'إضافة عميل جديد',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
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
                      const Text(
                        'لا يوجد عملاء بعد',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: provider.customers.length,
                  itemBuilder: (context, i) {
                    final customer = provider.customers[i];
                    final balance = -customer.balance;
                    final balanceAbs = balance.abs();
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: balanceAbs < 0.01
                              ? Colors.grey
                              : (balance > 0 ? Colors.red : Colors.green),
                          radius: 28,
                          child: Text(
                            customer.name[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          customer.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'الهاتف: ${customer.phone ?? "لا يوجد"}',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              balanceAbs < 0.01
                                  ? '0.00 ج'
                                  : '${balance.toStringAsFixed(2)} ج',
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
                              balanceAbs < 0.01
                                  ? 'متصفر'
                                  : (balance > 0 ? 'عليه' : 'له'),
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
            label: const Text('عرض التفاصيل'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _printInvoice(invoice);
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
                  MaterialPageRoute(
                    builder: (_) => ReturnInvoiceScreen(originalInvoice: invoice),
                  ),
                );
              },
              icon: const Icon(Icons.assignment_return, color: Colors.orange),
              label: const Text('عمل مرتجع', style: TextStyle(color: Colors.orange)),
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(invoice);
            },
            icon: const Icon(Icons.delete, color: Colors.red),
            label: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _showSaleDetails(Invoice invoice) {
    final invoicesProvider = context.read<InvoicesProvider>();
    final items = invoicesProvider.getInvoiceItems(invoice.id);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة بيع رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العميل: ${invoice.customerName}'),
                Text('التاريخ: ${invoice.date.day}/${invoice.date.month}/${invoice.date.year}'),
                Text('النوع: ${invoice.type}'),
                if (invoice.notes != null && invoice.notes!.isNotEmpty) 
                  Text('ملاحظات: ${invoice.notes}'),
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

  Future<void> _printInvoice(Invoice invoice) async {
    final invoicesProvider = context.read<InvoicesProvider>();
    final items = invoicesProvider.getInvoiceItems(invoice.id);

    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicFontBold = await PdfGoogleFonts.cairoBold();

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'فاتورة بيع',
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green700,
                        font: arabicFontBold,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: 100,
                      height: 3,
                      color: PdfColors.green700,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 25),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.green700, width: 2),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'رقم الفاتورة: ${invoice.invoiceNo}',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            font: arabicFontBold,
                          ),
                          textDirection: pw.TextDirection.rtl,
                        ),
                        pw.Text(
                          'التاريخ: ${DateFormat('yyyy-MM-dd').format(invoice.date)}',
                          style: pw.TextStyle(fontSize: 12, font: arabicFont),
                          textDirection: pw.TextDirection.rtl,
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'العميل: ${invoice.customerName}',
                      style: pw.TextStyle(fontSize: 13, font: arabicFont),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.Text(
                      'النوع: ${invoice.type}',
                      style: pw.TextStyle(fontSize: 13, font: arabicFont),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    if (invoice.notes != null && invoice.notes!.isNotEmpty)
                      pw.Text(
                        'ملاحظات: ${invoice.notes}',
                        style: pw.TextStyle(fontSize: 11, font: arabicFont),
                        textDirection: pw.TextDirection.rtl,
                      ),
                  ],
                ),
              ),
              pw.SizedBox(height: 25),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400, width: 1),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.green100),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'المنتج',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            font: arabicFontBold,
                          ),
                          textDirection: pw.TextDirection.rtl,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'الكمية',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            font: arabicFontBold,
                          ),
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'السعر',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            font: arabicFontBold,
                          ),
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'الإجمالي',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            font: arabicFontBold,
                          ),
                          textDirection: pw.TextDirection.rtl,
                          textAlign: pw.TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  ...items.map((item) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          item.productName ?? 'منتج غير معروف',
                          style: pw.TextStyle(fontSize: 11, font: arabicFont),
                          textDirection: pw.TextDirection.rtl,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          '${item.quantity}',
                          style: pw.TextStyle(fontSize: 11, font: arabicFont),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          '${item.price.toStringAsFixed(2)} ج',
                          style: pw.TextStyle(fontSize: 11, font: arabicFont),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          '${item.amount.toStringAsFixed(2)} ج',
                          style: pw.TextStyle(fontSize: 11, font: arabicFont),
                          textAlign: pw.TextAlign.right,
                        ),
                      ),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 25),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.green50,
                  border: pw.Border.all(color: PdfColors.green700, width: 2),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الإجمالي:',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFontBold,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.Text(
                      '${invoice.total.toStringAsFixed(2)} ج',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green700,
                        font: arabicFontBold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'شكراً لتعاملكم معنا',
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                    font: arabicFont,
                  ),
                  textDirection: pw.TextDirection.rtl,
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  void _confirmDelete(Invoice invoice) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text(
          'هل تريد حذف الفاتورة رقم ${invoice.invoiceNo}؟\n'
          'سيتم إرجاع المنتجات للمخزون وتعديل رصيد العميل.\n\n'
          '⚠️ هذا الإجراء لا يمكن التراجع عنه!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لا'),
          ),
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

  Future<void> _deleteInvoice(Invoice invoice) async {
    final invoicesProvider = context.read<InvoicesProvider>();
    final customersProvider = context.read<CustomersProvider>();
    final productsProvider = context.read<ProductsProvider>();

    final items = invoicesProvider.getInvoiceItems(invoice.id);

    for (var item in items) {
      final product = productsProvider.getProductById(item.productId);
      if (product != null) {
        final newQty = invoice.type == 'مرتجع'
            ? product.quantity - item.quantity
            : product.quantity + item.quantity;
        await productsProvider.updateQuantity(product.id, newQty);
      }
    }

    final customer = customersProvider.getCustomerById(invoice.customerId);
    if (customer != null) {
      if (invoice.type == 'آجل') {
        customer.balance += invoice.total;
      } else if (invoice.type == 'مرتجع') {
        customer.balance -= invoice.total;
      }
      await customersProvider.updateCustomer(customer);
    }

    await invoicesProvider.deleteInvoice(invoice.id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم حذف الفاتورة بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    }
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
              _showCustomerStatement(customer);
            },
            child: const Text('كشف الحساب'),
          ),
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

  void _showCustomerStatement(Customer customer) {
    final invoicesProvider = context.read<InvoicesProvider>();
    final paymentsProvider = context.read<PaymentsProvider>();

    final customerInvoices = invoicesProvider.invoices
        .where((inv) => inv.customerId == customer.id && !inv.type.startsWith('شراء'))
        .toList();

    final customerPayments = paymentsProvider.payments
        .where((pay) =>
            pay.partyId == customer.id &&
            pay.partyType == 'customer')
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
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'الرصيد:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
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
                const Text('الفواتير:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...customerInvoices.map((inv) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('فاتورة #${inv.invoiceNo} - ${inv.total.toStringAsFixed(2)} ج (${inv.type})'),
                )),
                const SizedBox(height: 12),
                const Text('المدفوعات:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...customerPayments.map((pay) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${pay.type == 'receipt' ? 'قبض' : 'صرف'}: ${pay.amount.toStringAsFixed(2)} ج',
                  ),
                )),
              ],
            ),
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
}
