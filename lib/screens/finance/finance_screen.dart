import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/box_provider.dart';
import 'add_receipt_screen.dart';
import 'add_payment_screen.dart';
import 'cashbook_screen.dart';
import 'add_expense_screen.dart';
import 'export_dialog.dart';
import 'finance_reports_screen.dart';
import 'box_screen.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> financeItems = [
      {'title': 'إضافة مصروف', 'icon': Icons.money_off, 'color': Colors.orange, 'screen': const AddExpenseScreen()},
      {'title': 'دفتر الخزينة', 'icon': Icons.receipt_long, 'color': Colors.teal, 'screen': const CashbookScreen()},
      {'title': 'سند صرف', 'icon': Icons.upload, 'color': Colors.red, 'screen': const AddPaymentScreen()},
      {'title': 'سند قبض', 'icon': Icons.download_done, 'color': Colors.lightGreen, 'screen': const AddReceiptScreen()},
      {'title': 'الصندوق', 'icon': Icons.account_balance_wallet, 'color': Colors.green, 'screen': const BoxScreen()},
      {'title': 'التصدير', 'icon': Icons.file_download, 'color': Colors.blueGrey, 'screen': const ExportScreen()},
      {'title': 'الملخص المالي', 'icon': Icons.pie_chart, 'color': Colors.blue, 'screen': const FinanceReportsScreen()},
    ];

    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 1200 ? 5 : width > 900 ? 4 : width > 600 ? 3 : 2;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المالية'),
        backgroundColor: Colors.green,
      ),
      body: Consumer<BoxProvider>(
        builder: (context, boxProvider, _) {
          return Column(
            children: [
              // ✅ شريط رصيد الصندوق
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green[700]!, Colors.green[600]!],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.account_balance_wallet, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'رصيد الصندوق:',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${boxProvider.currentBalance.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // ✅ Grid الكاردات
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: GridView.builder(
                    itemCount: financeItems.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 1,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 16,
                    ),
                    itemBuilder: (ctx, i) {
                      final item = financeItems[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => item['screen'] as Widget),
                        ),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 25,
                                  backgroundColor: (item['color'] as Color).withOpacity(0.18),
                                  child: Icon(item['icon'], color: item['color'], size: 28),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  item['title'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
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
              ),
            ],
          );
        },
      ),
    );
  }
}
