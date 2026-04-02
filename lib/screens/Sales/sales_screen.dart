import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../models/customer.dart';
import '../../../models/invoice.dart';
import '../../../models/payment.dart';
import '../../../providers/customers_provider.dart';
import '../../../providers/invoices_provider.dart';
import '../../../providers/payments_provider.dart';
import '../../../providers/products_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../services/receipt_printer_service.dart';

import 'add_customer_screen.dart';
import 'add_sale_screen.dart';
import '../return_invoice_screen.dart';

// ── ألوان الثيم الثلجي الأخضر ──────────────────────────
const _kBg       = Color(0xFFF3F8FB);
const _kCardBg   = Color(0xFFF8FBFD);
const _kBorder   = Color(0xFFDCE6EC);
const _kAccent   = Color(0xFF4E8C6B);
const _kMuted    = Color(0xFF607985);
const _kHeaderBg = Color(0xFFEAF3F7);

// ══════════════════════════════════════════════════════════
//  نموذج خيارات الكشف التفصيلي
// ══════════════════════════════════════════════════════════
class DetailedStatementOptions {
  const DetailedStatementOptions({
    this.fromDate,
    this.toDate,
    this.showDeferred = true,
    this.showReturns  = true,
    this.showReceipts = true,
    this.showPayments = true,
    this.showCash     = false,
  });
  final DateTime? fromDate;
  final DateTime? toDate;
  final bool showDeferred, showReturns, showReceipts, showPayments, showCash;
}

