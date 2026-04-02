import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/expenses_provider.dart';
import '../../providers/box_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/partners_provider.dart';
import '../../providers/assets_provider.dart'; // ← جديد
import '../../models/partner.dart';

class FinanceReportsScreen extends StatefulWidget {
  const FinanceReportsScreen({super.key});

  @override
  State<FinanceReportsScreen> createState() => _FinanceReportsScreenState();
}

class _FinanceReportsScreenState extends State<FinanceReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime? _from;
  DateTime? _to;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التبويب المالي'),
        backgroundColor: Colors.teal,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.pie_chart), text: 'الملخص'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'الصندوق'),
            Tab(icon: Icon(Icons.people), text: 'الديون'),
            Tab(icon: Icon(Icons.workspaces_outlined), text: 'توزيع الأرباح'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildDateFilter(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSummaryTab(),
                _buildBoxTab(),
                _buildDebtsTab(),
                _buildProfitDistributionTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── فلتر التاريخ ───
  Widget _buildDateFilter() {
    return Container(
      color: Colors.teal.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        const Icon(Icons.date_range, color: Colors.teal, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _pickDate(true),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.teal.shade300),
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            child: Text(
              _from == null
                  ? 'من تاريخ'
                  : DateFormat('dd/MM/yyyy').format(_from!),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _pickDate(false),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.teal.shade300),
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            child: Text(
              _to == null
                  ? 'إلى تاريخ'
                  : DateFormat('dd/MM/yyyy').format(_to!),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.red, size: 18),
          onPressed: () =>
              setState(() { _from = null; _to = null; }),
          tooltip: 'مسح الفلتر',
        ),
      ]),
    );
  }

  // ─── تبويب 1: الملخص المالي ───
  Widget _buildSummaryTab() {
    return Consumer4<InvoicesProvider, ExpensesProvider,
        BoxProvider, AssetsProvider>( // ← جديد Consumer4
      builder: (context, invoices, expenses, box, assets, _) {

        // ── المبيعات ──
        final salesInvoices = invoices.invoices.where((inv) {
          if (inv.type.startsWith('شراء')) return false;
          return _inRange(inv.date);
        }).toList();

        double totalSales =
            salesInvoices.fold(0.0, (s, inv) => s + inv.total);

        // ── تكلفة البضاعة المباعة ──
        double totalCOGS = 0;
        for (var inv in salesInvoices) {
          final items = invoices.getInvoiceItems(inv.id);
          for (var item in items) {
            totalCOGS += item.costPrice * item.quantity;
          }
        }

        // ── الربح الإجمالي ──
        double grossProfit = totalSales - totalCOGS;

        // ── المصاريف ──
        double totalExpenses = _from == null && _to == null
            ? expenses.getTotalExpenses()
            : expenses
                .getExpensesByDateRange(
                  _from ?? DateTime(2000),
                  _to ?? DateTime(2100),
                )
                .fold(0.0, (s, e) => s + e.amount);

        // ── إهلاك الأصول الثابتة ← جديد ──
        double totalDepreciation = _from == null && _to == null
            ? assets.totalMonthlyDepreciation
            : assets.getTotalDepreciationInRange(
                _from ?? DateTime(2000),
                _to ?? DateTime(2100),
              );

        // ── صافي الربح (بعد المصاريف والإهلاك) ──
        double netProfit = grossProfit - totalExpenses - totalDepreciation;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            _summaryCard('💰 إجمالي المبيعات', totalSales, Colors.blue),
            const SizedBox(height: 12),
            _summaryCard('📦 تكلفة البضاعة المباعة', totalCOGS, Colors.orange),
            const SizedBox(height: 12),
            _summaryCard('📈 إجمالي الربح', grossProfit,
                grossProfit >= 0 ? Colors.green : Colors.red),
            const SizedBox(height: 12),
            _summaryCard('💸 المصاريف', totalExpenses, Colors.red),
            const SizedBox(height: 12),

            // ← جديد: كارت الإهلاك
            _summaryCard('🏗️ إهلاك الأصول الثابتة',
                totalDepreciation, Colors.brown),
            const SizedBox(height: 12),

            // ← ملاحظة الإهلاك لو فيه أصول
            if (assets.assets.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.brown[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.brown.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.info_outline,
                      color: Colors.brown[700], size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${assets.assets.where((a) => !a.isFullyDepreciated).length} أصل نشط'
                      ' | إهلاك شهري: ${assets.totalMonthlyDepreciation.toStringAsFixed(2)} ج',
                      style: TextStyle(
                          fontSize: 11, color: Colors.brown[700]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
            ],

            _summaryCard(
              '🏆 صافي الربح',
              netProfit,
              netProfit >= 0 ? Colors.teal : Colors.red,
              isBig: true,
            ),
          ]),
        );
      },
    );
  }

  // ─── تبويب 2: الصندوق ───
  Widget _buildBoxTab() {
    return Consumer<BoxProvider>(
      builder: (context, box, _) {
        final txns = _from == null && _to == null
            ? box.transactions
            : box.getByDateRange(
                _from ?? DateTime(2000),
                _to ?? DateTime(2100),
              );

        double totalIn = txns
            .where((t) => t.type == 'in')
            .fold(0.0, (s, t) => s + t.amount);
        double totalOut = txns
            .where((t) => t.type == 'out')
            .fold(0.0, (s, t) => s + t.amount);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal.shade700, Colors.teal.shade500],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                const Icon(Icons.account_balance_wallet,
                    color: Colors.white, size: 40),
                const SizedBox(height: 8),
                const Text('رصيد الصندوق الحالي',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text(
                  '${box.currentBalance.toStringAsFixed(2)} ج',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: _summaryCard(
                      '⬇️ إجمالي الوارد', totalIn, Colors.green)),
              const SizedBox(width: 12),
              Expanded(
                  child: _summaryCard(
                      '⬆️ إجمالي الصادر', totalOut, Colors.red)),
            ]),
          ]),
        );
      },
    );
  }

  // ─── تبويب 3: الديون ───
  Widget _buildDebtsTab() {
    return Consumer2<CustomersProvider, SuppliersProvider>(
      builder: (context, customers, suppliers, _) {
        final customersWithDebt =
            customers.customers.where((c) => c.balance > 0).toList();
        double totalCustomerDebt =
            customersWithDebt.fold(0.0, (s, c) => s + c.balance);

        final suppliersWithDebt =
            suppliers.suppliers.where((s) => s.balance > 0).toList();
        double totalSupplierDebt =
            suppliersWithDebt.fold(0.0, (s, sup) => s + sup.balance);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: _summaryCard(
                      '👥 ديون العملاء', totalCustomerDebt, Colors.orange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summaryCard(
                      '🏭 ديون الموردين', totalSupplierDebt, Colors.purple),
                ),
              ]),
              const SizedBox(height: 20),
              if (customersWithDebt.isNotEmpty) ...[
                Text('العملاء المدينون',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.orange.shade700)),
                const SizedBox(height: 8),
                ...customersWithDebt.map((c) => _debtTile(
                    c.name, c.balance, Icons.person, Colors.orange)),
                const SizedBox(height: 20),
              ],
              if (suppliersWithDebt.isNotEmpty) ...[
                Text('الموردون الدائنون',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.purple.shade700)),
                const SizedBox(height: 8),
                ...suppliersWithDebt.map((s) => _debtTile(
                    s.name, s.balance, Icons.business, Colors.purple)),
              ],
              if (customersWithDebt.isEmpty && suppliersWithDebt.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(children: [
                      Icon(Icons.check_circle,
                          size: 64, color: Colors.green.shade300),
                      const SizedBox(height: 16),
                      const Text('لا توجد ديون حالياً 🎉',
                          style: TextStyle(
                              fontSize: 16, color: Colors.grey)),
                    ]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ─── تبويب 4: توزيع الأرباح ───
  Widget _buildProfitDistributionTab() {
    return Consumer3<InvoicesProvider, ExpensesProvider, PartnersProvider>(
      builder: (context, invoicesProvider, expensesProvider,
          partnersProvider, _) {

        // ── المبيعات ──
        final salesInvoices = invoicesProvider.invoices.where((inv) {
          if (inv.type.startsWith('شراء')) return false;
          if (inv.type.contains('مرتجع')) return false;
          return _inRange(inv.date);
        }).toList();

        final netSales =
            salesInvoices.fold(0.0, (s, inv) => s + inv.total);

        // ── COGS ──
        double totalCOGS = 0.0;
        for (var inv in salesInvoices) {
          final items = invoicesProvider.getInvoiceItems(inv.id);
          for (var item in items) {
            totalCOGS += (item.costPrice ?? 0) * item.quantity;
          }
        }

        // ── المصروفات ──
        final totalExpenses = _from == null && _to == null
            ? expensesProvider.getTotalExpenses()
            : expensesProvider
                .getExpensesByDateRange(
                  _from ?? DateTime(2000),
                  _to ?? DateTime(2100),
                )
                .fold(0.0, (s, e) => s + e.amount);

        // ── الإهلاك ← جديد ──
        final assetsProvider = context.read<AssetsProvider>();
        final totalDepreciation = _from == null && _to == null
            ? assetsProvider.totalMonthlyDepreciation
            : assetsProvider.getTotalDepreciationInRange(
                _from ?? DateTime(2000),
                _to ?? DateTime(2100),
              );

        final grossProfit = netSales - totalCOGS;
        final netProfit =
            grossProfit - totalExpenses - totalDepreciation; // ← جديد
        final distribution =
            partnersProvider.calculateDistribution(netProfit);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDistSummaryCard(netSales, totalCOGS, grossProfit,
                  totalExpenses, totalDepreciation, netProfit), // ← جديد
              const SizedBox(height: 14),
              _buildDistributionCard(
                  partnersProvider, distribution, netProfit),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDistSummaryCard(
    double netSales,
    double cogs,
    double gross,
    double expenses,
    double depreciation, // ← جديد
    double net,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.analytics, color: Colors.teal),
              SizedBox(width: 8),
              Text('الملخص المالي',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 14),
            _distRow('صافي المبيعات', netSales,
                Colors.blue.shade700, Icons.trending_up),
            Divider(height: 10, color: Colors.grey.shade200),
            _distRow('تكلفة البضاعة المباعة', cogs,
                Colors.orange.shade700, Icons.inventory_2),
            Divider(height: 10, color: Colors.grey.shade200),
            _distRow(
                'مجمل الربح',
                gross,
                gross >= 0
                    ? Colors.teal.shade700
                    : Colors.red.shade600,
                Icons.calculate),
            Divider(height: 10, color: Colors.grey.shade200),
            _distRow('المصروفات', expenses,
                Colors.red.shade700, Icons.money_off),
            Divider(height: 10, color: Colors.grey.shade200),

            // ← جديد: سطر الإهلاك
            _distRow('إهلاك الأصول الثابتة', depreciation,
                Colors.brown.shade700, Icons.trending_down),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: net >= 0
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: net >= 0
                        ? Colors.green.shade300
                        : Colors.red.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(
                      net >= 0
                          ? Icons.account_balance_wallet
                          : Icons.warning_amber_rounded,
                      color: net >= 0
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                    const SizedBox(width: 8),
                    Text('صافي الربح',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: net >= 0
                                ? Colors.green.shade700
                                : Colors.red.shade700)),
                  ]),
                  Text('${net.toStringAsFixed(2)} ج.م',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: net >= 0
                              ? Colors.green.shade700
                              : Colors.red.shade700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _distRow(
          String label, double amount, Color color, IconData icon) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade700)),
            ]),
            Text('${amount.toStringAsFixed(2)} ج.م',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: color)),
          ],
        ),
      );

  Widget _buildDistributionCard(PartnersProvider provider,
      Map<String, double> distribution, double netProfit) {
    if (provider.partners.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(children: [
              Icon(Icons.people_outline,
                  size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text('لا يوجد شركاء مضافون',
                  style: TextStyle(
                      fontSize: 15, color: Colors.grey.shade500)),
              const SizedBox(height: 6),
              Text('أضف شركاء من الإعدادات ← إعدادات الشركاء',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade400),
                  textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
    }

    if (!provider.isValid) {
      return Card(
        color: Colors.orange.shade50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.orange.shade300),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.warning,
                color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'مجموع نسب الأرباح لا يساوي 100%\nيرجى مراجعة إعدادات الشركاء',
                style: TextStyle(
                    color: Colors.orange.shade800,
                    height: 1.6,
                    fontSize: 13),
              ),
            ),
          ]),
        ),
      );
    }

    final mgmtTotal = provider.partners.fold(
        0.0, (s, p) => s + netProfit * p.managementPercent / 100);
    final remaining = netProfit - mgmtTotal;
    final totalDistributed =
        distribution.values.fold(0.0, (s, v) => s + v);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(children: [
                  Icon(Icons.pie_chart, color: Colors.teal),
                  SizedBox(width: 8),
                  Text('توزيع الأرباح',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
                if (netProfit < 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Text('خسارة',
                        style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(children: [
                Expanded(
                    flex: 3,
                    child: Text('الشريك',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12))),
                Expanded(
                    flex: 2,
                    child: Text('الإدارة',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                        textAlign: TextAlign.center)),
                Expanded(
                    flex: 2,
                    child: Text('الأرباح',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                        textAlign: TextAlign.center)),
                Expanded(
                    flex: 2,
                    child: Text('الإجمالي',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                        textAlign: TextAlign.center)),
              ]),
            ),
            const SizedBox(height: 8),
            ...provider.partners.map((partner) {
              final total = distribution[partner.id] ?? 0.0;
              final mgmt =
                  netProfit * partner.managementPercent / 100;
              final profit =
                  remaining * partner.profitPercent / 100;
              final pct = totalDistributed != 0
                  ? (total / totalDistributed).clamp(0.0, 1.0)
                  : 0.0;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      CircleAvatar(
                        backgroundColor:
                            Colors.teal.withOpacity(0.12),
                        radius: 18,
                        child: Text(
                          partner.name.isNotEmpty
                              ? partner.name[0]
                              : '؟',
                          style: const TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(partner.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)),
                              if (partner.isManager)
                                Text('مدير',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.blue.shade600,
                                        fontWeight:
                                            FontWeight.w600)),
                            ]),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(children: [
                          Text(mgmt.toStringAsFixed(2),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Colors.blue.shade700)),
                          Text(
                              '${partner.managementPercent.toStringAsFixed(0)}%',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500)),
                        ]),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(children: [
                          Text(profit.toStringAsFixed(2),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Colors.teal.shade700)),
                          Text(
                              '${partner.profitPercent.toStringAsFixed(0)}%',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500)),
                        ]),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(children: [
                          Text(
                            total.toStringAsFixed(2),
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: total >= 0
                                    ? Colors.green.shade700
                                    : Colors.red.shade700),
                            textAlign: TextAlign.center,
                          ),
                          Text('ج.م',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 7,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              total >= 0
                                  ? Colors.teal
                                  : Colors.red.shade400,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.bold)),
                    ]),
                  ],
                ),
              );
            }),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(Icons.check_circle_outline,
                      color: Colors.green.shade600, size: 18),
                  const SizedBox(width: 6),
                  const Text('إجمالي الموزع',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                ]),
                Text('${totalDistributed.toStringAsFixed(2)} ج.م',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.green.shade700)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Widgets مساعدة مشتركة ───
  Widget _summaryCard(String title, double value, Color color,
      {bool isBig = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isBig ? 20 : 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: color,
                  fontSize: isBig ? 15 : 13,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            '${value.toStringAsFixed(2)} ج',
            style: TextStyle(
              color: color,
              fontSize: isBig ? 28 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _debtTile(
      String name, double amount, IconData icon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: Text(
          '${amount.toStringAsFixed(2)} ج',
          style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15),
        ),
      ),
    );
  }

  bool _inRange(DateTime date) {
    if (_from != null && date.isBefore(_from!)) return false;
    if (_to != null &&
        date.isAfter(_to!.add(const Duration(days: 1)))) {
      return false;
    }
    return true;
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => isFrom ? _from = picked : _to = picked);
    }
  }
}
