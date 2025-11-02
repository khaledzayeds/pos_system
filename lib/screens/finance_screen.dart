// lib/screens/finance_screen.dart
import 'package:flutter/material.dart';
import 'record_payment_screen.dart';

class FinanceScreen extends StatelessWidget {
  FinanceScreen({Key? key}) : super(key: key);

  final List<Map<String, dynamic>> financeItems = [
    {
      'title': 'تسجيل دفعة',
      'icon': Icons.payment,
      'color': Colors.teal,
     // 'screen': const RecordPaymentScreen(),
    },
    {
      'title': 'الحسابات',
      'icon': Icons.account_balance,
      'color': Colors.blue,
      'screen': null, // TODO: قريبا
    },
    {
      'title': 'المصاريف',
      'icon': Icons.money_off,
      'color': Colors.red,
      'screen': null, // TODO: قريبا
    },
    {
      'title': 'الشركاء',
      'icon': Icons.people,
      'color': Colors.purple,
      'screen': null, // TODO: قريبا
    },
    {
      'title': 'التدفق النقدي',
      'icon': Icons.trending_down,
      'color': Colors.amber,
      'screen': null, // TODO: قريبا
    },
    {
      'title': 'الديون',
      'icon': Icons.receipt_long,
      'color': Colors.orange,
      'screen': null, // TODO: قريبا
    },
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 1200
        ? 4
        : screenWidth > 900
            ? 3
            : screenWidth > 600
                ? 2
                : 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الماليات'),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 1,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: financeItems.length,
          itemBuilder: (context, index) {
            final item = financeItems[index];
            final screen = item['screen'];

            return GestureDetector(
              onTap: () {
                if (screen != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => screen),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${item['title']} قيد التطوير'),
                      backgroundColor: Colors.grey,
                    ),
                  );
                }
              },
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        (item['color'] as Color).withOpacity(0.3),
                        (item['color'] as Color).withOpacity(0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (item['color'] as Color).withOpacity(0.2),
                        ),
                        child: Icon(
                          item['icon'],
                          size: 40,
                          color: item['color'],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        item['title'],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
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
