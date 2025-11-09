import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/invoices_provider.dart';

class AgingReportScreen extends StatefulWidget {
  const AgingReportScreen({Key? key}) : super(key: key);

  @override
  State<AgingReportScreen> createState() => _AgingReportScreenState();
}

class _AgingReportScreenState extends State<AgingReportScreen> {
  final String _selectedView = 'المستحقات'; // المستحقات أو الالتزامات

  // حساب عمر الدين
  String _getDebtAge(DateTime invoiceDate) {
    final days = DateTime.now().difference(invoiceDate).inDays;
    if (days <= 30) return '0-30 يوم';
    if (days <= 60) return '31-60 يوم';
    if (days <= 90) return '61-90 يوم';
    return '+90 يوم';
  }

  // حساب لون المرحلة
  Color _getAgeColor(String ageGroup) {
    switch (ageGroup) {
      case '0-30 يوم':
        return Colors.green;
      case '31-60 يوم':
        return Colors.orange;
      case '61-90 يوم':
        return Colors.deepOrange;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersProvider = context.watch<CustomersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();

    // الحصول على العملاء بديون فقط
    var customersWithDebt = customersProvider.customers
        .where((c) => c.balance > 0)
        .toList();

    if (customersWithDebt.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('تقرير أعمار الديون'),
          backgroundColor: Colors.deepOrange[700],
        ),
        body: const Center(
          child: Text(
            'لا توجد ديون مستحقة',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      );
    }

    // تجميع الديون حسب العمر
    Map<String, List<Map<String, dynamic>>> debtsByAge = {
      '0-30 يوم': [],
      '31-60 يوم': [],
      '61-90 يوم': [],
      '+90 يوم': [],
    };

    for (var customer in customersWithDebt) {
      // الحصول على آخر فاتورة للعميل
      var customerInvoices = invoicesProvider.invoices
          .where((inv) => inv.customerId == customer.id && !inv.type.startsWith('شراء'))
          .toList();

      if (customerInvoices.isNotEmpty) {
        customerInvoices.sort((a, b) => b.date.compareTo(a.date));
        final lastInvoice = customerInvoices.first;
        final ageGroup = _getDebtAge(lastInvoice.date);

        debtsByAge[ageGroup]!.add({
          'customerId': customer.id,
          'customerName': customer.name,
          'debt': customer.balance,
          'phone': customer.phone,
          'invoiceDate': lastInvoice.date,
          'invoiceNo': lastInvoice.invoiceNo,
          'days': DateTime.now().difference(lastInvoice.date).inDays,
        });
      }
    }

    // حسابات إجمالية
    double total030 = debtsByAge['0-30 يوم']!.fold(0, (sum, d) => sum + (d['debt'] as double));
    double total3160 = debtsByAge['31-60 يوم']!.fold(0, (sum, d) => sum + (d['debt'] as double));
    double total6190 = debtsByAge['61-90 يوم']!.fold(0, (sum, d) => sum + (d['debt'] as double));
    double totalOver90 = debtsByAge['+90 يوم']!.fold(0, (sum, d) => sum + (d['debt'] as double));
    double totalDebt = total030 + total3160 + total6190 + totalOver90;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير أعمار الديون'),
        backgroundColor: Colors.deepOrange[700],
      ),
      body: Column(
        children: [
          // الإحصائيات
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildStat('0-30 يوم', '${total030.toStringAsFixed(2)} ج', Colors.green),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStat('31-60 يوم', '${total3160.toStringAsFixed(2)} ج', Colors.orange),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildStat('61-90 يوم', '${total6190.toStringAsFixed(2)} ج', Colors.deepOrange),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStat('+90 يوم', '${totalOver90.toStringAsFixed(2)} ج', Colors.red),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.deepOrange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.deepOrange[700]!),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'إجمالي الديون',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepOrange[700]),
                      ),
                      Text(
                        '${totalDebt.toStringAsFixed(2)} ج',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // قائمة الديون حسب العمر
          Expanded(
            child: ListView(
              children: [
                _buildAgeGroup(
                  '0-30 يوم (جديد)',
                  debtsByAge['0-30 يوم'] ?? [],
                  Colors.green,
                  total030,
                ),
                _buildAgeGroup(
                  '31-60 يوم (متأخر)',
                  debtsByAge['31-60 يوم'] ?? [],
                  Colors.orange,
                  total3160,
                ),
                _buildAgeGroup(
                  '61-90 يوم (متأخر جداً)',
                  debtsByAge['61-90 يوم'] ?? [],
                  Colors.deepOrange,
                  total6190,
                ),
                _buildAgeGroup(
                  '+90 يوم (معدوم)',
                  debtsByAge['+90 يوم'] ?? [],
                  Colors.red,
                  totalOver90,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String title, String value, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgeGroup(String title, List<Map<String, dynamic>> debts, Color color, double total) {
    if (debts.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$title - لا توجد ديون',
          style: TextStyle(color: Colors.grey[600]),
        ),
      );
    }

    return ExpansionTile(
      leading: CircleAvatar(backgroundColor: color, child: const Icon(Icons.account_balance_wallet, color: Colors.white)),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      subtitle: Text('${debts.length} عميل - ${total.toStringAsFixed(2)} ج'),
      children: debts.map((debt) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Text(
                debt['customerName'][0].toUpperCase(),
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              debt['customerName'] as String,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'فاتورة #${debt['invoiceNo']} - ${debt['days']} يوم',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${(debt['debt'] as double).toStringAsFixed(2)} ج',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
                ),
                if (debt['phone'] != null)
                  Text(
                    debt['phone'] as String,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