// ══════════════════════════════════════════════════════════
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── فلاتر الفواتير ─────────────────────────────────
  final TextEditingController _invoiceSearchController =
      TextEditingController();
  String _invoiceTypeFilter = 'الكل';

  // ── فلاتر العملاء ──────────────────────────────────
  final TextEditingController _customerSearchController =
      TextEditingController();
  String _balanceFilter = 'الكل';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _invoiceSearchController.dispose();
    _customerSearchController.dispose();
    super.dispose();
  }

  // ── Settings ─────────────────────────────────────────
  String _storeName() {
    final v = context.read<SettingsProvider>().companyName.trim();
    return v.isNotEmpty ? v : 'اسم المحل';
  }
  String _storePhone()   => context.read<SettingsProvider>().companyPhone.trim();
  String _storeAddress() => context.read<SettingsProvider>().companyAddress.trim();
  String _printerName() {
    final v = context.read<SettingsProvider>().printerName.trim();
    return v.isNotEmpty ? v : 'Microsoft Print to PDF';
  }
  String? _logoPath() {
    final p = context.read<SettingsProvider>().logoPath?.trim();
    return (p == null || p.isEmpty) ? null : p;
  }
  String _userName() {
    final v = context.read<SettingsProvider>().userName.trim();
    return v.isNotEmpty ? v : 'المستخدم';
  }

  // ── Helpers ───────────────────────────────────────────
  String _normalize(String t) => t.trim().toLowerCase()
      .replaceAll('أ', 'ا').replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');

  bool _matchBalance(Customer c) {
    switch (_balanceFilter) {
      case 'عليه':  return c.balance >  0.009;
      case 'له':    return c.balance < -0.009;
      case 'متصفر': return c.balance.abs() < 0.01;
      default:      return true;
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red,
          duration: const Duration(seconds: 5)));

  // ═══════════════════ BUILD ════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: _kHeaderBg,
          child: TabBar(
            controller: _tabController,
            labelColor: _kAccent,
            unselectedLabelColor: _kMuted,
            indicatorColor: _kAccent,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: 'الفواتير', icon: Icon(Icons.receipt_long_outlined, size: 18)),
              Tab(text: 'العملاء',  icon: Icon(Icons.people_outline, size: 18)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AddSaleScreen())),
              icon: const Icon(Icons.point_of_sale, color: Colors.white),
              label: const Text('إضافة فاتورة بيع جديدة',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kAccent,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildInvoicesTab(),
              _buildCustomersTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════ تبويب الفواتير ══════════════════
  Widget _buildInvoicesTab() {
    final provider = context.watch<InvoicesProvider>();
    final query = _normalize(_invoiceSearchController.text);

    final all = provider.invoices
        .where((inv) => !inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final filtered = all.where((inv) {
      final matchType   = _invoiceTypeFilter == 'الكل' || inv.type == _invoiceTypeFilter;
      final matchSearch = query.isEmpty ||
          inv.invoiceNo.toString().contains(query) ||
          _normalize(inv.customerName ?? '').contains(query);
      return matchType && matchSearch;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: TextField(
            controller: _invoiceSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث برقم الفاتورة أو اسم العميل...',
              prefixIcon: const Icon(Icons.search, color: _kMuted),
              suffixIcon: _invoiceSearchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _invoiceSearchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kBorder)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kBorder)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['الكل', 'نقدي', 'آجل', 'مرتجع']
                  .map((l) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _SnowFilterChip(
                          label: l,
                          count: l == 'الكل'
                              ? all.length
                              : all.where((i) => i.type == l).length,
                          selected: _invoiceTypeFilter == l,
                          color: _kAccent,
                          onTap: () => setState(() => _invoiceTypeFilter = l),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long,
                          size: 70, color: Colors.blueGrey.shade100),
                      const SizedBox(height: 12),
                      const Text('لا توجد فواتير',
                          style: TextStyle(color: _kMuted, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final inv = filtered[i];
                    return _InvoiceCard(
                      invoiceNo:   inv.invoiceNo,
                      partyName:   inv.customerName ?? '—',
                      date:        DateFormat('yyyy-MM-dd').format(inv.date),
                      total:       inv.total,
                      type:        inv.type,
                      accentColor: _kAccent,
                      onTap:       () => _showSaleOptions(inv),
                      notes:       inv.notes,
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════ تبويب العملاء ════════════════════
  Widget _buildCustomersTab() {
    final provider = context.watch<CustomersProvider>();
    final query    = _normalize(_customerSearchController.text);

    final customers = List<Customer>.from(provider.customers)
      ..sort((a, b) => a.name.compareTo(b.name));

    final filtered = customers.where((c) {
      final matchSearch = query.isEmpty ||
          _normalize(c.name).contains(query) ||
          _normalize(c.phone ?? '').contains(query);
      return matchSearch && _matchBalance(c);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AddCustomerScreen())),
              icon: const Icon(Icons.person_add_outlined, color: Colors.white),
              label: const Text('إضافة عميل جديد',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kAccent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: TextField(
            controller: _customerSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث باسم العميل أو رقم الهاتف...',
              prefixIcon: const Icon(Icons.search, color: _kMuted),
              suffixIcon: _customerSearchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _customerSearchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kBorder)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kBorder)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['الكل', 'عليه', 'له', 'متصفر']
                  .map((l) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _SnowFilterChip(
                          label: l,
                          selected: _balanceFilter == l,
                          color: _kAccent,
                          onTap: () => setState(() => _balanceFilter = l),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    customers.isEmpty ? 'لا يوجد عملاء بعد' : 'لا توجد نتائج',
                    style: const TextStyle(color: _kMuted, fontSize: 16),
                  ))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _PartyCard(
                    name:    filtered[i].name,
                    phone:   filtered[i].phone,
                    balance: filtered[i].balance,
                    onTap:   () => _showCustomerOptions(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  // ═══════════════════ خيارات الفاتورة ══════════════════
  void _showSaleOptions(Invoice inv) {
    showDialog(
      context: context,
      builder: (ctx) => _OptionsDialog(
        title:    'فاتورة رقم ${inv.invoiceNo}',
        subtitle: '${inv.customerName ?? "—"}  •  ${inv.total.toStringAsFixed(2)} ج',
        actions: [
          _DialogAction(
            icon:  Icons.visibility_outlined,
            label: 'تفاصيل',
            onTap: () { Navigator.pop(ctx); _showSaleDetails(inv); },
          ),
          _DialogAction(
            icon:  Icons.print_outlined,
            label: 'طباعة',
            onTap: () { Navigator.pop(ctx); _printInvoice(inv); },
          ),
          if (inv.type != 'مرتجع')
            _DialogAction(
              icon:  Icons.assignment_return_outlined,
              label: 'مرتجع',
              color: Colors.orange,
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ReturnInvoiceScreen(originalInvoice: inv)));
              },
            ),
          _DialogAction(
            icon:  Icons.delete_outline,
            label: 'حذف',
            color: Colors.red,
            onTap: () { Navigator.pop(ctx); _confirmDelete(inv); },
          ),
        ],
      ),
    );
  }

  // تفاصيل الفاتورة
  void _showSaleDetails(Invoice inv) {
    final items = context.read<InvoicesProvider>().getInvoiceItems(inv.id);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: _kCardBg,
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
        title: Row(
          children: [
            Expanded(
              child: Text('فاتورة رقم ${inv.invoiceNo}',
                  style: const TextStyle(fontSize: 16)),
            ),
            IconButton(
              tooltip:  'طباعة',
              icon:     const Icon(Icons.print, color: _kAccent),
              onPressed: () { Navigator.pop(ctx); _printInvoice(inv); },
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow(label: 'العميل',   value: inv.customerName ?? '—'),
                _InfoRow(label: 'التاريخ',  value: DateFormat('yyyy-MM-dd').format(inv.date)),
                _InfoRow(label: 'النوع',    value: inv.type),
                if (inv.notes?.trim().isNotEmpty == true)
                  _InfoRow(label: 'ملاحظات', value: inv.notes!),
                const Divider(height: 20),
                ...items.map((item) => Container(
                      margin:  const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color:        Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border:       Border.all(color: _kBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName ?? '',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          if (item.description?.trim().isNotEmpty == true)
                            Text(item.description!,
                                style: const TextStyle(color: _kMuted, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            '${item.quantity} × '
                            '${item.price.toStringAsFixed(2)} = '
                            '${item.amount.toStringAsFixed(2)} ج',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    )),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الإجمالي:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${inv.total.toStringAsFixed(2)} ج',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: _kAccent)),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق')),
        ],
      ),
    );
  }

  // طباعة الفاتورة
  Future<void> _printInvoice(Invoice inv) async {
    final items = context.read<InvoicesProvider>().getInvoiceItems(inv.id);
    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:          Text('جاري الطباعة...'),
        duration:         Duration(seconds: 1),
        backgroundColor:  _kAccent,
      ));
      await ReceiptPrinterService.printProfessionalReceipt(
        printerName:   _printerName(),
        storeName:     _storeName(),
        phone:         _storePhone(),
        address:       _storeAddress(),
        logoPath:      _logoPath(),
        invoiceNumber: inv.invoiceNo.toString(),
        date:          DateFormat('yyyy-MM-dd HH:mm').format(inv.date),
        customerName:  inv.customerName ?? 'عميل',
        cashierName:   _userName(),
        items: items
            .map((i) => ReceiptItem(
                  name:        i.productName ?? '',
                  description: i.description,
                  quantity:    i.quantity,
                  price:       i.price,
                  total:       i.amount,
                ))
            .toList(),
        totalAmount:   inv.total,
        discount:      inv.discount ?? 0,
        netAmount:     inv.total,
        paymentMethod: inv.type == 'نقدي' ? 'cash' : 'deferred',
        paidAmount:    inv.type == 'نقدي' ? inv.total : 0,
        notes:         inv.notes,
      );
    } catch (e) {
      if (mounted) _showError('خطأ في الطباعة: $e');
    }
  }

  // تأكيد الحذف
  void _confirmDelete(Invoice inv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:   const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف الفاتورة رقم ${inv.invoiceNo}؟\n'
            'سيتم استرجاع الكميات للمخزون.\n\n⚠️ لا يمكن التراجع!'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لا')),
          TextButton(
            onPressed: () { Navigator.pop(ctx); _deleteInvoice(inv); },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('نعم، احذف'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteInvoice(Invoice inv) async {
    final invoicesP  = context.read<InvoicesProvider>();
    final customersP = context.read<CustomersProvider>();
    final productsP  = context.read<ProductsProvider>();
    final items = invoicesP.getInvoiceItems(inv.id);

    for (final item in items) {
      final p = productsP.getProductById(item.productId);
      if (p != null) {
        final newQty = inv.type == 'مرتجع'
            ? p.quantity - item.quantity
            : p.quantity + item.quantity;
        await productsP.updateQuantity(p.id, newQty);
      }
    }
    final c = customersP.getCustomerById(inv.customerId);
    if (c != null) {
      if (inv.type == 'آجل')    c.balance -= inv.total;
      if (inv.type == 'مرتجع') c.balance += inv.total;
      await customersP.updateCustomer(c);
    }
    await invoicesP.deleteInvoice(inv.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('✓ تم حذف الفاتورة'),
            backgroundColor: Colors.green));
    }
  }

  // ═══════════════════ خيارات العميل ════════════════════
  void _showCustomerOptions(Customer c) {
    showDialog(
      context: context,
      builder: (ctx) => _OptionsDialog(
        title:    c.name,
        subtitle: c.phone?.isNotEmpty == true ? c.phone! : 'لا يوجد هاتف',
        actions: [
          _DialogAction(
            icon:  Icons.account_balance_wallet_outlined,
            label: 'كشف الحساب',
            onTap: () { Navigator.pop(ctx); _showCustomerStatement(c); },
          ),
          _DialogAction(
            icon:  Icons.edit_outlined,
            label: 'تعديل',
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(
                  builder: (_) => AddCustomerScreen(customer: c)));
            },
          ),
          _DialogAction(
            icon:  Icons.delete_outline,
            label: 'حذف',
            color: Colors.red,
            onTap: () async {
              Navigator.pop(ctx);
              await context.read<CustomersProvider>().deleteCustomer(c.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حذف العميل')));
              }
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════ كشف الحساب (المختصر) ═════════════
  void _showCustomerStatement(Customer c) {
    final invoicesP = context.read<InvoicesProvider>();
    final paymentsP = context.read<PaymentsProvider>();

    final invoices = invoicesP.invoices
        .where((inv) => inv.customerId == c.id && !inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final payments = paymentsP.payments
        .where((p) => p.partyId == c.id && p.partyType == Payment.partyCustomer)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: _kCardBg,
        titlePadding:    const EdgeInsets.fromLTRB(20, 18, 12, 0),
        title: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('كشف حساب: ${c.name}',
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(
                    c.phone?.isNotEmpty == true ? c.phone! : '',
                    style: const TextStyle(
                        fontSize: 12, color: _kMuted,
                        fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
            // زر طباعة مختصر
            Tooltip(
              message: 'طباعة مختصر',
              child: IconButton(
                icon: const Icon(Icons.print_outlined, color: _kAccent),
                onPressed: () {
                  Navigator.pop(ctx);
                  _printStatementSummary(c, invoices, payments);
                },
              ),
            ),
            // زر طباعة مفصل → يفتح dialog الخيارات
            Tooltip(
              message: 'طباعة مفصل',
              child: IconButton(
                icon: const Icon(Icons.print, color: _kAccent),
                onPressed: () {
                  Navigator.pop(ctx);
                  _showDetailedStatementOptions(c);
                },
              ),
            ),
          ],
        ),
        content: SizedBox(
          width:  double.maxFinite,
          height: 460,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BalanceCard(balance: c.balance, color: _kAccent),
                const SizedBox(height: 14),
                const _SectionTitle(title: 'آخر الفواتير'),
                ...invoices.take(15).map((inv) =>
                    _StatementInvoiceRow(inv: inv, color: _kAccent)),
                if (invoices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('لا توجد فواتير',
                        style: TextStyle(color: Colors.grey)),
                  ),
                const Divider(height: 20),
                const _SectionTitle(title: 'آخر المدفوعات'),
                ...payments.take(10).map((p) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: CircleAvatar(
                        radius:          16,
                        backgroundColor: p.type == 'receipt'
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        child: Icon(
                          p.type == 'receipt'
                              ? Icons.call_received
                              : Icons.call_made,
                          size:  14,
                          color: p.type == 'receipt'
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                      title: Text(
                          p.type == 'receipt' ? 'قبض' : 'صرف',
                          style: const TextStyle(fontSize: 13)),
                      subtitle: Text(
                          DateFormat('yyyy-MM-dd').format(p.date),
                          style: const TextStyle(fontSize: 11)),
                      trailing: Text(
                          '${p.amount.toStringAsFixed(2)} ج',
                          style: TextStyle(
                              color: p.type == 'receipt'
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold)),
                    )),
                if (payments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('لا توجد مدفوعات',
                        style: TextStyle(color: Colors.grey)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _printStatementSummary(c, invoices, payments);
            },
            icon:  const Icon(Icons.print_outlined, size: 18),
            label: const Text('مختصر'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _showDetailedStatementOptions(c);
            },
            icon:  const Icon(Icons.print, size: 18),
            label: const Text('مفصل'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  // ── طباعة كشف مختصر ──────────────────────────────────
  Future<void> _printStatementSummary(
    Customer c,
    List<Invoice> invoices,
    List<Payment> payments,
  ) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:         Text('جاري طباعة كشف مختصر...'),
        backgroundColor: _kAccent,
      ));
      await ReceiptPrinterService.printCustomerStatementReceipt(
        printerName:   _printerName(),
        storeName:     _storeName(),
        logoPath:      _logoPath(),
        customerName:  c.name,
        customerPhone: c.phone ?? '',
        balance:       c.balance,
        date:          DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        invoices:      invoices.take(15).toList(),
        payments:      payments.take(10).toList(),
      );
    } catch (e) {
      if (mounted) _showError('خطأ في الطباعة: $e');
    }
  }

  // ── فتح Dialog خيارات الكشف التفصيلي ─────────────────
  void _showDetailedStatementOptions(Customer c) {
    showDialog(
      context: context,
      builder: (ctx) => _DetailedStatementOptionsDialog(
        customer: c,
        onPrint: (opts) {
          Navigator.pop(ctx);
          _printStatementDetailed(c, opts);
        },
      ),
    );
  }

  // ── طباعة كشف مفصل (مع فلترة وخيارات) ───────────────
  Future<void> _printStatementDetailed(
    Customer c,
    DetailedStatementOptions opts,
  ) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:         Text('جاري طباعة كشف مفصل...'),
        backgroundColor: _kAccent,
      ));

      final invoicesProvider = context.read<InvoicesProvider>();
      final paymentsP        = context.read<PaymentsProvider>();

      // كل حركات العميل مرتبة تصاعدياً للحساب
      final allInvoices = invoicesProvider.invoices
          .where((inv) => inv.customerId == c.id && !inv.type.startsWith('شراء'))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      final allPayments = paymentsP.payments
          .where((p) => p.partyId == c.id && p.partyType == Payment.partyCustomer)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      // ── رصيد افتتاحي (فقط إذا اختار فترة محددة) ──
      double? openingBalance;
      if (opts.fromDate != null) {
        double ob = 0;
        for (final inv in allInvoices.where((i) => i.date.isBefore(opts.fromDate!))) {
          if (inv.type == 'آجل')    ob += inv.total;
          if (inv.type == 'مرتجع') ob -= inv.total;
        }
        for (final p in allPayments.where((p) => p.date.isBefore(opts.fromDate!))) {
          if (p.type == 'receipt') {
            ob -= p.amount;
          } else {
            ob += p.amount;
          }
        }
        openingBalance = ob;
      }

      // ── تحديد نطاق الفترة ──
      final fromStart = opts.fromDate != null
          ? DateTime(opts.fromDate!.year, opts.fromDate!.month, opts.fromDate!.day)
          : null;
      final toEnd = opts.toDate != null
          ? DateTime(opts.toDate!.year, opts.toDate!.month, opts.toDate!.day, 23, 59, 59)
          : null;

      bool inRange(DateTime d) {
        if (fromStart != null && d.isBefore(fromStart)) return false;
        if (toEnd     != null && d.isAfter(toEnd))      return false;
        return true;
      }

      // ── فلترة الفواتير ──
      final filteredInvoices = allInvoices.where((inv) {
        if (!inRange(inv.date))                          return false;
        if (inv.type == 'نقدي'   && !opts.showCash)     return false;
        if (inv.type == 'آجل'    && !opts.showDeferred) return false;
        if (inv.type == 'مرتجع' && !opts.showReturns)  return false;
        return true;
      }).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      // ── فلترة المدفوعات ──
      final filteredPayments = allPayments.where((p) {
        if (!inRange(p.date))                             return false;
        if (p.type == 'receipt' && !opts.showReceipts)   return false;
        if (p.type != 'receipt' && !opts.showPayments)   return false;
        return true;
      }).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      final detailedInvoices = filteredInvoices.map((inv) => {
        'invoice': inv,
        'items':   invoicesProvider.getInvoiceItems(inv.id),
      }).toList();

      await ReceiptPrinterService.printCustomerStatementDetailed(
        printerName:      _printerName(),
        storeName:        _storeName(),
        logoPath:         _logoPath(),
        customerName:     c.name,
        customerPhone:    c.phone ?? '',
        balance:          c.balance,
        date:             DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        detailedInvoices: detailedInvoices,
        payments:         filteredPayments,
        openingBalance:   openingBalance,
        fromDate:         opts.fromDate != null
            ? DateFormat('yyyy-MM-dd').format(opts.fromDate!) : null,
        toDate:           opts.toDate != null
            ? DateFormat('yyyy-MM-dd').format(opts.toDate!)   : null,
      );
    } catch (e) {
      if (mounted) _showError('خطأ في الطباعة: $e');
    }
  }
}

// ═════════════════════════════════════════════════════════
//            Dialog خيارات الكشف التفصيلي
// ═════════════════════════════════════════════════════════
class _DetailedStatementOptionsDialog extends StatefulWidget {
  const _DetailedStatementOptionsDialog({
    required this.customer,
    required this.onPrint,
  });
  final Customer customer;
  final void Function(DetailedStatementOptions) onPrint;

  @override
  State<_DetailedStatementOptionsDialog> createState() =>
      _DetailedStatementOptionsDialogState();
}

class _DetailedStatementOptionsDialogState
    extends State<_DetailedStatementOptionsDialog> {
  bool      _allPeriod  = true;
  DateTime? _fromDate;
  DateTime? _toDate;

  bool _showDeferred = true;
  bool _showReturns  = true;
  bool _showReceipts = true;
  bool _showPayments = true;
  bool _showCash     = false;

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: isFrom ? (_fromDate ?? DateTime.now()) : (_toDate ?? DateTime.now()),
      firstDate:   DateTime(2020),
      lastDate:    DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate   = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: _kCardBg,
      titlePadding:    const EdgeInsets.fromLTRB(20, 18, 20, 4),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('خيارات الكشف التفصيلي',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text(widget.customer.name,
              style: const TextStyle(
                  fontSize: 12, color: _kMuted,
                  fontWeight: FontWeight.normal)),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── الفترة الزمنية ───────────────────────
              const _SectionTitle(title: '📅 الفترة الزمنية'),
              RadioListTile<bool>(
                value:        true,
                groupValue:   _allPeriod,
                title:        const Text('كل الحركات', style: TextStyle(fontSize: 13)),
                activeColor:  _kAccent,
                dense:        true,
                contentPadding: EdgeInsets.zero,
                onChanged: (_) => setState(() {
                  _allPeriod = true;
                  _fromDate  = _toDate = null;
                }),
              ),
              RadioListTile<bool>(
                value:        false,
                groupValue:   _allPeriod,
                title:        const Text('فترة محددة', style: TextStyle(fontSize: 13)),
                activeColor:  _kAccent,
                dense:        true,
                contentPadding: EdgeInsets.zero,
                onChanged:    (_) => setState(() => _allPeriod = false),
              ),
              if (!_allPeriod)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(child: _DateBtn(
                        label: 'من',
                        date:  _fromDate,
                        onTap: () => _pickDate(true),
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: _DateBtn(
                        label: 'إلى',
                        date:  _toDate,
                        onTap: () => _pickDate(false),
                      )),
                    ],
                  ),
                ),
              const Divider(height: 16),
              // ── أنواع الحركات ────────────────────────
              const _SectionTitle(title: '📋 أنواع الحركات'),
              _CheckRow(
                label:    'فواتير آجل',
                value:    _showDeferred,
                color:    Colors.orange.shade600,
                onChange: (v) => setState(() => _showDeferred = v),
              ),
              _CheckRow(
                label:    'مرتجعات',
                value:    _showReturns,
                color:    Colors.red.shade400,
                onChange: (v) => setState(() => _showReturns = v),
              ),
              _CheckRow(
                label:    'سندات قبض',
                value:    _showReceipts,
                color:    Colors.green.shade600,
                onChange: (v) => setState(() => _showReceipts = v),
              ),
              _CheckRow(
                label:    'سندات صرف',
                value:    _showPayments,
                color:    Colors.blue.shade400,
                onChange: (v) => setState(() => _showPayments = v),
              ),
              const Divider(height: 12),
              _CheckRow(
                label:    'فواتير نقدي  (للمعلومية — لا تؤثر على الرصيد)',
                value:    _showCash,
                color:    _kMuted,
                onChange: (v) => setState(() => _showCash = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child:     const Text('إلغاء'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            if (!_allPeriod && (_fromDate == null || _toDate == null)) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content:         Text('حدد تاريخ البداية والنهاية'),
                backgroundColor: Colors.red,
              ));
              return;
            }
            widget.onPrint(DetailedStatementOptions(
              fromDate:     _allPeriod ? null : _fromDate,
              toDate:       _allPeriod ? null : _toDate,
              showDeferred: _showDeferred,
              showReturns:  _showReturns,
              showReceipts: _showReceipts,
              showPayments: _showPayments,
              showCash:     _showCash,
            ));
          },
          icon:  const Icon(Icons.print, size: 18, color: Colors.white),
          label: const Text('طباعة', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: _kAccent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════
//                    SHARED WIDGETS
// ═════════════════════════════════════════════════════════

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoiceNo,
    required this.partyName,
    required this.date,
    required this.total,
    required this.type,
    required this.accentColor,
    required this.onTap,
    this.notes,
  });
  final int invoiceNo;
  final String partyName, date, type;
  final double total;
  final Color accentColor;
  final VoidCallback onTap;
  final String? notes;

  Color get _typeColor {
    switch (type) {
      case 'آجل':    return Colors.orange.shade600;
      case 'مرتجع': return Colors.red.shade400;
      default:       return accentColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin:    const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _kBorder),
      ),
      color: _kCardBg,
      child: InkWell(
        onTap:        onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: _typeColor.withOpacity(.12),
                radius: 24,
                child: Text('$invoiceNo',
                    style: TextStyle(
                        color: _typeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(partyName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(date,
                        style: TextStyle(
                            color: Colors.blueGrey.shade400, fontSize: 12)),
                    if (notes?.trim().isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(notes!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.blueGrey.shade300,
                                fontSize: 11)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${total.toStringAsFixed(2)} ج',
                      style: TextStyle(
                          color: _typeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color:        _typeColor.withOpacity(.10),
                      borderRadius: BorderRadius.circular(20),
                      border:       Border.all(color: _typeColor.withOpacity(.25)),
                    ),
                    child: Text(type,
                        style: TextStyle(
                            fontSize: 11,
                            color: _typeColor,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartyCard extends StatelessWidget {
  const _PartyCard({
    required this.name,
    required this.balance,
    required this.onTap,
    this.phone,
  });
  final String name;
  final double balance;
  final VoidCallback onTap;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final abs   = balance.abs();
    final color = abs < 0.01
        ? Colors.blueGrey.shade300
        : (balance > 0 ? Colors.red.shade400 : Colors.green.shade500);
    final label = abs < 0.01
        ? 'متصفر'
        : (balance > 0 ? 'عليه' : 'له');

    return Card(
      margin:    const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _kBorder),
      ),
      color: _kCardBg,
      child: InkWell(
        onTap:        onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(.14),
                radius: 22,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                      color: color, fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    if (phone?.isNotEmpty == true)
                      Text(phone!,
                          style: TextStyle(
                              color: Colors.blueGrey.shade400, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    abs < 0.01 ? '0.00 ج' : '${balance.toStringAsFixed(2)} ج',
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 3),
                  Text(label, style: TextStyle(color: color, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatementInvoiceRow extends StatelessWidget {
  const _StatementInvoiceRow({required this.inv, required this.color});
  final Invoice inv;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(
        radius:          16,
        backgroundColor: color.withOpacity(.10),
        child: Text('${inv.invoiceNo}',
            style: TextStyle(color: color, fontSize: 11,
                fontWeight: FontWeight.bold)),
      ),
      title: Text('فاتورة #${inv.invoiceNo}  (${inv.type})',
          style: const TextStyle(fontSize: 13)),
      subtitle: Text(DateFormat('yyyy-MM-dd').format(inv.date),
          style: const TextStyle(fontSize: 11)),
      trailing: Text(
        inv.type.contains('مرتجع')
            ? '- ${inv.total.toStringAsFixed(2)} ج'
            : '+ ${inv.total.toStringAsFixed(2)} ج',
        style: TextStyle(
          color: inv.type.contains('مرتجع')
              ? Colors.green.shade600
              : Colors.blueGrey.shade700,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ── ويدجت زر التاريخ ─────────────────────────────────────
class _DateBtn extends StatelessWidget {
  const _DateBtn({required this.label, this.date, required this.onTap});
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon:      const Icon(Icons.calendar_today, size: 14),
      label: Text(
        date != null ? DateFormat('yyyy-MM-dd').format(date!) : label,
        style: const TextStyle(fontSize: 12),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _kAccent,
        side:   const BorderSide(color: _kBorder),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape:  RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

// ── صف الـ Checkbox ───────────────────────────────────────
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.color,
    required this.onChange,
  });
  final String label;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value:              value,
      onChanged:          (v) => onChange(v ?? false),
      title:              Text(label, style: TextStyle(fontSize: 13, color: color)),
      activeColor:        color,
      dense:              true,
      contentPadding:     EdgeInsets.zero,
      controlAffinity:    ListTileControlAffinity.leading,
    );
  }
}

// ── ديالوج الخيارات ───────────────────────────────────────
class _DialogAction {
  const _DialogAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
}

class _OptionsDialog extends StatelessWidget {
  const _OptionsDialog({
    required this.title,
    required this.subtitle,
    required this.actions,
  });
  final String title, subtitle;
  final List<_DialogAction> actions;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: _kCardBg,
      titlePadding:    const EdgeInsets.fromLTRB(20, 18, 20, 4),
      contentPadding:  const EdgeInsets.fromLTRB(12, 8, 12, 8),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(
                  fontSize: 13,
                  color: Colors.blueGrey.shade400,
                  fontWeight: FontWeight.normal)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: actions
            .map((a) => ListTile(
                  leading: Icon(a.icon,
                      color: a.color ?? Colors.blueGrey, size: 22),
                  title: Text(a.label,
                      style: TextStyle(
                          color: a.color, fontWeight: FontWeight.w500)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  onTap:  a.onTap,
                  dense:  true,
                ))
            .toList(),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق')),
      ],
    );
  }
}

// ── ويدجتات صغيرة ────────────────────────────────────────
class _SnowFilterChip extends StatelessWidget {
  const _SnowFilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.count,
  });
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color:        selected ? color.withOpacity(.12) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border:       Border.all(color: selected ? color : _kBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: TextStyle(
                  color:      selected ? color : _kMuted,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  fontSize:   13,
                )),
            if (count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color:        selected
                      ? color.withOpacity(.20)
                      : Colors.blueGrey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$count',
                    style: TextStyle(
                        fontSize: 11,
                        color:    selected ? color : _kMuted,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.color});
  final double balance;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final abs       = balance.abs();
    final textColor = abs < 0.01
        ? Colors.grey
        : (balance > 0 ? Colors.red.shade400 : Colors.green.shade600);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        color.withOpacity(.06),
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: color.withOpacity(.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('الرصيد الحالي:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text(
            '${abs < 0.01 ? (0.0).toStringAsFixed(2) : balance.toStringAsFixed(2)} ج',
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 18, color: textColor),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label: ',
                style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13)),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w500, fontSize: 13)),
            ),
          ],
        ),
      );
}
