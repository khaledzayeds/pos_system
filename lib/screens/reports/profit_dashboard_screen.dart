import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';

class ProfitDashboardScreen extends StatefulWidget {
  const ProfitDashboardScreen({Key? key}) : super(key: key);

  @override
  State<ProfitDashboardScreen> createState() => _ProfitDashboardScreenState();
}

class _ProfitDashboardScreenState extends State<ProfitDashboardScreen> {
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
    final productsProvider = context.watch<ProductsProvider>();
    final customersProvider = context.watch<CustomersProvider>();
    final suppliersProvider = context.watch<SuppliersProvider>();

    final dateRange = _getDateRange();

    // فلترة فواتير البيع (بدون المرتجعات)
    final salesInvoices = invoicesProvider.invoices.where((inv) {
      return inv.type == 'نقدي' || inv.type == 'آجل' &&
          inv.date.isAfter(dateRange.start.subtract(const Duration(days: 1))) &&
          inv.date.isBefore(dateRange.end.add(const Duration(days: 1)));
    }).toList();

    // فلترة المرتجعات (منفصلة)
    final returnInvoices = invoicesProvider.invoices.where((inv) {
      return inv.type == 'مرتجع' &&
          inv.date.isAfter(dateRange.start.subtract(const Duration(days: 1))) &&
          inv.date.isBefore(dateRange.end.add(const Duration(days: 1)));
    }).toList();

    // فلترة فواتير الشراء
    final purchasesInvoices = invoicesProvider.invoices.where((inv) {
      return inv.type.startsWith('شراء') &&
          inv.date.isAfter(dateRange.start.subtract(const Duration(days: 1))) &&
          inv.date.isBefore(dateRange.end.add(const Duration(days: 1)));
    }).toList();

    // حساب المبيعات (بدون المرتجعات)
    double actualProfit = 0;
    double totalSaleRevenue = 0;
    double totalCost = 0;

    for (var invoice in salesInvoices) {
      final items = invoicesProvider.getInvoiceItems(invoice.id);
      for (var item in items) {
        actualProfit += item.profit;
        totalSaleRevenue += item.amount;
        totalCost += (item.costPrice * item.quantity);
      }
    }

    // خصم المرتجعات من المبيعات
    double returnRevenue = 0;
    double returnProfit = 0;

    for (var invoice in returnInvoices) {
      final items = invoicesProvider.getInvoiceItems(invoice.id);
      for (var item in items) {
        returnRevenue += item.amount;
        returnProfit += item.profit;
      }
    }

    // صافي المبيعات بعد خصم المرتجعات
    final netSaleRevenue = totalSaleRevenue - returnRevenue;
    final netProfit = actualProfit - returnProfit;

    // حساب الحركة المالية الإجمالية
    final totalSales = salesInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
    final totalReturns = returnInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
    final totalPurchases = purchasesInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
    final cashFlow = (totalSales - totalReturns) - totalPurchases;

    // هامش الربح الفعلي
    final profitMargin = netSaleRevenue > 0 ? (netProfit / netSaleRevenue * 100) : 0;

