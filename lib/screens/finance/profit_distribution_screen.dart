// lib/screens/finance/profit_distribution_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/partners_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/expenses_provider.dart';

class ProfitDistributionScreen extends StatelessWidget {
  final DateTime? from;
  final DateTime? to;

  const ProfitDistributionScreen({super.key, this.from, this.to});

  bool _inRange(DateTime date) {
    if (from != null && date.isBefore(from!)) return false;
    if (to != null && date.isAfter(to!.add(const Duration(days: 1)))) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<InvoicesProvider, ExpensesProvider, PartnersProvider>(
      builder: (context, invoicesProvider, expensesProvider, partnersProvider, _) {

        // ─── المبيعات الصافية ───
        final salesInvoices = invoicesProvider.invoices
            .where((inv) =>
                inv.type.startsWith('بيع') &&
                !inv.type.contains('مرتجع') &&
                _inRange(inv.date))
            .toList();

        final returnInvoices = invoicesProvider.invoices
            .where((inv) =>
                inv.type.contains('مرتجع') &&
                inv.type.contains('بيع') &&
                _inRange(inv.date))
            .toList();

        final totalSales = salesInvoices.fold(0.0, (s, inv) => s + inv.total);
        final totalReturns = returnInvoices.fold(0.0, (s, inv) => s + inv.total);
        final netSales = totalSales - totalReturns;

        // ─── تكلفة البضاعة COGS ───
        double totalCOGS = 0.0;
        for (var inv in salesInvoices) {
          final items = invoicesProvider.getInvoiceItems(inv.id);
          for (var item in items) {
            totalCOGS += (item.costPrice ?? 0) * item.quantity;
          }
        }

        // ─── المصروفات ───
        final totalExpenses = expensesProvider.expenses
            .where((e) => _inRange(e.date))
            .fold(0.0, (s, e) => s + e.amount);

        final grossProfit = netSales - totalCOGS;
        final netProfit = grossProfit - totalExpenses;
        final distribution = partnersProvider.calculateDistribution(netProfit);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCard(context, netSales, totalCOGS, grossProfit,
                  totalExpenses, netProfit),
              const SizedBox(height: 14),
              _buildDistributionSection(
                  context, partnersProvider, distribution, netProfit),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  // ════════ الملخص المالي ════════
  Widget _buildSummaryCard(BuildContext context, double netSales, double cogs,
      double gross, double expenses, double net) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.analytics, color: Color(0xFF2E7D32)),
              SizedBox(width: 8),
              Text('الملخص المالي',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 14),
            _summaryRow('صافي المبيعات', netSales, Colors.blue.shade700, Icons.trending_up),
            _divider(),
            _summaryRow('تكلفة البضاعة المباعة', cogs, Colors.orange.shade700, Icons.inventory_2),
            _divider(),
            _summaryRow('مجمل الربح', gross,
                gross >= 0 ? Colors.teal.shade700 : Colors.red.shade600, Icons.calculate),
            _divider(),
            _summaryRow('المصروفات', expenses, Colors.red.shade700, Icons.money_off),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: net >= 0 ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: net >= 0 ? Colors.green.shade300 : Colors.red.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(
                      net >= 0 ? Icons.account_balance_wallet : Icons.warning_amber_rounded,
                      color: net >= 0 ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                    const SizedBox(width: 8),
                    Text('صافي الربح',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: net >= 0 ? Colors.green.shade700 : Colors.red.shade700)),
                  ]),
                  Text(
                    '${net.toStringAsFixed(2)} ج.م',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: net >= 0 ? Colors.green.shade700 : Colors.red.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, double amount, Color color, IconData icon) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            ]),
            Text('${amount.toStringAsFixed(2)} ج.م',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13, color: color)),
          ],
        ),
      );

  Widget _divider() => Divider(height: 10, color: Colors.grey.shade200);

  // ════════ توزيع الأرباح ════════
  Widget _buildDistributionSection(BuildContext context,
      PartnersProvider provider, Map<String, double> distribution, double netProfit) {

    if (provider.partners.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(children: [
              Icon(Icons.people_outline, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text('لا يوجد شركاء مضافون',
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade500)),
              const SizedBox(height: 6),
              Text('أضف شركاء من الإعدادات ← إعدادات الشركاء',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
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
            Icon(Icons.warning, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'مجموع نسب الأرباح لا يساوي 100%\nيرجى مراجعة إعدادات الشركاء',
                style: TextStyle(
                    color: Colors.orange.shade800, height: 1.6, fontSize: 13),
              ),
            ),
          ]),
        ),
      );
    }

    final mgmtTotal = provider.partners
        .fold(0.0, (s, p) => s + netProfit * p.managementPercent / 100);
    final remaining = netProfit - mgmtTotal;
    final totalDistributed = distribution.values.fold(0.0, (s, v) => s + v);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── عنوان ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(children: [
                  Icon(Icons.pie_chart, color: Color(0xFF2E7D32)),
                  SizedBox(width: 8),
                  Text('توزيع الأرباح',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
                if (netProfit < 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

            // ── هيدر الجدول ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(children: [
                Expanded(flex: 3,
                    child: Text('الشريك',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 2,
                    child: Text('الإدارة',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center)),
                Expanded(flex: 2,
                    child: Text('الأرباح',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center)),
                Expanded(flex: 2,
                    child: Text('الإجمالي',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center)),
              ]),
            ),
            const SizedBox(height: 8),

            // ── بطاقات الشركاء ──
            ...provider.partners.map((partner) {
              final total = distribution[partner.id] ?? 0.0;
              final mgmt = netProfit * partner.managementPercent / 100;
              final profit = remaining * partner.profitPercent / 100;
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
                        backgroundColor: const Color(0xFF2E7D32).withOpacity(0.12),
                        radius: 18,
                        child: Text(
                          partner.name.isNotEmpty ? partner.name[0] : '؟',
                          style: const TextStyle(
                              color: Color(0xFF2E7D32),
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(partner.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 14)),
                              if (partner.isManager)
                                Text('مدير',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.blue.shade600,
                                        fontWeight: FontWeight.w600)),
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
                          Text('${partner.managementPercent.toStringAsFixed(0)}%',
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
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
                          Text('${partner.profitPercent.toStringAsFixed(0)}%',
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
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
                                  fontSize: 10, color: Colors.grey.shade500)),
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
                                  ? const Color(0xFF2E7D32)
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
                            fontWeight: FontWeight.bold),
                      ),
                    ]),
                  ],
                ),
              );
            }),

            // ── الإجمالي ──
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(Icons.check_circle_outline,
                      color: Colors.green.shade600, size: 18),
                  const SizedBox(width: 6),
                  const Text('إجمالي الموزع',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ]),
                Text(
                  '${totalDistributed.toStringAsFixed(2)} ج.م',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green.shade700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
