// lib/screens/settings/data_management_screen.dart
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import '../../providers/products_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/box_provider.dart';
import '../../providers/expenses_provider.dart';

class DataManagementScreen extends StatelessWidget {
  const DataManagementScreen({Key? key}) : super(key: key);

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
        title: const Text('إدارة البيانات'),
        backgroundColor: Colors.red[700],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '⚠️ تنبيه: جميع العمليات أدناه غير قابلة للاسترجاع!',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          // حذف المنتجات
          _buildDeleteCard(
            context,
            icon: Icons.inventory_2,
            title: 'حذف المنتجات',
            subtitle: 'سيحذف كل المنتجات والمخزون',
            onTap: () => _showDeleteConfirm(
              context,
              'حذف المنتجات',
              'هل تريد حذف كل المنتجات؟',
              () async {
                await _clearBox('products');
                context.read<ProductsProvider>().loadProducts();
              },
            ),
          ),
          const SizedBox(height: 12),

          // حذف العملاء والموردين
          _buildDeleteCard(
            context,
            icon: Icons.people,
            title: 'حذف العملاء والموردين',
            subtitle: 'سيحذف كل العملاء والموردين',
            onTap: () => _showDeleteConfirm(
              context,
              'حذف العملاء والموردين',
              'هل تريد حذف كل العملاء والموردين؟',
              () async {
                await _clearBox('customers');
                await _clearBox('suppliers');
                context.read<CustomersProvider>().loadCustomers();
                context.read<SuppliersProvider>().loadSuppliers();
              },
            ),
          ),
          const SizedBox(height: 12),

          // حذف الفواتير
          _buildDeleteCard(
            context,
            icon: Icons.receipt,
            title: 'حذف الفواتير',
            subtitle: 'سيحذف كل الفواتير والمعاملات',
            onTap: () => _showDeleteConfirm(
              context,
              'حذف الفواتير',
              'هل تريد حذف كل الفواتير؟',
              () async {
                await _clearBox('invoices');
                await _clearBox('invoiceitems');
                context.read<InvoicesProvider>().loadInvoices();
              },
            ),
          ),
          const SizedBox(height: 12),

          // حذف المصروفات
          _buildDeleteCard(
            context,
            icon: Icons.money_off,
            title: 'حذف المصروفات',
            subtitle: 'سيحذف كل المصروفات',
            onTap: () => _showDeleteConfirm(
              context,
              'حذف المصروفات',
              'هل تريد حذف كل المصروفات؟',
              () async {
                await context.read<ExpensesProvider>().clear();
              },
            ),
          ),
          const SizedBox(height: 12),

          // حذف الصندوق
          _buildDeleteCard(
            context,
            icon: Icons.account_balance_wallet,
            title: 'حذف الصندوق',
            subtitle: 'سيحذف كل حركات الصندوق',
            onTap: () => _showDeleteConfirm(
              context,
              'حذف الصندوق',
              'هل تريد حذف كل حركات الصندوق؟',
              () async {
                await context.read<BoxProvider>().clear();
              },
            ),
          ),
          const SizedBox(height: 24),

          // حذف كل البيانات
          ElevatedButton.icon(
            onPressed: () => _showDeleteConfirm(
              context,
              'حذف كل البيانات',
              'هل تريد حذف كل البيانات وبدء من جديد؟\nهذا الإجراء غير قابل للاسترجاع!',
              () async {
                await _clearBox('products');
                await _clearBox('customers');
                await _clearBox('suppliers');
                await _clearBox('invoices');
                await _clearBox('invoiceitems');
                await _clearBox('expenses');
                // لو عندك تصنيفات مصروفات
                await _clearBox('expense_categories');
                // الصندوق
                await context.read<BoxProvider>().clear();

                context.read<ProductsProvider>().loadProducts();
                context.read<CustomersProvider>().loadCustomers();
                context.read<SuppliersProvider>().loadSuppliers();
                context.read<InvoicesProvider>().loadInvoices();
              },
            ),
            icon: const Icon(Icons.delete_forever),
            label: const Text('حذف كل البيانات وبدء من جديد'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[700],
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.red),
        title: Text(
          title,
          style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.delete, color: Colors.red),
        onTap: onTap,
      ),
    );
  }

  Future<void> _showDeleteConfirm(
    BuildContext context,
    String title,
    String message,
    Future<void> Function() onConfirm,
  ) async {
    final confirmed = await showDialog<bool>(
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
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await onConfirm();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
