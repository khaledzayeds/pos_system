// lib/screens/finance_screen.dart
import 'package:flutter/material.dart';

class FinanceScreen extends StatelessWidget {
  FinanceScreen({Key? key}) : super(key: key);

  final List<Map<String, dynamic>> financeItems = [
    {
      'title': 'الحسابات',
      'icon': Icons.account_balance,
      'color': Colors.blue,
    },
    {
      'title': 'المصاريف',
      'icon': Icons.money_off,
      'color': Colors.red,
    },
    {
      'title': 'الشركاء',
      'icon': Icons.people,
      'color': Colors.purple,
    },
    {
      'title': 'التدفق النقدي',
      'icon': Icons.trending_down,
      'color': Colors.amber,
    },
    {
      'title': 'الديون',
      'icon': Icons.receipt_long,
      'color': Colors.orange,
    },
    {
      'title': 'الرصيد',
      'icon': Icons.account_balance_wallet,
      'color': Colors.green,
    },
  ];

  final Map<String, Widget Function()> financePages = {
    'الحسابات': () => const Scaffold(body: Center(child: Text('الحسابات'))),
    'المصاريف': () => const Scaffold(body: Center(child: Text('المصاريف'))),
    'الشركاء': () => const Scaffold(body: Center(child: Text('الشركاء'))),
    'التدفق النقدي': () => const Scaffold(body: Center(child: Text('التدفق النقدي'))),
    'الديون': () => const Scaffold(body: Center(child: Text('الديون'))),
    'الرصيد': () => const Scaffold(body: Center(child: Text('الرصيد'))),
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
        title: const Text('الماليات'),
        backgroundColor: Colors.teal,
      ),
      body: Padding(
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
              onTap: () {
                final pageBuilder = financePages[item['title']];
                if (pageBuilder != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => pageBuilder()),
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
                            (item['color'] as Color).withOpacity(0.18),
                        child: Icon(item['icon'],
                            color: item['color'], size: 28),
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
