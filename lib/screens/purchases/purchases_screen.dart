import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../models/invoice.dart';
import '../../../models/payment.dart';
import '../../../models/supplier.dart';
import '../../../providers/invoices_provider.dart';
import '../../../providers/payments_provider.dart';
import '../../../providers/products_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/suppliers_provider.dart';
import '../../../services/receipt_printer_service.dart';

import 'add_purchase_screen.dart';
import 'add_supplier_screen.dart';
import '../return_purchase_screen.dart';

// ── ألوان الثيم الثلجي الأزرق ───────────────────────────
const _kpBg       = Color(0xFFF3F8FB);
const _kpCardBg   = Color(0xFFF8FBFD);
const _kpBorder   = Color(0xFFDCE6EC);
const _kpAccent   = Color(0xFF4A6F8C);
const _kpMuted    = Color(0xFF607985);
const _kpHeaderBg = Color(0xFFEAF3F7);

// ══════════════════════════════════════════════════════════
//  خيارات الكشف المفصل للمورد
// ══════════════════════════════════════════════════════════
class DetailedStatementOptionsP {
  bool allPeriod;
  DateTime? fromDate;
  DateTime? toDate;
  bool includeDeferred;
  bool includeReturns;
  bool includeCash;
  bool includeReceipts;
  bool includePayments;

  DetailedStatementOptionsP({
    this.allPeriod       = true,
    this.fromDate,
    this.toDate,
    this.includeDeferred = true,
    this.includeReturns  = true,
    this.includeCash     = false,
    this.includeReceipts = false,
    this.includePayments = true,
  });
}

