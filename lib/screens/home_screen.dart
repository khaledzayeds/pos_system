// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/payment.dart';
import '../providers/products_provider.dart';
import '../providers/payments_provider.dart';
import 'products/add_product_screen.dart';
import 'add_purchase_screen.dart';
import 'add_sale_screen.dart';
import 'finance/add_receipt_screen.dart';
import 'finance/add_payment_screen.dart';
import 'finance/add_expense_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

 @override
Widget build(BuildContext context) {
  final productsProvider = context.watch<ProductsProvider>();
  final paymentsProvider = context.watch<PaymentsProvider>();

  final totalProducts = productsProvider.products.length;
  final todayPayments = paymentsProvider.all
      .where((p) => p.date.day == DateTime.now().day &&
                    p.date.month == DateTime.now().month &&
                    p.date.year == DateTime.now().year)
      .toList();
  final todayReceipts = todayPayments
      .where((p) => p.type == Payment.typeReceipt)
      .fold(0.0, (sum, p) => sum + p.amount);
  final todayPayouts = todayPayments
      .where((p) => p.type == Payment.typePayment)
      .fold(0.0, (sum, p) => sum + p.amount);



    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green[700],
        title: const Text('لوحة التحكم'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // === الإحصائيات السريعة ===
            _buildStatisticsRow(
              context,
              todayReceipts,
              todayPayouts,
              totalProducts,
            ),
            const SizedBox(height: 32),

            // === خريطة العمليات ===
            _buildProcessFlow(context),
            const SizedBox(height: 32),

            // === الاختصارات السريعة ===
            _buildQuickActions(context),
          ],
        ),
      ),
    );
  }

  // === بطاقات الإحصائيات ===
  Widget _buildStatisticsRow(
    BuildContext context,
    double receipts,
    double payouts,
    int products,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملخص اليوم',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'القبوضات',
                value: '${receipts.toStringAsFixed(2)} ج',
                icon: Icons.arrow_downward,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: 'الصرفيات',
                value: '${payouts.toStringAsFixed(2)} ج',
                icon: Icons.arrow_upward,
                color: Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: 'المنتجات',
                value: '$products منتج',
                icon: Icons.inventory,
                color: Colors.blue,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // === خريطة تدفق العمليات ===
  Widget _buildProcessFlow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'تدفق العمليات',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
        ),
        const SizedBox(height: 16),

        // === الصف الأول: المشتريات والمنتجات والمبيعات ===
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ProcessBox(
              label: 'المشتريات',
              icon: Icons.shopping_bag,
              color: Colors.orange,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
              ),
            ),
            // سهم يمين
            Expanded(
              child: Container(
                height: 2,
                color: Colors.grey[400],
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
            _ProcessBox(
              label: 'المنتجات',
              icon: Icons.inventory,
              color: Colors.blue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddProductScreen()),
              ),
            ),
            // سهم يسار
            Expanded(
              child: Container(
                height: 2,
                color: Colors.grey[400],
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
            _ProcessBox(
              label: 'المبيعات',
              icon: Icons.shopping_cart,
              color: Colors.green,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddSaleScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // === السطر الثاني: العمليات المالية ===
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ProcessBox(
              label: 'سند قبض',
              icon: Icons.arrow_downward,
              color: Colors.lightGreen,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddReceiptScreen()),
              ),
            ),
            const SizedBox(width: 16),
            _ProcessBox(
              label: 'سند صرف',
              icon: Icons.arrow_upward,
              color: Colors.red,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddPaymentScreen()),
              ),
            ),
            const SizedBox(width: 16),
            _ProcessBox(
              label: 'مصروف',
              icon: Icons.money,
              color: Colors.purple,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

// === الاختصارات السريعة ===
Widget _buildQuickActions(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'الإجراءات السريعة',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.green[700],
            ),
      ),
      const SizedBox(height: 16),
      
      // صف أول
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _MiniActionButton(
            label: 'فاتورة بيع',
            icon: Icons.receipt,
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddSaleScreen()),
            ),
          ),
          _MiniActionButton(
            label: 'فاتورة شراء',
            icon: Icons.shopping_bag,
            color: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
            ),
          ),
          _MiniActionButton(
            label: 'منتج جديد',
            icon: Icons.add_box,
            color: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddProductScreen()),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      
      // صف ثاني
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _MiniActionButton(
            label: 'قبض',
            icon: Icons.arrow_downward,
            color: Colors.lightGreen,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddReceiptScreen()),
            ),
          ),
          _MiniActionButton(
            label: 'صرف',
            icon: Icons.arrow_upward,
            color: Colors.red,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddPaymentScreen()),
            ),
          ),
          _MiniActionButton(
            label: 'مصروف',
            icon: Icons.money,
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
            ),
          ),
        ],
      ),
    ],
  );
}


}

// === بطاقة الإحصائية ===
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// === صندوق العملية في الخريطة ===
class _ProcessBox extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ProcessBox({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}


// === الزر الصغير ===
class _MiniActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MiniActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
