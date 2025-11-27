import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/invoices_provider.dart';

class DetailedProfitAnalysisScreen extends StatefulWidget {
  const DetailedProfitAnalysisScreen({Key? key}) : super(key: key);

  @override
  State<DetailedProfitAnalysisScreen> createState() =>
      _DetailedProfitAnalysisScreenState();
}

class _DetailedProfitAnalysisScreenState
    extends State<DetailedProfitAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = 'اليوم';
  final List<String> _periods = [
    'اليوم',
    'هذا الأسبوع',
    'هذا الشهر',
    'هذا العام',
    'الكل',
  ];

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
    final dateRange = _getDateRange();

    // كل الفواتير
    final allInvoices = invoicesProvider.invoices;

    // فواتير البيع
    final salesInvoices = allInvoices.where((inv) {
      return inv.type != 'مرتجع' &&
          !inv.type.contains('مرتجع') &&
          !inv.type.contains('شراء') &&
          inv.date
              .isAfter(dateRange.start.subtract(const Duration(days: 1))) &&
          inv.date.isBefore(dateRange.end.add(const Duration(days: 1)));
    }).toList();

    // فواتير المرتجع
    final returnInvoices = allInvoices.where((inv) {
      return inv.type.contains('مرتجع') &&
          !inv.type.contains('شراء') &&
          inv.date
              .isAfter(dateRange.start.subtract(const Duration(days: 1))) &&
          inv.date.isBefore(dateRange.end.add(const Duration(days: 1)));
    }).toList();

    // حساب الأرباح
    Map<String, Map<String, dynamic>> productProfits = {};
    double totalProfit = 0;
    double totalRevenue = 0;
    double totalCost = 0;

    // المبيعات
    for (var invoice in salesInvoices) {
      totalRevenue += invoice.total;
      final items = invoicesProvider.getInvoiceItems(invoice.id);

      if (items.isEmpty) {
        final estProfit = invoice.total * 0.3;
        final estCost = invoice.total * 0.7;
        totalProfit += estProfit;
        totalCost += estCost;
      } else {
        for (var item in items) {
          final costPrice =
              item.costPrice > 0 ? item.costPrice : item.price * 0.7;
          final itemProfit = (item.price - costPrice) * item.quantity;
          final itemCost = costPrice * item.quantity;

          totalProfit += itemProfit;
          totalCost += itemCost;

          if (productProfits.containsKey(item.productId)) {
            productProfits[item.productId]!['quantity'] += item.quantity;
            productProfits[item.productId]!['revenue'] += item.amount;
            productProfits[item.productId]!['cost'] += itemCost;
            productProfits[item.productId]!['profit'] += itemProfit;
          } else {
            productProfits[item.productId] = {
              'name': item.productName ?? 'غير معروف',
              'quantity': item.quantity,
              'revenue': item.amount,
              'cost': itemCost,
              'profit': itemProfit,
            };
          }
        }
      }
    }

    // المرتجعات
    for (var invoice in returnInvoices) {
      totalRevenue -= invoice.total;
      final items = invoicesProvider.getInvoiceItems(invoice.id);
      for (var item in items) {
        final costPrice =
            item.costPrice > 0 ? item.costPrice : item.price * 0.7;
        final itemProfit = (item.price - costPrice) * item.quantity;
        final itemCost = costPrice * item.quantity;

        totalProfit -= itemProfit;
        totalCost -= itemCost;
      }
    }

    final double profitMargin =
    totalRevenue > 0 ? (totalProfit / totalRevenue * 100) : 0.0;

    // لو مفيش Products لكن في مبيعات نضيف صف ملخص
    if (productProfits.isEmpty && totalRevenue > 0) {
      productProfits['summary'] = {
        'name': 'إجمالي المبيعات (بدون تفاصيل منتجات)',
        'quantity': salesInvoices.length,
        'revenue': totalRevenue,
        'cost': totalCost,
        'profit': totalProfit,
      };
    }

    final sortedProducts = productProfits.entries.toList()
      ..sort((a, b) => b.value['profit'].compareTo(a.value['profit']));

    return Scaffold(
      appBar: AppBar(
        title: const Text('تحليل الربحية التفصيلية'),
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'نظرة عامة'),
            Tab(icon: Icon(Icons.list), text: 'التفاصيل'),
            Tab(icon: Icon(Icons.bar_chart), text: 'الرسم البياني'),
            Tab(icon: Icon(Icons.star), text: 'الإحصائيات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(
            totalProfit,
            totalRevenue,
            totalCost,
            profitMargin,
            salesInvoices.length,
          ),
          _buildDetailsTab(sortedProducts),
          _buildChartTab(sortedProducts),
          _buildStatsTab(sortedProducts, totalProfit),
        ],
      ),
    );
  }

  // نظرة عامة
  Widget _buildOverviewTab(
    double profit,
    double revenue,
    double cost,
    double margin,
    int invoiceCount,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal[700]!, Colors.teal[500]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.monetization_on,
                      color: Colors.white, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'صافي الربح الفعلي',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${profit.toStringAsFixed(2)} ج',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'هامش الربح: ${margin.toStringAsFixed(1)}%',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'إجمالي الإيرادات',
                  '${revenue.toStringAsFixed(2)} ج',
                  Colors.green[600]!,
                  Icons.arrow_upward,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'إجمالي التكلفة',
                  '${cost.toStringAsFixed(2)} ج',
                  Colors.orange[600]!,
                  Icons.arrow_downward,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'عدد الفواتير',
                  '$invoiceCount',
                  Colors.blue[600]!,
                  Icons.receipt_long,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'متوسط الربح/فاتورة',
                  invoiceCount > 0
                      ? '${(profit / invoiceCount).toStringAsFixed(2)} ج'
                      : '0.00 ج',
                  Colors.purple[600]!,
                  Icons.analytics,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // تفاصيل المنتجات
  Widget _buildDetailsTab(
      List<MapEntry<String, Map<String, dynamic>>> products) {
    if (products.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'لا توجد مبيعات في هذه الفترة',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index].value;
        final double revenue = product['revenue'] as double;
        final double profit = product['profit'] as double;
        final double cost = product['cost'] as double;
        final int quantity = product['quantity'] as int;
        final String name = product['name'] as String;

        final profitMargin = revenue > 0 ? (profit / revenue * 100) : 0.0;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.teal[100],
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: Colors.teal[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '${profit.toStringAsFixed(2)} ج',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: profit >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailItem(
                        'الكمية',
                        '$quantity',
                        Icons.inventory,
                      ),
                    ),
                    Expanded(
                      child: _buildDetailItem(
                        'الإيرادات',
                        '${revenue.toStringAsFixed(2)} ج',
                        Icons.attach_money,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailItem(
                        'التكلفة',
                        '${cost.toStringAsFixed(2)} ج',
                        Icons.money_off,
                      ),
                    ),
                    Expanded(
                      child: _buildDetailItem(
                        'هامش الربح',
                        '${profitMargin.toStringAsFixed(1)}%',
                        Icons.percent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // الرسم البياني
  Widget _buildChartTab(
      List<MapEntry<String, Map<String, dynamic>>> products) {
    if (products.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد بيانات لعرض الرسم البياني',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    final topProducts = products.take(10).toList();
    final double maxProfit =
        topProducts.isNotEmpty ? topProducts.first.value['profit'] as double : 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'أعلى 10 منتجات ربحاً',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          ...topProducts.map((entry) {
            final product = entry.value;
            final String name = product['name'] as String;
            final double profit = product['profit'] as double;
            final percentage = maxProfit > 0 ? (profit / maxProfit) : 0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${profit.toStringAsFixed(2)} ج',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: percentage.toDouble(),
                      minHeight: 20,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.teal[600]!,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // إحصائيات عامة
  Widget _buildStatsTab(
      List<MapEntry<String, Map<String, dynamic>>> products,
      double totalProfit) {
    if (products.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد إحصائيات متاحة',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    final bestProduct = products.first.value;
    final worstProduct = products.last.value;

    double avgMargin = 0;
    for (var entry in products) {
      final data = entry.value;
      final double revenue = data['revenue'] as double;
      final double profit = data['profit'] as double;
      final margin = revenue > 0 ? (profit / revenue * 100) : 0.0;
      avgMargin += margin;
    }
    avgMargin = products.isNotEmpty ? avgMargin / products.length : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'أفضل أداء',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 12),
          _buildStatProductCard(
            bestProduct['name'] as String,
            bestProduct['profit'] as double,
            bestProduct['quantity'] as int,
            Colors.green[600]!,
            Icons.trending_up,
          ),
          const SizedBox(height: 24),
          const Text(
            'أقل أداء',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 12),
          _buildStatProductCard(
            worstProduct['name'] as String,
            worstProduct['profit'] as double,
            worstProduct['quantity'] as int,
            Colors.red[600]!,
            Icons.trending_down,
          ),
          const SizedBox(height: 24),
          const Text(
            'متوسطات',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildAvgRow(
                    'متوسط هامش الربح',
                    '${avgMargin.toStringAsFixed(1)}%',
                  ),
                  const Divider(),
                  _buildAvgRow(
                    'متوسط الربح للمنتج',
                    '${(totalProfit / products.length).toStringAsFixed(2)} ج',
                  ),
                  const Divider(),
                  _buildAvgRow(
                    'عدد المنتجات المباعة',
                    '${products.length}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widgets مساعدة
  Widget _buildStatCard(
      String title, String value, Color color, IconData icon) {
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
              style: const TextStyle(color: Colors.white, fontSize: 13),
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

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildStatProductCard(
      String name, double profit, int quantity, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الكمية: $quantity',
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Text(
              '${profit.toStringAsFixed(2)} ج',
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

  Widget _buildAvgRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.teal[700],
            ),
          ),
        ],
      ),
    );
  }
}
