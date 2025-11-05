// lib/screens/main_navigation_screen.dart
import 'package:flutter/material.dart';
import 'finance_screen.dart';
import 'sales_screen.dart';
import 'purchases_screen.dart';
import 'products_screen.dart';
import 'reports_screen.dart';

import 'settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const SalesScreen(),
    const PurchasesScreen(),
    const ProductsScreen(),
     ReportsScreen(),
    FinanceScreen(),
  ];

  final List<String> _titles = [
    'المبيعات',
    'المشتريات',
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
                  leading: const Icon(Icons.add_box),
                  title: const Text('Add Product'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.bookmark_added),
                  title: const Text('Add product open balance'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.point_of_sale),
                  title: const Text('New Sale'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.add_shopping_cart),
                  title: const Text('New Purchase'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.group),
                  title: const Text('Add Trader or Wholesale Supplier'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.person_add),
                  title: const Text('Add Customer'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text('Add Expense'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.payment),
                  title: const Text('Pay customer/supplier'),
                  onTap: () => _comingSoon(),
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: const Text('Wholesale Invoice'),
                  onTap: () => _comingSoon(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _comingSoon() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('قيد التطوير - Coming Soon')),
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
          BottomNavigationBarItem(icon: Icon(Icons.sell), label: 'المبيعات'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'المشتريات'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'المنتجات'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'التقارير'),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet), label: 'المالية'),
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
                  'Prosto POS',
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

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prosto POS System'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: 1.0.0'),
            SizedBox(height: 8),
            Text('© 2025 All Rights Reserved'),
            SizedBox(height: 8),
            Text(
              'Pro Point of Sale System for Retail & Wholesale',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
