import 'package:flutter/material.dart';
import 'package:prosto_pos/screens/sales_screen.dart';
import 'package:prosto_pos/screens/purchases_screen.dart';
import 'package:prosto_pos/screens/products_screen.dart';
import 'package:prosto_pos/screens/reports_screen.dart';
import 'package:prosto_pos/screens/finance_screen.dart';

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
    const FinanceScreen(),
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
                ListTile(leading: const Icon(Icons.add_box), title: const Text('Add Product'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.bookmark_added), title: const Text('Add product open balance'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.point_of_sale), title: const Text('New Sale'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.add_shopping_cart), title: const Text('New Purchase'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.group), title: const Text('Add Trader or Wholesale Supplier'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.person_add), title: const Text('Add Customer'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.attach_money), title: const Text('Add Expense'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.payment), title: const Text('Pay customer/supplier'), onTap: () => _comingSoon()),
                ListTile(leading: const Icon(Icons.receipt_long), title: const Text('Wholesale Invoice'), onTap: () => _comingSoon()),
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
      drawer: Drawer(
        child: ListView(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.green[700],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 28, backgroundColor: Colors.white, child: Icon(Icons.person, size: 36)),
                  SizedBox(height: 12),
                  Text('Prosto App', style: TextStyle(color: Colors.white, fontSize: 20)),
                  Text('Pro Version', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ListTile(leading: const Icon(Icons.backup), title: const Text('Create Backup'), onTap: () => _comingSoon()),
            ListTile(leading: const Icon(Icons.restore), title: const Text('Restore Backup'), onTap: () => _comingSoon()),
            const Divider(),
            ListTile(leading: const Icon(Icons.settings), title: const Text('System Settings'), onTap: () => _comingSoon()),
            ListTile(leading: const Icon(Icons.print), title: const Text('Printer'), onTap: () => _comingSoon()),
            const Divider(),
            ListTile(leading: const Icon(Icons.info_outline), title: const Text('About the App'), onTap: () => _comingSoon()),
            ListTile(leading: const Icon(Icons.star_rate), title: const Text('Rate the App'), onTap: () => _comingSoon()),
            ListTile(leading: const Icon(Icons.share), title: const Text('Share the App'), onTap: () => _comingSoon()),
            ListTile(leading: const Icon(Icons.privacy_tip), title: const Text('Privacy Policy'), onTap: () => _comingSoon()),
          ],
        ),
      ),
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
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'المالية'),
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
}