    // إحصائيات إضافية
    final totalProducts = productsProvider.products.length;
    final totalCustomers = customersProvider.customers.length;
    final totalSuppliers = suppliersProvider.suppliers.length;
    final lowStockProducts = productsProvider.products.where((p) => p.isLowStock).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الربحية والإحصائيات'),
        backgroundColor: Colors.amber[700],
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: DropdownButton<String>(
              value: _selectedPeriod,
              dropdownColor: Colors.amber[700],
              style: const TextStyle(color: Colors.white, fontSize: 14),
              underline: Container(),
              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              items: _periods.map((period) {
                return DropdownMenuItem(
                  value: period,
                  child: Text(period),
                );
              }).toList(),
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
            // البطاقة الرئيسية: الربح الفعلي
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber[700]!, Colors.amber[500]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.monetization_on, color: Colors.white, size: 32),
                        const SizedBox(width: 12),
                        Text(
                          'صافي الربح الفعلي - $_selectedPeriod',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${netProfit.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'هامش الربح: ${profitMargin.toStringAsFixed(1)}%',
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // تفاصيل الربحية
            const Text(
              'تفاصيل الربحية',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'إجمالي المبيعات',
                    '${totalSaleRevenue.toStringAsFixed(2)} ج',
                    Colors.green[600]!,
                    Icons.trending_up,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'المرتجعات',
                    '${returnRevenue.toStringAsFixed(2)} ج',
                    Colors.red[600]!,
                    Icons.assignment_return,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'صافي المبيعات',
                    '${netSaleRevenue.toStringAsFixed(2)} ج',
                    Colors.teal[600]!,
                    Icons.attach_money,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'تكلفة البضاعة',
                    '${(totalCost - (returnRevenue - returnProfit)).toStringAsFixed(2)} ج',
                    Colors.orange[600]!,
                    Icons.shopping_basket,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // الحركة المالية الإجمالية
            const Text(
              'الحركة المالية الإجمالية',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildCashFlowRow('إجمالي إيرادات المبيعات', totalSales, Colors.green),
                    const Divider(),
                    _buildCashFlowRow('إجمالي المرتجعات', totalReturns, Colors.red),
                    const Divider(),
                    _buildCashFlowRow('صافي الإيرادات', totalSales - totalReturns, Colors.teal),
                    const Divider(),
                    _buildCashFlowRow('إجمالي مصروفات المشتريات', totalPurchases, Colors.blue),
                    const Divider(),
                    _buildCashFlowRow(
                      'الفرق (حركة نقدية)',
                      cashFlow,
                      cashFlow >= 0 ? Colors.teal : Colors.red,
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // عدد الفواتير
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'فواتير البيع',
                    '${salesInvoices.length}',
                    Colors.teal[600]!,
                    Icons.receipt_long,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'فواتير المرتجعات',
                    '${returnInvoices.length}',
                    Colors.red[600]!,
                    Icons.assignment_return,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildStatCard(
              'فواتير الشراء',
              '${purchasesInvoices.length}',
              Colors.indigo[600]!,
              Icons.shopping_bag,
            ),

            const SizedBox(height: 24),

            // إحصائيات عامة
            const Text(
              'إحصائيات عامة',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildInfoCard(
                    'عدد المنتجات',
                    '$totalProducts',
                    Colors.purple[600]!,
                    Icons.inventory_2,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInfoCard(
                    'منتجات ناقصة',
                    '$lowStockProducts',
                    Colors.orange[600]!,
                    Icons.warning_amber,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildInfoCard(
                    'عدد العملاء',
                    '$totalCustomers',
                    Colors.cyan[600]!,
                    Icons.people,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInfoCard(
                    'عدد الموردين',
                    '$totalSuppliers',
                    Colors.brown[600]!,
                    Icons.local_shipping,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // تحليل الأداء
            const Text(
              'تحليل الأداء',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildPerformanceRow(
                      'متوسط قيمة فاتورة البيع',
                      salesInvoices.isEmpty
                          ? '0.00 ج'
                          : '${(totalSales / salesInvoices.length).toStringAsFixed(2)} ج',
                      Icons.calculate,
                    ),
                    const Divider(),
                    _buildPerformanceRow(
                      'متوسط الربح لكل فاتورة',
                      salesInvoices.isEmpty
                          ? '0.00 ج'
                          : '${(netProfit / salesInvoices.length).toStringAsFixed(2)} ج',
                      Icons.money,
                    ),
                    const Divider(),
                    _buildPerformanceRow(
                      'نسبة المرتجعات',
                      totalSales == 0
                          ? '0%'
                          : '${(totalReturns / totalSales * 100).toStringAsFixed(1)}%',
                      Icons.warning_amber,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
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
          ],
        ),
      ),
    );
  }

  Widget _buildCashFlowRow(String label, double value, Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 16 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '${value.toStringAsFixed(2)} ج',
            style: TextStyle(
              fontSize: isBold ? 18 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.amber[700], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.amber[700],
            ),
          ),
        ],
      ),
    );
  }
}
