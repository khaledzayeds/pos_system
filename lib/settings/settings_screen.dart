// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import '../providers/products_provider.dart';
import '../providers/customers_provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/box_provider.dart';
import '../providers/expenses_provider.dart';
import '../services/backup_service.dart';
import 'company_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  // دالة عامة لمسح أي Box عادي (مش typed من HiveService كموديل)
  Future<void> _clearBox(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        await Hive.box(boxName).clear();
      } else {
        final box = await Hive.openBox(boxName);
        await box.clear();
      }
      debugPrint('Box $boxName cleared');
    } catch (e) {
      debugPrint('Error clearing box $boxName: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: Colors.grey[800],
      ),
      body: ListView(
        children: [
          _buildSectionHeader('إعدادات الشركة'),
          _buildSettingItem(
            icon: Icons.business,
            title: 'بيانات الشركة',
            subtitle: 'الاسم، العنوان، الشعار',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CompanySettingsScreen()),
            ),
          ),
          const Divider(height: 32),

          _buildSectionHeader('النسخ الاحتياطي'),
          _buildSettingItem(
            icon: Icons.backup,
            title: 'نسخ احتياطي للبيانات',
            subtitle: 'حفظ نسخة من كل البيانات',
            onTap: () => _createBackup(context),
          ),
          _buildSettingItem(
            icon: Icons.restore,
            title: 'استعادة البيانات',
            subtitle: 'استيراد نسخة احتياطية (سيتم إغلاق التطبيق بعد الاستعادة)',
            onTap: () => _restoreBackup(context),
          ),
          const Divider(height: 32),

          _buildSectionHeader('إدارة البيانات'),
          _buildSettingItem(
            icon: Icons.inventory_2,
            title: 'حذف المنتجات فقط',
            subtitle: 'سيحذف كل المنتجات والمخزون',
            onTap: () => _clearProductsOnly(context),
            isDestructive: true,
          ),
          _buildSettingItem(
            icon: Icons.people,
            title: 'حذف العملاء والموردين',
            subtitle: 'سيحذف كل العملاء والموردين',
            onTap: () => _clearPartiesOnly(context),
            isDestructive: true,
          ),
          _buildSettingItem(
            icon: Icons.receipt,
            title: 'حذف الفواتير فقط',
            subtitle: 'سيحذف كل الفواتير والمعاملات',
            onTap: () => _clearInvoicesOnly(context),
            isDestructive: true,
          ),
          _buildSettingItem(
            icon: Icons.money_off,
            title: 'حذف المصروفات',
            subtitle: 'سيحذف كل المصروفات',
            onTap: () => _clearExpensesOnly(context),
            isDestructive: true,
          ),
          _buildSettingItem(
            icon: Icons.account_balance_wallet,
            title: 'حذف الصندوق',
            subtitle: 'سيحذف كل حركات الصندوق',
            onTap: () => _clearBoxOnly(context),
            isDestructive: true,
          ),
          const Divider(height: 32),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton.icon(
              onPressed: () => _clearAllData(context),
              icon: const Icon(Icons.delete_forever),
              label: const Text('حذف كل البيانات وبدء من جديد'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Text(
              '💡 نصيحة: قم بعمل نسخة احتياطية قبل حذف البيانات',
              style: TextStyle(fontSize: 14, color: Colors.blue[700]),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------- UI Helpers ----------

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.grey[700],
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: Icon(icon, color: isDestructive ? Colors.red : Colors.grey[700]),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDestructive ? Colors.red : Colors.black,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey[500]),
        onTap: onTap,
      ),
    );
  }

  // ---------- Backup ----------

  Future<void> _createBackup(BuildContext context) async {
    try {
      _showLoading(context, 'جاري إنشاء النسخة الاحتياطية...');
      final filePath = await BackupService.createBackup();
      Navigator.pop(context);

      if (filePath != null && context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('✓ تم إنشاء النسخة الاحتياطية'),
            content: const Text('هل تريد مشاركة النسخة الاحتياطية؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('لاحقاً'),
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
      }
    } catch (e) {
      Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'استعادة النسخة الاحتياطية',
      'سيتم استبدال كل البيانات الحالية!\nسيتم إغلاق التطبيق بعد الاستعادة.\nهل أنت متأكد؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      _showLoading(context, 'جاري استعادة البيانات...');
      final success = await BackupService.restoreBackup();
      Navigator.pop(context);

      if (!context.mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم استعادة البيانات - سيتم إغلاق التطبيق الآن'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        await Future.delayed(const Duration(seconds: 3));
        SystemNavigator.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل في استعادة البيانات'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showLoading(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context,
    String title,
    String message,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(
          message,
          style: const TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'تأكيد',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Clear Data (بدون أي openBox للمصروفات) ----------

  Future<void> _clearAllData(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف كل البيانات',
      'هل تريد حذف كل البيانات؟\nهذا الإجراء غير قابل للاسترجاع!',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await _clearBox('products');
      await _clearBox('customers');
      await _clearBox('suppliers');
      await _clearBox('invoices');
      await _clearBox('invoiceitems');
      await _clearBox('expense_categories');

      // المصروفات و الصندوق عن طريق الـ Providers
      await context.read<ExpensesProvider>().clear();
      await context.read<BoxProvider>().clear();

      if (!context.mounted) return;

      context.read<ProductsProvider>().loadProducts();
      context.read<CustomersProvider>().loadCustomers();
      context.read<SuppliersProvider>().loadSuppliers();
      context.read<InvoicesProvider>().loadInvoices();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم حذف كل البيانات'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearProductsOnly(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف المنتجات',
      'هل تريد حذف كل المنتجات؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await _clearBox('products');
      context.read<ProductsProvider>().loadProducts();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف المنتجات')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearPartiesOnly(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف العملاء والموردين',
      'هل تريد حذف كل العملاء والموردين؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await _clearBox('customers');
      await _clearBox('suppliers');

      context.read<CustomersProvider>().loadCustomers();
      context.read<SuppliersProvider>().loadSuppliers();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف العملاء والموردين')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearInvoicesOnly(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف الفواتير',
      'هل تريد حذف كل الفواتير؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await _clearBox('invoices');
      await _clearBox('invoiceitems');

      context.read<InvoicesProvider>().loadInvoices();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف الفواتير')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearExpensesOnly(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف المصروفات',
      'هل تريد حذف كل المصروفات؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<ExpensesProvider>().clear();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف المصروفات')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearBoxOnly(BuildContext context) async {
    final confirmed = await _showConfirmDialog(
      context,
      'حذف الصندوق',
      'هل تريد حذف كل حركات الصندوق؟',
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<BoxProvider>().clear();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف حركات الصندوق')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