// ══════════════════════════════════════════════════════════
class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── فلاتر الفواتير ──────────────────────────────────
  final TextEditingController _invoiceSearchController =
      TextEditingController();
  String _invoiceTypeFilter = 'الكل';

  // ── فلاتر الموردين ──────────────────────────────────
  final TextEditingController _supplierSearchController =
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
    _supplierSearchController.dispose();
    super.dispose();
  }

  // ── Settings helpers ──────────────────────────────────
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

  String _normalize(String t) => t.trim().toLowerCase()
      .replaceAll('أ', 'ا').replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');

  bool _matchBalance(Supplier s) {
    switch (_balanceFilter) {
      case 'له':    return s.balance >  0.009;
      case 'عليه':  return s.balance < -0.009;
      case 'متصفر': return s.balance.abs() < 0.01;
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
        // ── تبويبان رئيسيان ──────────────────────────
        Container(
          color: _kpHeaderBg,
          child: TabBar(
            controller: _tabController,
            labelColor: _kpAccent,
            unselectedLabelColor: _kpMuted,
            indicatorColor: _kpAccent,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: 'الفواتير', icon: Icon(Icons.receipt_long_outlined, size: 18)),
              Tab(text: 'الموردين', icon: Icon(Icons.people_outline, size: 18)),
            ],
          ),
        ),
        // ── زر إضافة فاتورة ──────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AddPurchaseScreen())),
              icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
              label: const Text('إضافة فاتورة شراء جديدة',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kpAccent,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),
        // ── المحتوى ───────────────────────────────────
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildInvoicesTab(),
              _buildSuppliersTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════ تبويب الفواتير ══════════════════
  Widget _buildInvoicesTab() {
    final provider = context.watch<InvoicesProvider>();
    final query    = _normalize(_invoiceSearchController.text);

    final all = provider.invoices
        .where((inv) => inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final filtered = all.where((inv) {
      final typeLabel = inv.type.replaceAll('شراء-', '');
      final matchType = _invoiceTypeFilter == 'الكل' ||
          typeLabel == _invoiceTypeFilter;
      final matchSearch = query.isEmpty ||
          inv.invoiceNo.toString().contains(query) ||
          _normalize(inv.customerName ?? '').contains(query);
      return matchType && matchSearch;
    }).toList();

    return Column(
      children: [
        // بحث
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: TextField(
            controller: _invoiceSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث برقم الفاتورة أو اسم المورد...',
              prefixIcon: const Icon(Icons.search, color: _kpMuted),
              suffixIcon: _invoiceSearchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _invoiceSearchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear, size: 18),
                    ),
              filled:       true,
              fillColor:    Colors.white,
              isDense:      true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kpBorder)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kpBorder)),
            ),
          ),
        ),
        // فلاتر النوع مع عداد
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
                              : all
                                  .where((i) =>
                                      i.type.replaceAll('شراء-', '') == l)
                                  .length,
                          selected: _invoiceTypeFilter == l,
                          color:    _kpAccent,
                          onTap:    () =>
                              setState(() => _invoiceTypeFilter = l),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
        // القائمة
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
                          style: TextStyle(color: _kpMuted, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final inv = filtered[i];
                    return _InvoiceCard(
                      invoiceNo:   inv.invoiceNo,
                      partyName:   inv.customerName ?? '—',
                      date:        DateFormat('yyyy-MM-dd').format(inv.date),
                      total:       inv.total,
                      type:        inv.type.replaceAll('شراء-', ''),
                      accentColor: _kpAccent,
                      onTap:       () => _showPurchaseOptions(inv),
                      notes:       inv.notes,
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════ تبويب الموردين ══════════════════
  Widget _buildSuppliersTab() {
    final provider = context.watch<SuppliersProvider>();
    final query    = _normalize(_supplierSearchController.text);

    final suppliers = List<Supplier>.from(provider.suppliers)
      ..sort((a, b) => a.name.compareTo(b.name));

    final filtered = suppliers.where((s) {
      final matchSearch = query.isEmpty ||
          _normalize(s.name).contains(query) ||
          _normalize(s.phone ?? '').contains(query);
      return matchSearch && _matchBalance(s);
    }).toList();

    return Column(
      children: [
        // زر إضافة مورد
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => const AddSupplierScreen())),
              icon: const Icon(Icons.person_add_outlined, color: Colors.white),
              label: const Text('إضافة مورد جديد',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kpAccent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ),
        // بحث
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: TextField(
            controller: _supplierSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث باسم المورد أو رقم الهاتف...',
              prefixIcon: const Icon(Icons.search, color: _kpMuted),
              suffixIcon: _supplierSearchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _supplierSearchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear, size: 18),
                    ),
              filled:     true,
              fillColor:  Colors.white,
              isDense:    true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kpBorder)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kpBorder)),
            ),
          ),
        ),
        // فلاتر الرصيد
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['الكل', 'له', 'عليه', 'متصفر']
                  .map((l) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _SnowFilterChip(
                          label:    l,
                          selected: _balanceFilter == l,
                          color:    _kpAccent,
                          onTap:    () => setState(() => _balanceFilter = l),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),
        // القائمة
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    suppliers.isEmpty
                        ? 'لا يوجد موردين بعد'
                        : 'لا توجد نتائج',
                    style: const TextStyle(color: _kpMuted, fontSize: 16),
                  ))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _PartyCard(
                    name:       filtered[i].name,
                    phone:      filtered[i].phone,
                    balance:    filtered[i].balance,
                    isSupplier: true,
                    onTap:      () => _showSupplierOptions(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  // ═══════════════════ خيارات الفاتورة ══════════════════
  void _showPurchaseOptions(Invoice inv) {
    showDialog(
      context: context,
      builder: (ctx) => _OptionsDialog(
        title:    'فاتورة رقم ${inv.invoiceNo}',
        subtitle: '${inv.customerName ?? "—"}  •  '
            '${inv.total.toStringAsFixed(2)} ج',
        actions: [
          _DialogAction(
            icon:  Icons.visibility_outlined,
            label: 'تفاصيل',
            onTap: () { Navigator.pop(ctx); _showPurchaseDetails(inv); },
          ),
          _DialogAction(
            icon:  Icons.print_outlined,
            label: 'طباعة',
            onTap: () { Navigator.pop(ctx); _printInvoice(inv); },
          ),
          if (inv.type != 'شراء-مرتجع')
            _DialogAction(
              icon:  Icons.assignment_return_outlined,
              label: 'مرتجع',
              color: Colors.orange,
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(
                    builder: (_) =>
                        ReturnPurchaseScreen(originalInvoice: inv)));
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

  void _showPurchaseDetails(Invoice inv) {
    final items = context.read<InvoicesProvider>().getInvoiceItems(inv.id);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: _kpCardBg,
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
        title: Row(
          children: [
            Expanded(
              child: Text('فاتورة شراء رقم ${inv.invoiceNo}',
                  style: const TextStyle(fontSize: 16)),
            ),
            IconButton(
              tooltip: 'طباعة',
              icon: const Icon(Icons.print, color: _kpAccent),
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
                _InfoRow(label: 'المورد',   value: inv.customerName ?? '—'),
                _InfoRow(label: 'التاريخ',  value: DateFormat('yyyy-MM-dd').format(inv.date)),
                _InfoRow(label: 'النوع',    value: inv.type.replaceAll('شراء-', '')),
                if (inv.notes?.trim().isNotEmpty == true)
                  _InfoRow(label: 'ملاحظات', value: inv.notes!),
                const Divider(height: 20),
                ...items.map((item) => Container(
                      margin:  const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color:        Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border:       Border.all(color: _kpBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName ?? '',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          if (item.description?.trim().isNotEmpty == true)
                            Text(item.description!,
                                style: const TextStyle(color: _kpMuted, fontSize: 12)),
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
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${inv.total.toStringAsFixed(2)} ج',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: _kpAccent)),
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

  Future<void> _printInvoice(Invoice inv) async {
    final items = context.read<InvoicesProvider>().getInvoiceItems(inv.id);
    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('جاري الطباعة...'),
        duration: Duration(seconds: 1),
        backgroundColor: _kpAccent,
      ));
      await ReceiptPrinterService.printProfessionalReceipt(
        printerName:   _printerName(),
        storeName:     _storeName(),
        phone:         _storePhone(),
        address:       _storeAddress(),
        logoPath:      _logoPath(),
        invoiceNumber: inv.invoiceNo.toString(),
        date:          DateFormat('yyyy-MM-dd HH:mm').format(inv.date),
        customerName:  inv.customerName ?? 'مورد',
        cashierName:   _userName(),
        items: items.map((i) => ReceiptItem(
          name:        i.productName ?? '',
          description: i.description,
          quantity:    i.quantity,
          price:       i.price,
          total:       i.amount,
        )).toList(),
        totalAmount:   inv.total,
        discount:      inv.discount ?? 0,
        netAmount:     inv.total,
        paymentMethod: inv.type == 'شراء-نقدي' ? 'cash' : 'deferred',
        paidAmount:    inv.type == 'شراء-نقدي' ? inv.total : 0,
        notes:         inv.notes,
      );
    } catch (e) {
      if (mounted) _showError('خطأ في الطباعة: $e');
    }
  }

  void _confirmDelete(Invoice inv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:   const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف الفاتورة رقم ${inv.invoiceNo}؟\n'
            'سيتم إرجاع المنتجات للمخزون.\n\n⚠️ لا يمكن التراجع!'),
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
    final suppliersP = context.read<SuppliersProvider>();
    final productsP  = context.read<ProductsProvider>();
    final items = invoicesP.getInvoiceItems(inv.id);

    for (final item in items) {
      final p = productsP.getProductById(item.productId);
      if (p != null) {
        final newQty = inv.type == 'شراء-مرتجع'
            ? p.quantity + item.quantity
            : p.quantity - item.quantity;
        await productsP.updateQuantity(p.id, newQty);
      }
    }
    final s = suppliersP.getSupplierById(inv.customerId);
    if (s != null) {
      if (inv.type == 'شراء-آجل')    s.balance -= inv.total;
      if (inv.type == 'شراء-مرتجع') s.balance += inv.total;
      await suppliersP.updateSupplier(s);
    }
    await invoicesP.deleteInvoice(inv.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف الفاتورة'),
            backgroundColor: Colors.green));
    }
  }

  // ═══════════════════ خيارات المورد ════════════════════
  void _showSupplierOptions(Supplier s) {
    showDialog(
      context: context,
      builder: (ctx) => _OptionsDialog(
        title:    s.name,
        subtitle: s.phone?.isNotEmpty == true ? s.phone! : 'لا يوجد هاتف',
        actions: [
          _DialogAction(
            icon:  Icons.account_balance_wallet_outlined,
            label: 'كشف الحساب',
            onTap: () { Navigator.pop(ctx); _showSupplierStatement(s); },
          ),
          _DialogAction(
            icon:  Icons.edit_outlined,
            label: 'تعديل',
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(
                  builder: (_) => AddSupplierScreen(supplier: s)));
            },
          ),
          _DialogAction(
            icon:  Icons.delete_outline,
            label: 'حذف',
            color: Colors.red,
            onTap: () async {
              Navigator.pop(ctx);
              final ok = await context
                  .read<SuppliersProvider>()
                  .deleteSupplier(s.id);
              if (ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حذف المورد')));
              }
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════ كشف حساب المورد ══════════════════
  void _showSupplierStatement(Supplier s) {
    final invoicesP = context.read<InvoicesProvider>();
    final paymentsP = context.read<PaymentsProvider>();

    final invoices = invoicesP.invoices
        .where((inv) =>
            inv.customerId == s.id && inv.type.startsWith('شراء'))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final payments = paymentsP.payments
        .where((p) => p.partyId == s.id && p.partyType == 'supplier')
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: _kpCardBg,
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
        title: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('كشف حساب: ${s.name}',
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(
                    s.phone?.isNotEmpty == true ? s.phone! : '',
                    style: const TextStyle(
                        fontSize: 12,
                        color: _kpMuted,
                        fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
            Tooltip(
              message: 'طباعة مختصر',
              child: IconButton(
                icon: const Icon(Icons.print_outlined, color: _kpAccent),
                onPressed: () {
                  Navigator.pop(ctx);
                  _printStatementSummary(s, invoices, payments);
                },
              ),
            ),
            Tooltip(
              message: 'طباعة مفصل',
              child: IconButton(
                icon: const Icon(Icons.print, color: _kpAccent),
                onPressed: () {
                  Navigator.pop(ctx);
                  _showDetailedStatementOptions(s, invoices, payments);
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
                _BalanceCard(balance: -s.balance, color: _kpAccent, isSupplier: true),
                const SizedBox(height: 14),
                const _SectionTitle(title: 'آخر الفواتير'),
                ...invoices.take(15).map((inv) => _StatementInvoiceRow(
                      inv:   inv,
                      color: _kpAccent,
                    )),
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
                      dense:          true,
                      leading: CircleAvatar(
                        radius: 16,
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
                      title:    Text(p.type == 'receipt' ? 'قبض' : 'صرف',
                          style: const TextStyle(fontSize: 13)),
                      subtitle: Text(DateFormat('yyyy-MM-dd').format(p.date),
                          style: const TextStyle(fontSize: 11)),
                      trailing: Text('${p.amount.toStringAsFixed(2)} ج',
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
              _printStatementSummary(s, invoices, payments);
            },
            icon:  const Icon(Icons.print_outlined, size: 18),
            label: const Text('مختصر'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _showDetailedStatementOptions(s, invoices, payments);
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

  // ── طباعة كشف مختصر ─────────────────────────────────
  Future<void> _printStatementSummary(
    Supplier s,
    List<Invoice> invoices,
    List<Payment> payments,
  ) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('جاري طباعة كشف مختصر...'),
        backgroundColor: _kpAccent,
      ));
      await ReceiptPrinterService.printCustomerStatementReceipt(
        printerName:   _printerName(),
        storeName:     _storeName(),
        logoPath:      _logoPath(),
        customerName:  s.name,
        customerPhone: s.phone ?? '',
        balance:       s.balance,
        date:          DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        invoices:      invoices.take(15).toList(),
        payments:      payments.take(10).toList(),
        isSupplier:    true,
      );
    } catch (e) {
      if (mounted) _showError('خطأ في الطباعة: $e');
    }
  }

  // ── Dialog خيارات الكشف المفصل ──────────────────────
  void _showDetailedStatementOptions(
    Supplier s,
    List<Invoice> allInvoices,
    List<Payment> allPayments,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => _DetailedStatementOptionsDialog(
        onConfirm: (opts) {
          Navigator.pop(ctx);
          _printStatementDetailed(s, allInvoices, allPayments, opts);
        },
      ),
    );
  }

  // ── طباعة كشف مفصل مع فلترة ─────────────────────────
  Future<void> _printStatementDetailed(
    Supplier s,
    List<Invoice> allInvoices,
    List<Payment> allPayments,
    DetailedStatementOptionsP opts,
  ) async {
    try {
      final invoicesP = context.read<InvoicesProvider>();

      double? openingBalance;
      if (!opts.allPeriod && opts.fromDate != null) {
        double ob = 0;
        for (final inv in allInvoices) {
          if (inv.date.isBefore(opts.fromDate!)) {
            if (inv.type == 'شراء-آجل')    ob += inv.total;
            if (inv.type == 'شراء-مرتجع') ob -= inv.total;
          }
        }
        for (final p in allPayments) {
          if (p.date.isBefore(opts.fromDate!)) {
            if (p.type == 'payment') {
              ob += p.amount;
            } else {
              ob -= p.amount;
            }
          }
        }
        openingBalance = ob;
      }

      final filteredInvoices = allInvoices.where((inv) {
        if (!opts.allPeriod && opts.fromDate != null && opts.toDate != null) {
          final end = opts.toDate!.add(const Duration(days: 1));
          if (inv.date.isBefore(opts.fromDate!) || inv.date.isAfter(end)) {
            return false;
          }
        }
        if (inv.type == 'شراء-آجل'    && !opts.includeDeferred) return false;
        if (inv.type == 'شراء-مرتجع'  && !opts.includeReturns)  return false;
        if (inv.type == 'شراء-نقدي'   && !opts.includeCash)     return false;
        return true;
      }).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      final filteredPayments = allPayments.where((p) {
        if (!opts.allPeriod && opts.fromDate != null && opts.toDate != null) {
          final end = opts.toDate!.add(const Duration(days: 1));
          if (p.date.isBefore(opts.fromDate!) || p.date.isAfter(end)) {
            return false;
          }
        }
        if (p.type == 'receipt' && !opts.includeReceipts) return false;
        if (p.type == 'payment' && !opts.includePayments) return false;
        return true;
      }).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      final detailedInvoices = filteredInvoices.map((inv) => {
        'invoice': inv,
        'items':   invoicesP.getInvoiceItems(inv.id),
      }).toList();

      final fromStr = opts.allPeriod || opts.fromDate == null
          ? null
          : DateFormat('yyyy-MM-dd').format(opts.fromDate!);
      final toStr = opts.allPeriod || opts.toDate == null
          ? null
          : DateFormat('yyyy-MM-dd').format(opts.toDate!);

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('جاري طباعة الكشف المفصل...'),
        backgroundColor: _kpAccent,
      ));

      await ReceiptPrinterService.printCustomerStatementDetailed(
        printerName:      _printerName(),
        storeName:        _storeName(),
        logoPath:         _logoPath(),
        customerName:     s.name,
        customerPhone:    s.phone ?? '',
        balance:          s.balance,
        date:             DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
        detailedInvoices: detailedInvoices,
        payments:         filteredPayments,
        openingBalance:   openingBalance,
        fromDate:         fromStr,
        toDate:           toStr,
        isSupplier:       true,
        
        
      );
    } catch (e) {
      if (mounted) _showError('خطأ في طباعة الكشف: $e');
    }
  }
}

// ══════════════════════════════════════════════════════════
//  Dialog خيارات الكشف المفصل
// ══════════════════════════════════════════════════════════
class _DetailedStatementOptionsDialog extends StatefulWidget {
  const _DetailedStatementOptionsDialog({required this.onConfirm});
  final void Function(DetailedStatementOptionsP opts) onConfirm;

  @override
  State<_DetailedStatementOptionsDialog> createState() =>
      _DetailedStatementOptionsDialogState();
}

class _DetailedStatementOptionsDialogState
    extends State<_DetailedStatementOptionsDialog> {
  bool      _allPeriod       = true;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool      _includeDeferred = true;
  bool      _includeReturns  = true;
  bool      _includeCash     = false;
  bool      _includeReceipts = false;
  bool      _includePayments = true;

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context:     context,
      initialDate: DateTime.now(),
      firstDate:   DateTime(2020),
      lastDate:    DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
      } else {
        _toDate   = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: _kpCardBg,
      title: const Text('خيارات الكشف المفصل',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize:        MainAxisSize.min,
          crossAxisAlignment:  CrossAxisAlignment.start,
          children: [
            const Text('الفترة الزمنية',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            RadioListTile<bool>(
              dense:      true,
              value:      true,
              groupValue: _allPeriod,
              title:      const Text('كل الحركات'),
              onChanged:  (_) => setState(() => _allPeriod = true),
              activeColor: _kpAccent,
            ),
            RadioListTile<bool>(
              dense:      true,
              value:      false,
              groupValue: _allPeriod,
              title:      const Text('فترة محددة'),
              onChanged:  (_) => setState(() => _allPeriod = false),
              activeColor: _kpAccent,
            ),
            if (!_allPeriod) ...[
              _DateBtn(
                label:  _fromDate == null
                    ? 'من: اختر تاريخ'
                    : 'من: ${DateFormat('yyyy-MM-dd').format(_fromDate!)}',
                onTap:  () => _pickDate(true),
                accent: _kpAccent,
              ),
              const SizedBox(height: 6),
              _DateBtn(
                label:  _toDate == null
                    ? 'إلى: اختر تاريخ'
                    : 'إلى: ${DateFormat('yyyy-MM-dd').format(_toDate!)}',
                onTap:  () => _pickDate(false),
                accent: _kpAccent,
              ),
            ],
            const Divider(height: 20),
            const Text('أنواع الحركات',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            _CheckRow(label: 'فواتير شراء آجل',      value: _includeDeferred, onChanged: (v) => setState(() => _includeDeferred = v!), accent: _kpAccent),
            _CheckRow(label: 'مرتجعات شراء',         value: _includeReturns,  onChanged: (v) => setState(() => _includeReturns  = v!), accent: _kpAccent),
            _CheckRow(label: 'فواتير شراء نقدي',     value: _includeCash,     onChanged: (v) => setState(() => _includeCash     = v!), accent: _kpAccent),
            _CheckRow(label: 'سندات صرف (للمورد)',   value: _includePayments, onChanged: (v) => setState(() => _includePayments = v!), accent: _kpAccent),
            _CheckRow(label: 'سندات قبض (من المورد)',value: _includeReceipts, onChanged: (v) => setState(() => _includeReceipts = v!), accent: _kpAccent),
          ],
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
                backgroundColor: Colors.orange,
              ));
              return;
            }
            widget.onConfirm(DetailedStatementOptionsP(
              allPeriod:       _allPeriod,
              fromDate:        _fromDate,
              toDate:          _toDate,
              includeDeferred: _includeDeferred,
              includeReturns:  _includeReturns,
              includeCash:     _includeCash,
              includeReceipts: _includeReceipts,
              includePayments: _includePayments,
            ));
          },
          icon:  const Icon(Icons.print, color: Colors.white),
          label: const Text('طباعة', style: TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(backgroundColor: _kpAccent),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ══════════════════════════════════════════════════════════

class _SnowFilterChip extends StatelessWidget {
  const _SnowFilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.count,
  });
  final String label;
  final bool   selected;
  final Color  color;
  final VoidCallback onTap;
  final int?   count;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(.12) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? color : _kpBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color:      selected ? color : _kpMuted,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                fontSize:   13,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? color.withOpacity(.18)
                      : Colors.blueGrey.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize:   11,
                    color:      selected ? color : _kpMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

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
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _kpBorder),
      ),
      color: _kpCardBg,
      child: InkWell(
        onTap: onTap,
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
                        color:      _typeColor,
                        fontWeight: FontWeight.bold,
                        fontSize:   14)),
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
                          color:      _typeColor,
                          fontWeight: FontWeight.bold,
                          fontSize:   14)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color:  _typeColor.withOpacity(.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _typeColor.withOpacity(.25)),
                    ),
                    child: Text(type,
                        style: TextStyle(
                            fontSize:   11,
                            color:      _typeColor,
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
    this.isSupplier = false,
  });
  final String name;
  final double balance;
  final VoidCallback onTap;
  final String? phone;
  final bool isSupplier;

  @override
  Widget build(BuildContext context) {
    final abs   = balance.abs();
    final color = abs < 0.01
        ? Colors.blueGrey.shade300
        : (balance > 0 ? Colors.red.shade400 : Colors.green.shade500);
    final label = abs < 0.01
        ? 'متصفر'
        : isSupplier
            ? (balance > 0 ? 'له علينا' : 'علينا له')
            : (balance > 0 ? 'عليه' : 'له');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _kpBorder),
      ),
      color: _kpCardBg,
      child: InkWell(
        onTap: onTap,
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

class _DialogAction {
  const _DialogAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String   label;
  final VoidCallback onTap;
  final Color?   color;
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: _kpCardBg,
      titlePadding:   const EdgeInsets.fromLTRB(20, 18, 20, 4),
      contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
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
          child:     const Text('إغلاق'),
        ),
      ],
    );
  }
}

class _DateBtn extends StatelessWidget {
  const _DateBtn({required this.label, required this.onTap, required this.accent});
  final String label;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border:       Border.all(color: accent),
          borderRadius: BorderRadius.circular(10),
          color:        accent.withOpacity(.06),
        ),
        child: Row(children: [
          Icon(Icons.calendar_today, size: 16, color: accent),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: accent, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.accent,
  });
  final String label;
  final bool   value;
  final ValueChanged<bool?> onChanged;
  final Color  accent;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      dense:           true,
      value:           value,
      onChanged:       onChanged,
      title:           Text(label, style: const TextStyle(fontSize: 13)),
      activeColor:     accent,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.color,
    this.isSupplier = false,
  });
  final double balance;
  final Color  color;
  final bool   isSupplier;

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
            '${abs < 0.01 ? 0.toStringAsFixed(2) : balance.toStringAsFixed(2)} ج',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize:   18,
                color:      textColor),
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
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Text(title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }
}

class _StatementInvoiceRow extends StatelessWidget {
  const _StatementInvoiceRow({required this.inv, required this.color});
  final Invoice inv;
  final Color   color;

  @override
  Widget build(BuildContext context) {
    final isReturn = inv.type.contains('مرتجع');
    final rowColor = isReturn ? Colors.red.shade400 : Colors.orange.shade600;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense:          true,
      leading: CircleAvatar(
        radius:          16,
        backgroundColor: rowColor.withOpacity(.12),
        child: Text('${inv.invoiceNo}',
            style: TextStyle(
                fontSize: 10, color: rowColor, fontWeight: FontWeight.bold)),
      ),
      title: Text(
          'فاتورة #${inv.invoiceNo}  (${inv.type.replaceAll('شراء-', '')})',
          style: const TextStyle(fontSize: 13)),
      subtitle: Text(DateFormat('yyyy-MM-dd').format(inv.date),
          style: const TextStyle(fontSize: 11)),
      trailing: Text(
        isReturn
            ? '- ${inv.total.toStringAsFixed(2)} ج'
            : '+ ${inv.total.toStringAsFixed(2)} ج',
        style: TextStyle(
            color:      isReturn ? Colors.red : Colors.orange.shade700,
            fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
}
