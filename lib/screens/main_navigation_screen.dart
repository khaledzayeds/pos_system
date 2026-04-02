// lib/screens/main_navigation_screen.dart
import 'package:flutter/material.dart';
import 'package:meezan/settings/app_drawer.dart';
import 'home_screen.dart';
import 'products/add_product_screen.dart';
import 'purchases/add_purchase_screen.dart';
import 'Sales/add_sale_screen.dart';
import 'finance/finance_screen.dart';
import 'Sales/sales_screen.dart';
import 'purchases/purchases_screen.dart';
import 'products/products_screen.dart';
import 'reports/reports_screen.dart';
import 'finance/add_receipt_screen.dart';
import 'finance/add_payment_screen.dart';
import 'finance/add_expense_screen.dart';
import 'finance/box_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 2;

  final List<Widget> _screens = [
    const SalesScreen(),
    const PurchasesScreen(),
    const HomeScreen(),
    const ProductsScreen(),
    const FinanceScreen(),
    ReportsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: _buildAppBar(),
      drawer: const AppDrawer(),
      body: _screens[_currentIndex],
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _buildFAB(context),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  // ══════════════════════════════════════
  //  APP BAR
  // ══════════════════════════════════════

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF1565C0),
      foregroundColor: Colors.white,
      elevation: 0,
      toolbarHeight: 52,
      title: Row(
        children: [
          // أيقونة الشاشة الحالية
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_getAppBarIcon(), color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            _getAppBarTitle(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
      actions: [
        // زر الإشعارات / تاريخ اليوم — فقط في الهوم
        if (_currentIndex == 2)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _shortDate(),
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ══════════════════════════════════════
  //  BOTTOM NAV
  // ══════════════════════════════════════

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF1565C0),
        unselectedItemColor: Colors.grey[400],
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
        unselectedLabelStyle: const TextStyle(fontSize: 10),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale_outlined),
            activeIcon: Icon(Icons.point_of_sale),
            label: 'المبيعات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'المشتريات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2),
            label: 'المنتجات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet_outlined),
            activeIcon: Icon(Icons.account_balance_wallet),
            label: 'المالية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'التقارير',
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════
  //  FAB
  // ══════════════════════════════════════

  Widget? _buildFAB(BuildContext context) {
    switch (_currentIndex) {
      case 0:
        return FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddSaleScreen()),
          ),
          backgroundColor: Colors.green[700],
          foregroundColor: Colors.white,
          elevation: 4,
          icon: const Icon(Icons.add, size: 20),
          label: const Text('بيع جديد',
              style: TextStyle(fontWeight: FontWeight.bold)),
        );

      case 1:
        return FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
          ),
          backgroundColor: Colors.orange[700],
          foregroundColor: Colors.white,
          elevation: 4,
          icon: const Icon(Icons.add, size: 20),
          label: const Text('شراء جديد',
              style: TextStyle(fontWeight: FontWeight.bold)),
        );

      case 3:
        return FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddProductScreen()),
          ),
          backgroundColor: const Color(0xFF1565C0),
          foregroundColor: Colors.white,
          elevation: 4,
          icon: const Icon(Icons.add, size: 20),
          label: const Text('منتج جديد',
              style: TextStyle(fontWeight: FontWeight.bold)),
        );

      case 4:
        return FloatingActionButton(
          onPressed: () => _showFinanceOptions(context),
          backgroundColor: Colors.teal[700],
          foregroundColor: Colors.white,
          elevation: 4,
          child: const Icon(Icons.add),
        );

      default:
        return null;
    }
  }

  // ══════════════════════════════════════
  //  FINANCE BOTTOM SHEET
  // ══════════════════════════════════════

  void _showFinanceOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            const Text(
              'العمليات المالية',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // الأزرار في grid صغير
            Row(children: [
              _sheetBtn(
                ctx,
                icon: Icons.receipt,
                label: 'قبض نقدية',
                color: Colors.blue,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AddReceiptScreen()),
                  );
                },
              ),
              const SizedBox(width: 10),
              _sheetBtn(
                ctx,
                icon: Icons.payment,
                label: 'صرف نقدية',
                color: Colors.red,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AddPaymentScreen()),
                  );
                },
              ),
              const SizedBox(width: 10),
              _sheetBtn(
                ctx,
                icon: Icons.money_off,
                label: 'إضافة مصروف',
                color: Colors.orange,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AddExpenseScreen()),
                  );
                },
              ),
              const SizedBox(width: 10),
              _sheetBtn(
                ctx,
                icon: Icons.account_balance_wallet,
                label: 'الصندوق',
                color: Colors.teal,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BoxScreen()),
                  );
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _sheetBtn(
    BuildContext ctx, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════
  //  HELPERS
  // ══════════════════════════════════════

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0: return 'المبيعات';
      case 1: return 'المشتريات';
      case 2: return 'الرئيسية';
      case 3: return 'المنتجات';
      case 4: return 'المالية';
      case 5: return 'التقارير';
      default: return 'نظام نقاط البيع';
    }
  }

  IconData _getAppBarIcon() {
    switch (_currentIndex) {
      case 0: return Icons.point_of_sale;
      case 1: return Icons.shopping_cart;
      case 2: return Icons.home;
      case 3: return Icons.inventory_2;
      case 4: return Icons.account_balance_wallet;
      case 5: return Icons.bar_chart;
      default: return Icons.apps;
    }
  }

  String _shortDate() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }
}
