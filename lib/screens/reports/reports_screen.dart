import 'package:flutter/material.dart';




import 'aging_report_screen.dart';
import 'detailed_profit_analysis_screen.dart';
import 'expenses_report_screen.dart';
import 'export_screen.dart';
import 'financial_summary_screen.dart';
import 'profit_dashboard_screen.dart';

import 'purchases_report_screen.dart';
import 'inventory_movement_report_screen.dart';
import '../customer_account_statement_screen.dart';
import '../supplier_account_statement_screen.dart';
import '../users_performance_report_screen.dart';
import 'inventory_report_screen.dart';
import 'sales_report_screen.dart';







// أضف استيراد باقي شاشات التقارير هنا لاحقاً

class ReportsScreen extends StatelessWidget {
  ReportsScreen({Key? key}) : super(key: key);

  final List<Map<String, dynamic>> reports = [
    {
      'title': 'تقرير مالي شامل',
      'icon': Icons.account_balance,
      'color': Colors.teal,
    },

    {
      'title': 'تحليل الربحيه التفصيليه',
      'icon': Icons.analytics,
      'color': Colors.purple,
    },
    {
      'title': 'الربحية والإحصائيات',
      'icon': Icons.bar_chart,
      'color': Colors.amber,
    },
    {
      'title': 'تقرير المبيعات',
      'icon': Icons.point_of_sale,
      'color': Colors.green,
    },
    {
      'title': 'تقرير المشتريات',
      'icon': Icons.shopping_cart,
      'color': Colors.blue,
    },
    {
      'title': 'حركة المخزون',
      'icon': Icons.inventory,
      'color': Colors.orange,
    },
    {
      'title': 'كشف حساب عميل',
      'icon': Icons.person_search,
      'color': Colors.teal,
    },
    {
      'title': 'كشف حساب مورد',
      'icon': Icons.supervisor_account,
      'color': Colors.deepPurple,
    },
    {
      'title': 'أداء المستخدمين',
      'icon': Icons.people,
      'color': Colors.red,
    },
    {
      'title': 'جرد المخزون',
      'icon': Icons.assignment_turned_in,
      'color': Colors.brown,
    },
    {
      'title': 'أعمار الديون',
      'icon': Icons.access_time,
      'color': Colors.indigo,
    },
    {
      'title': 'التصدير لإكسل/PDF',
      'icon': Icons.file_download,
      'color': Colors.blueGrey,
    },
    {
      'title': 'تقرير المصروفات',
      'icon': Icons.money_off,
      'color': Colors.pink,
    },
  ];

  // ربط كل تقرير بصفحته (أضف الصفحات تدريجياً)
  final Map<String, Widget Function()> reportPages = {
    'تقرير مالي شامل': () =>   FinancialSummaryScreen(),
    'تحليل الربحيه التفصيليه' : () => const DetailedProfitAnalysisScreen(),
    'الربحية والإحصائيات': () => const ProfitDashboardScreen(),
    'تقرير المبيعات': () => const SalesReportScreen(),
    'تقرير المشتريات': () => const PurchasesReportScreen(),
    'حركة المخزون': () => const InventoryMovementReportScreen(),
    'كشف حساب عميل': () => const CustomerAccountStatementScreen(),
    'كشف حساب مورد': () => const SupplierAccountStatementScreen(),
    'أداء المستخدمين': () => const UsersPerformanceReportScreen(),
    'جرد المخزون': () => const InventoryReportScreen(),
    'أعمار الديون': () => const AgingReportScreen(),
    'التصدير لإكسل/PDF': () => const ExportScreen(),
    'تقرير المصروفات': () => const ExpensesReportScreen(),


   

    // أضف باقي الصفحات هنا عند إنشائها
  };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 1200
        ? 5
        : width > 900
            ? 4
            : width > 600
                ? 3
                : 2;

    return Scaffold(
      appBar: AppBar(
        title: const Text('جميع التقارير'),
        backgroundColor: Colors.teal,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: GridView.builder(
          itemCount: reports.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 1,
            crossAxisSpacing: 14,
            mainAxisSpacing: 16,
          ),
          itemBuilder: (ctx, i) {
            final rp = reports[i];
            return InkWell(
              onTap: () {
                final pageBuilder = reportPages[rp['title']];
                if (pageBuilder != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => pageBuilder()),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('قريبًا: ${rp['title']}')),
                  );
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor:
                            (rp['color'] as Color).withOpacity(0.18),
                        child: Icon(rp['icon'], color: rp['color'], size: 28),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        rp['title'],
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}