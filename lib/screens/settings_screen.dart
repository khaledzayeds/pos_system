import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../providers/products_provider.dart';
import '../providers/customers_provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  Future<void> _clearAllData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحذير'),
        content: const Text(
          'هل تريد حذف كل البيانات؟\nهذا الإجراء غير قابل للاسترجاع!',
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        // حذف كل البيانات
        await Hive.box('products').clear();
        await Hive.box('customers').clear();
        await Hive.box('suppliers').clear();
        await Hive.box('invoices').clear();
        await Hive.box('invoiceitems').clear();

        // تحديث الـ Providers
        if (context.mounted) {
          context.read<ProductsProvider>().loadProducts();
          context.read<CustomersProvider>().loadCustomers();
          context.read<SuppliersProvider>().loadSuppliers();
          context.read<InvoicesProvider>().loadInvoices();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف كل البيانات بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _clearProductsOnly(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المنتجات فقط'),
        content: const Text('هل تريد حذف كل المنتجات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await Hive.box('products').clear();
      context.read<ProductsProvider>().loadProducts();
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف المنتجات')),
        );
      }
    }
  }

  Future<void> _clearCustomersOnly(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف العملاء فقط'),
        content: const Text('هل تريد حذف كل العملاء؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await Hive.box('customers').clear();
      context.read<CustomersProvider>().loadCustomers();
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف العملاء')),
        );
      }
    }
  }

  Future<void> _clearInvoicesOnly(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الفواتير فقط'),
        content: const Text('هل تريد حذف كل الفواتير؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await Hive.box('invoices').clear();
      await Hive.box('invoiceitems').clear();
      context.read<InvoicesProvider>().loadInvoices();
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الفواتير')),
        );
      }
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
          // قسم البيانات
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'إدارة البيانات',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),

          // حذف فئات محددة
          _buildSettingItem(
            icon: Icons.inventory_2,
            title: 'حذف المنتجات فقط',
            subtitle: 'سيحذف كل المنتجات والمخزون',
            onTap: () => _clearProductsOnly(context),
            isDestructive: true,
          ),

          _buildSettingItem(
            icon: Icons.people,
            title: 'حذف العملاء فقط',
            subtitle: 'سيحذف كل العملاء والموردين',
            onTap: () => _clearCustomersOnly(context),
            isDestructive: true,
          ),

          _buildSettingItem(
            icon: Icons.receipt,
            title: 'حذف الفواتير فقط',
            subtitle: 'سيحذف كل الفواتير والمعاملات',
            onTap: () => _clearInvoicesOnly(context),
            isDestructive: true,
          ),

          const Divider(height: 32),

          // حذف كل شيء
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

          // معلومات
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Text(
              '💡 بدء شركة جديدة: ببساطة اختر "حذف كل البيانات وبدء من جديد" وابدأ مع شركة جديدة',
              style: TextStyle(fontSize: 14, color: Colors.blue[700]),
            ),
          ),

          const SizedBox(height: 24),
        ],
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
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 18,
          color: Colors.grey[500],
        ),
        onTap: onTap,
      ),
    );
  }
}
