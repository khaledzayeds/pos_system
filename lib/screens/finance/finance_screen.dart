// lib/screens/finance/finance_screen.dart
import 'package:flutter/material.dart';
import 'package:prosto_pos/screens/finance/export_dialog.dart';
import 'package:prosto_pos/screens/finance/finance_reports_screen.dart';
import 'package:prosto_pos/screens/reports/export_screen.dart' hide ExportScreen;
import 'add_receipt_screen.dart';
import 'add_payment_screen.dart';
import 'cashbook_screen.dart';
import 'add_expense_screen.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  final List<Map<String, dynamic>> _financeItems = const [
    {
      'title': 'سند قبض',
      'icon': Icons.download_done,
      'color': Colors.green,
      'screen': AddReceiptScreen(),
    },
    {
      'title': 'سند صرف',
      'icon': Icons.upload,
      'color': Colors.red,
      'screen': AddPaymentScreen(),
    },
    {
      'title': 'دفتر الخزينة',
      'icon': Icons.receipt_long,
      'color': Colors.teal,
      'screen': CashbookScreen(),
    },
    {
      'title': 'إضافة مصروف', // ✅ بدل "تقرير المصروفات"
      'icon': Icons.money_off,
      'color': Colors.orange,
      'screen': const AddExpenseScreen(), // الشاشة الأولى
    },
    {
      'title': 'الملخص المالي',
      'icon': Icons.pie_chart,
      'color': Colors.blue,
      'screen': const FinanceReportsScreen(), // شاشة الملخص المالي غير مضافة بعد
    },
    
    {
      'title': 'التصدير',
      'icon': Icons.file_download,
      'color': Colors.blueGrey,
      'screen': const ExportScreen(), // شاشة التصدير غير مضافة بعد
    },
  ];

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
        title: const Text('المالية'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: GridView.builder(
          itemCount: _financeItems.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 1,
            crossAxisSpacing: 14,
            mainAxisSpacing: 16,
          ),
          itemBuilder: (ctx, i) {
            final item = _financeItems[i];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (item['screen'] != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => item['screen'] as Widget),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('قريبًا: ${item['title']}')),
                  );
                }
              },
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
                            (item['color'] as Color).withOpacity(0.18),
                        child:
                            Icon(item['icon'], color: item['color'], size: 28),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['title'],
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
