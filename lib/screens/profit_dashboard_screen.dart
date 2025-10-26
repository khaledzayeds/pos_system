import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ProfitDashboardScreen extends StatefulWidget {
  const ProfitDashboardScreen({Key? key}) : super(key: key);

  @override
  State<ProfitDashboardScreen> createState() => _ProfitDashboardScreenState();
}

class _ProfitDashboardScreenState extends State<ProfitDashboardScreen> {
  // بيانات تجريبية سنوية شهرية
  final List<Map<String, dynamic>> monthlyData = [
    {'month': 'يناير', 'sales': 12000, 'profit': 2600},
    {'month': 'فبراير', 'sales': 10000, 'profit': 2100},
    {'month': 'مارس', 'sales': 18000, 'profit': 5100},
    {'month': 'ابريل', 'sales': 12400, 'profit': 2300},
    {'month': 'مايو', 'sales': 15900, 'profit': 3600},
    {'month': 'يونيو', 'sales': 11500, 'profit': 1400},
    {'month': 'يوليو', 'sales': 13200, 'profit': 3800},
  ];

  // بيانات أفضل منتج (تجريبية)
  final Map<String, dynamic> topSelling = {
    'name': 'منتج سوبر',
    'sales': 4200,
    'profit': 1800,
  };

  String filterFrom = "";
  String filterTo = "";

  @override
  Widget build(BuildContext context) {
    double totalSales = monthlyData.fold(0.0, (s, e) => s + (e['sales'] ?? 0));
    double totalProfit = monthlyData.fold(0.0, (s, e) => s + (e['profit'] ?? 0));
    double ratio = totalSales > 0 ? totalProfit / totalSales * 100 : 0.0;
    final barGroups = List.generate(
      monthlyData.length,
      (i) => BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
              toY: (monthlyData[i]['sales'] + 0.0), color: Colors.blue, width: 12),
          BarChartRodData(
              toY: (monthlyData[i]['profit'] + 0.0), color: Colors.green, width: 12),
        ],
        barsSpace: 5,
      ),
    );
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الربحية والإحصائيات'),
        backgroundColor: Colors.amber[800],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // الفلاتر أعلى الشاشة
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  SizedBox(
                    width: 135,
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: "من تاريخ...",
                        prefixIcon: Icon(Icons.date_range),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => filterFrom = val,
                    ),
                  ),
                  SizedBox(
                    width: 135,
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: "إلى تاريخ...",
                        prefixIcon: Icon(Icons.date_range),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => filterTo = val,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => setState((){}), // اربطه بالداتا لاحقاً
                    icon: const Icon(Icons.tune, size: 17),
                    label: const Text('تصفية'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // كروت إحصائيات (Responsive صف أو سطرين حسب العرض)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statCard('المبيعات', totalSales.toStringAsFixed(0), Icons.attach_money, Colors.blue),
                  _statCard('الربح', totalProfit.toStringAsFixed(0), Icons.trending_up, Colors.green),
                  _statCard('هامش الربح', '${ratio.toStringAsFixed(1)}%', Icons.percent, Colors.orange),
                  _statCard('عدد العمليات', monthlyData.length.toString(), Icons.receipt_long, Colors.teal),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // رسم بياني مبيعات/أرباح شهري (BarChart)
            Expanded(
              flex: width > 900 ? 7 : 5,
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: BarChart(
                    BarChartData(
                      barGroups: barGroups,
                      groupsSpace: 18,
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 4000,
                            getTitlesWidget: (double value, TitleMeta meta) {
                              return Text(value.toInt().toString(), style: const TextStyle(fontSize: 12));
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (double value, TitleMeta meta) {
                              String label = '';
                              if (value.toInt() >= 0 && value.toInt() < monthlyData.length) {
                                label = monthlyData[value.toInt()]['month'];
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Text(label, style: const TextStyle(fontSize: 12)),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: const FlGridData(show: true, horizontalInterval: 4000),
                    ),
                  ),
                ),
              ),
            ),

            // Top Product (أفضل منتج)
            if (width > 700)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    _topProductCard(topSelling),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('قريبًا: تصدير PDF/Excel'))),
                      icon: const Icon(Icons.file_download),
                      label: const Text('تصدير'),
                    ),
                  ],
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: () => ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('قريبًا: تصدير PDF/Excel'))),
                icon: const Icon(Icons.file_download),
                label: const Text('تصدير'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      margin: const EdgeInsetsDirectional.only(end: 7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 110, height: 68,
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 7),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 1),
            Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
            Text(title, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _topProductCard(Map<String, dynamic> prod) {
    return Card(
      color: Colors.blue[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      child: Padding(
        padding: const EdgeInsets.all(11.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, color: Colors.orange, size: 28),
            const SizedBox(width: 7),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('أفضل منتج: ${prod['name']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text('مبيعات: ${prod['sales']} ج    ربح: ${prod['profit']} ج',
                    style: const TextStyle(fontSize: 13, color: Colors.blueGrey)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
