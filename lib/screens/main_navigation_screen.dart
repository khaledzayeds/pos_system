// lib/screens/main_navigation_screen.dart
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'products/add_product_screen.dart';
import 'add_purchase_screen.dart';
import 'add_sale_screen.dart';
import 'finance/finance_screen.dart';
import 'sales_screen.dart';
import 'purchases_screen.dart';
import 'products/products_screen.dart';
import 'reports/reports_screen.dart';
import 'settings_screen.dart';
import 'finance/add_receipt_screen.dart';
import 'finance/add_payment_screen.dart';
import 'finance/add_expense_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 2; // ✅ Home في النص (الرئيسية)

  final List<Widget> _screens = [
    const SalesScreen(),        // 0
    const PurchasesScreen(),    // 1
    const HomeScreen(),         // 2 ← الرئيسية (في النص)
    const ProductsScreen(),     // 3
    ReportsScreen(),            // 4
    FinanceScreen(),            // 5
  ];

  final List<String> _titles = [
    'المبيعات',
    'المشتريات',
    'لوحة التحكم',              // ← عنوان Home
    'المنتجات',
    'التقارير',
    'المالية',
  ];

  void _showAddMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.receipt, color: Colors.blue),
                  title: const Text('فاتورة بيع'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddSaleScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shopping_bag, color: Colors.orange),
                  title: const Text('فاتورة شراء'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddPurchaseScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_box, color: Colors.green),
                  title: const Text('إضافة منتج'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddProductScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.arrow_downward, color: Colors.lightGreen),
                  title: const Text('سند قبض'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddReceiptScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.arrow_upward, color: Colors.red),
                  title: const Text('سند صرف'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddPaymentScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.money, color: Colors.purple),
                  title: const Text('إضافة مصروف'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green[700],
        title: Text(_titles[_currentIndex]),
        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            );
          },
        ),
      ),
      drawer: _buildDrawer(context),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green[700],
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sell),
            label: 'المبيعات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'المشتريات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'المنتجات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'التقارير',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'المالية',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMenu,
        backgroundColor: Colors.green[700],
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.green[700],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.store, size: 36, color: Colors.green),
                ),
                SizedBox(height: 12),
                Text(
                  'نظام الفواتير',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Pro Version',
                  style: TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.backup, color: Colors.blue),
            title: const Text('Create Backup'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore, color: Colors.blue),
            title: const Text('Restore Backup'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.settings, color: Colors.grey),
            title: const Text(
              'Settings',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.print, color: Colors.grey),
            title: const Text('Printer'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.teal),
            title: const Text('About the App'),
            onTap: () {
              Navigator.pop(context);
              _showAboutDialog(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.star_rate, color: Colors.amber),
            title: const Text('Rate the App'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
          ListTile(
            leading: const Icon(Icons.share, color: Colors.green),
            title: const Text('Share the App'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip, color: Colors.purple),
            title: const Text('Privacy Policy'),
            onTap: () {
              Navigator.pop(context);
              _comingSoon();
            },
          ),
        ],
      ),
    );
  }

  void _comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('قيد التطوير - Coming Soon')),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نظام الفواتير'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: 1.0.0'),
            SizedBox(height: 8),
            Text('© 2025 All Rights Reserved'),
            SizedBox(height: 8),
            Text(
              'نظام نقاط البيع احترافي',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }
}
