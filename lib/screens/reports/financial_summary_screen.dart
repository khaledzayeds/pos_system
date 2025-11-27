import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/invoices_provider.dart';
import '../../providers/expenses_provider.dart';

class FinancialSummaryScreen extends StatefulWidget {
  const FinancialSummaryScreen({Key? key}) : super(key: key);

  @override
  State<FinancialSummaryScreen> createState() => _FinancialSummaryScreenState();
}

class _FinancialSummaryScreenState extends State<FinancialSummaryScreen> {
  String _selectedPeriod = 'اليوم';
  final List<String> _periods = ['اليوم', 'هذا الأسبوع', 'هذا الشهر', 'هذا العام', 'الكل'];

  DateTimeRange _getDateRange() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'اليوم':
        return DateTimeRange(
          start: DateTime(now.year, now.month, now.day),
          end: now,
        );
      case 'هذا الأسبوع':
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        return DateTimeRange(
          start: DateTime(weekStart.year, weekStart.month, weekStart.day),
          end: now,
        );
      case 'هذا الشهر':
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: now,
        );
      case 'هذا العام':
        return DateTimeRange(
          start: DateTime(now.year, 1, 1),
          end: now,
        );
      default:
        return DateTimeRange(
          start: DateTime(2020, 1, 1),
          end: now,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoicesProvider = context.watch<InvoicesProvider>();
    final expensesProvider = context.watch<ExpensesProvider>();
    final dateRange = _getDateRange();

    // ------------------- الفلترة حسب الفترة -------------------
    final allInvoices = invoicesProvider.invoices;

    // فواتير البيع فقط (نقدي / آجل / مرتجع) بدون الشراء
    final salesAndReturns = allInvoices.where((inv) {
      if (inv.type.startsWith('شراء')) return false;
      if (!inv.date.isAfter(dateRange.start.subtract(const Duration(days: 1)))) {
        return false;
      }
      if (!inv.date.isBefore(dateRange.end.add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList();

    final salesInvoices = salesAndReturns.where((inv) => inv.type != 'مرتجع').toList();
    final returnInvoices = salesAndReturns.where((inv) => inv.type == 'مرتجع').toList();

    // فواتير الشراء (نقدي / آجل / مرتجع)
    final purchaseInvoices = allInvoices.where((inv) {
      if (!inv.type.startsWith('شراء')) return false;
      if (!inv.date.isAfter(dateRange.start.subtract(const Duration(days: 1)))) {
        return false;
      }
      if (!inv.date.isBefore(dateRange.end.add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList();

    // مصروفات الفترة
    final expenses = expensesProvider.expenses.where((e) {
      if (!e.date.isAfter(dateRange.start.subtract(const Duration(days: 1)))) {
        return false;
      }
      if (!e.date.isBefore(dateRange.end.add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList();

    // ------------------- حساب المبيعات والربح -------------------
    final double grossSales = salesInvoices.fold(0.0, (sum, inv) => sum + inv.total);
    final double salesReturnsTotal = returnInvoices.fold(0.0, (sum, inv) => sum + inv.total);
    final double netSales = grossSales - salesReturnsTotal;

    // تكلفة البضاعة المباعة COGS من الـ InvoiceItem
    double cogs = 0.0;

    for (var inv in salesInvoices) {
      final items = invoicesProvider.getInvoiceItems(inv.id);
      for (var item in items) {
        cogs += item.costPrice * item.quantity;
      }
    }

    // خصم تكلفة المرتجعات (ترجع البضاعة للمخزون)
    for (var inv in returnInvoices) {
      final items = invoicesProvider.getInvoiceItems(inv.id);
      for (var item in items) {
        cogs -= item.costPrice * item.quantity;
      }
    }

    final double grossProfit = netSales - cogs;

    // ------------------- حساب المشتريات -------------------
    final double totalPurchases =
        purchaseInvoices.fold(0.0, (sum, inv) => sum + inv.total);
    final double purchaseReturns =
        purchaseInvoices.where((inv) => inv.type == 'شراء-مرتجع').fold(
              0.0,
              (sum, inv) => sum + inv.total,
            );
    final double netPurchases = totalPurchases - purchaseReturns;

    // ------------------- المصروفات وصافي الربح -------------------
    final double totalExpenses =
        expenses.fold(0.0, (sum, e) => sum + e.amount);

    final double operatingProfit = grossProfit - totalExpenses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقرير المالي الشامل'),
        backgroundColor: Colors.teal[700],
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: DropdownButton<String>(
              value: _selectedPeriod,
              dropdownColor: Colors.teal[700],
              style: const TextStyle(color: Colors.white, fontSize: 14),
              underline: Container(),
              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              items: _periods
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedPeriod = value!;
                });
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // صافي الربح التشغيلي
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal[700]!, Colors.teal[400]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'صافي الربح بعد المصروفات',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${operatingProfit.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'مجمل الربح: ${grossProfit.toStringAsFixed(2)} ج   |   المصروفات: ${totalExpenses.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'ملخص المبيعات والمشتريات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'إجمالي المبيعات',
                    value: '${grossSales.toStringAsFixed(2)} ج',
                    color: Colors.green[600]!,
                    icon: Icons.trending_up,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    title: 'المرتجعات (مبيعات)',
                    value: '${salesReturnsTotal.toStringAsFixed(2)} ج',
                    color: Colors.red[600]!,
                    icon: Icons.assignment_return,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'صافي المبيعات',
                    value: '${netSales.toStringAsFixed(2)} ج',
                    color: Colors.teal[600]!,
                    icon: Icons.attach_money,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    title: 'تكلفة البضاعة المباعة',
                    value: '${cogs.toStringAsFixed(2)} ج',
                    color: Colors.orange[600]!,
                    icon: Icons.shopping_basket,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'المشتريات والمصروفات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'إجمالي المشتريات',
                    value: '${totalPurchases.toStringAsFixed(2)} ج',
                    color: Colors.blue[700]!,
                    icon: Icons.shopping_cart,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    title: 'صافي المشتريات',
                    value: '${netPurchases.toStringAsFixed(2)} ج',
                    color: Colors.indigo[600]!,
                    icon: Icons.shopping_bag,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'إجمالي المصروفات',
                    value: '${totalExpenses.toStringAsFixed(2)} ج',
                    color: Colors.deepOrange[400]!,
                    icon: Icons.money_off,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    title: 'عدد سندات المصروف',
                    value: '${expenses.length}',
                    color: Colors.brown[400]!,
                    icon: Icons.receipt_long,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'إحصائيات سريعة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'عدد فواتير البيع',
                    value: '${salesInvoices.length}',
                    color: Colors.green[700]!,
                    icon: Icons.receipt_long,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    title: 'عدد فواتير الشراء',
                    value: '${purchaseInvoices.length}',
                    color: Colors.blue[700]!,
                    icon: Icons.description,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
