import 'package:flutter/material.dart';
import '../services/backup_service.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';
import 'products/add_product_screen.dart';
import 'add_purchase_screen.dart';
import 'add_sale_screen.dart';
import 'finance/finance_screen.dart';
import 'sales_screen.dart';
import 'purchases_screen.dart';
import 'products/products_screen.dart';
import 'reports/reports_screen.dart';
import 'finance/add_receipt_screen.dart';
import 'finance/add_payment_screen.dart';
import 'finance/add_expense_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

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
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      drawer: _buildDrawer(context),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF2E7D32),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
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
            icon: Icon(Icons.inventory_2),
            label: 'المنتجات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'المالية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report),
            label: 'التقارير',
          ),
        ],
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'المبيعات';
      case 1:
        return 'المشتريات';
      case 2:
        return 'الرئيسية';
      case 3:
        return 'المنتجات';
      case 4:
        return 'المالية';
      default:
        return 'نظام نقاط البيع';
    }
  }

  Widget? _buildFAB(BuildContext context) {
    switch (_currentIndex) {
      case 0:
        return FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddSaleScreen()),
            );
          },
          backgroundColor: const Color(0xFF2E7D32),
          icon: const Icon(Icons.add),
          label: const Text('بيع جديد'),
        );
      case 1:
        return FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const AddPurchaseScreen()),
            );
          },
          backgroundColor: const Color(0xFF2E7D32),
          icon: const Icon(Icons.add),
          label: const Text('شراء جديد'),
        );
      case 3:
        return FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const AddProductScreen()),
            );
          },
          backgroundColor: const Color(0xFF2E7D32),
          icon: const Icon(Icons.add),
          label: const Text('منتج جديد'),
        );
      case 4:
        return FloatingActionButton(
          onPressed: () => _showFinanceOptions(context),
          backgroundColor: const Color(0xFF2E7D32),
          child: const Icon(Icons.add),
        );
      default:
        return null;
    }
  }

  void _showFinanceOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.receipt, color: Color(0xFF2E7D32)),
              title: const Text('قبض نقدية'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const AddReceiptScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.payment, color: Colors.red),
              title: const Text('صرف نقدية'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const AddPaymentScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.money_off, color: Colors.orange),
              title: const Text('إضافة مصروف'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const AddExpenseScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF2E7D32),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                Icon(
                  Icons.store,
                  color: Colors.white,
                  size: 48,
                ),
                SizedBox(height: 8),
                Text(
                  'نظام نقاط البيع',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.assessment),
            title: const Text('التقارير'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ReportsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('الإعدادات'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const SettingsScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup, color: Colors.blue),
            title: const Text('إنشاء نسخة احتياطية'),
            onTap: () {
              Navigator.pop(context);
              _createBackupFromDrawer(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore, color: Colors.orange),
            title: const Text('استعادة من النسخ الداخلية'),
            onTap: () {
              Navigator.pop(context);
              _restoreBackupFromDrawer(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.file_open, color: Colors.purple),
            title: const Text('استعادة من ملف خارجي'),
            subtitle: const Text('اختر ملف النسخة الاحتياطية من الذاكرة'),
            onTap: () {
              Navigator.pop(context);
              _restoreBackupFromFile(context);
            },
          ),
        ],
      ),
    );
  }

  // =============================
  // إنشاء النسخة الاحتياطية
  // =============================
  Future<void> _createBackupFromDrawer(BuildContext context) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('جاري إنشاء النسخة الاحتياطية...'),
            ],
          ),
        ),
      );

      final filePath = await BackupService.createBackup();

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (filePath != null && context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Text('نجح'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تم إنشاء النسخة الاحتياطية بنجاح!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text('مكان الحفظ (داخل التطبيق):'),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    filePath,
                    style:
                        const TextStyle(fontSize: 11, color: Colors.blueGrey),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('حسناً'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await BackupService.shareBackup(filePath);
                },
                child: const Text('مشاركة'),
              ),
            ],
          ),
        );
      } else {
        if (context.mounted) {
          _showErrorDialog(context, 'فشل إنشاء النسخة الاحتياطية');
        }
      }
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      if (context.mounted) {
        _showErrorDialog(context, 'خطأ: $e');
      }
    }
  }

  // =============================
  // استعادة من النسخ الداخلية (مجلد backups)
  // =============================
  Future<void> _restoreBackupFromDrawer(BuildContext context) async {
    try {
      final backupsList = await BackupService.getBackupsListWithDetails();

      if (backupsList.isEmpty) {
        _showErrorDialog(context, 'لا توجد نسخ احتياطية محفوظة داخل التطبيق');
        return;
      }

      final selectedBackup = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('اختر نسخة احتياطية'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: backupsList.length,
              itemBuilder: (context, index) {
                final backup = backupsList[index];
                final date = backup['date'] as DateTime;

                return Card(
                  child: ListTile(
                    leading: Icon(Icons.backup, color: Colors.blue[700]),
                    title: Text(backup['name']),
                    subtitle: Text(
                      '${date.day}/${date.month}/${date.year} - ${date.hour}:${date.minute.toString().padLeft(2, '0')}\n'
                      'الحجم: ${backup['size']} KB',
                    ),
                    onTap: () => Navigator.pop(ctx, backup),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
          ],
        ),
      );

      if (selectedBackup == null || !context.mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange[700]),
              const SizedBox(width: 8),
              const Text('تحذير'),
            ],
          ),
          content: const Text(
            'سيتم استبدال جميع البيانات الحالية بالنسخة الاحتياطية المحددة.\n\n'
            'هل أنت متأكد من المتابعة؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('نعم، استعادة'),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('جاري استعادة البيانات...'),
              const SizedBox(height: 8),
              Text(
                'من فضلك انتظر',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );

      final success = await BackupService.restoreBackup(
        filePath: selectedBackup['path'],
      );

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (success && context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Text('نجح'),
              ],
            ),
            content: const Text(
              'تم استعادة البيانات بنجاح!\n'
              'سيتم إعادة تحميل التطبيق.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      } else if (context.mounted) {
        _showErrorDialog(context, 'فشلت عملية الاستعادة');
      }
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      if (context.mounted) {
        _showErrorDialog(context, 'خطأ: $e');
      }
    }
  }

  // =============================
  // استعادة من ملف خارجي (FilePicker)
  // =============================
  Future<void> _restoreBackupFromFile(BuildContext context) async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange[700]),
              const SizedBox(width: 8),
              const Text('تحذير'),
            ],
          ),
          content: const Text(
            'سيتم استبدال جميع البيانات الحالية ببيانات ملف النسخة الذي ستختاره.\n\n'
            'هل أنت متأكد من المتابعة؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('نعم، استعادة'),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('جاري استعادة البيانات من ملف...'),
              const SizedBox(height: 8),
              Text(
                'من فضلك انتظر',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );

      // بدون filePath → يفتح FilePicker من أي مكان في الجهاز
      final success = await BackupService.restoreBackup();

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (success && context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Text('نجح'),
              ],
            ),
            content: const Text(
              'تم استعادة البيانات من الملف بنجاح!\n'
              'سيتم إعادة تحميل التطبيق.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      } else if (context.mounted) {
        _showErrorDialog(context, 'فشلت عملية الاستعادة أو لم يتم اختيار ملف.');
      }
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      if (context.mounted) {
        _showErrorDialog(context, 'خطأ: $e');
      }
    }
  }

  // =============================
  // رسالة خطأ عامة
  // =============================
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red[700]),
            const SizedBox(width: 8),
            const Text('خطأ'),
          ],
        ),
        content: Text(message),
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
