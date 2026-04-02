import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import '../../providers/products_provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/ledger_provider.dart';
import '../../services/backup_service.dart';

import '../providers/assets_provider.dart';
import 'company_settings_screen.dart';
import 'printer_settings_screen.dart';
import 'backup_screen.dart';

const _kBg      = Color(0xFFF3F8FB);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF37474F);
const _kText2   = Color(0xFF78909C);
const _kBlue    = Color(0xFF1E88E5);
const _kRed     = Color(0xFFE53935);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _clearBox(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        await Hive.box(boxName).clear();
      } else {
        final box = await Hive.openBox(boxName);
        await box.clear();
      }
    } catch (e) {
      debugPrint('Error clearing box $boxName: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('الإعدادات العامة', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.white,
        foregroundColor: _kText1,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. إعدادات النظام
          _buildSectionTitle('إعدادات النظام'),
          _buildSettingsGroup([
            _buildListTile(
              icon: Icons.business_rounded, color: Colors.indigo, title: 'بيانات الشركة والفاتورة', subtitle: 'الاسم، العنوان، الشعار',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompanySettingsScreen())),
            ),
            const Divider(height: 1, color: _kBorder, indent: 50),
            _buildListTile(
              icon: Icons.print_rounded, color: Colors.teal, title: 'إعدادات الطباعة', subtitle: 'تفعيل الطابعة، حجم الورق، واسم الطابعة',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrinterSettingsScreen())),
            ),
          ]),
          const SizedBox(height: 24),

          // 2. تأمين البيانات
          _buildSectionTitle('تأمين البيانات'),
          _buildSettingsGroup([
            _buildListTile(
              icon: Icons.cloud_sync_rounded, color: _kBlue, title: 'النسخ الاحتياطي والاستعادة', subtitle: 'حفظ واسترجاع ملفات آمنة',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BackupScreen())),
            ),
          ]),
          const SizedBox(height: 24),

          // 3. منطقة الخطر (إدارة البيانات)
          _buildSectionTitle('إدارة البيانات (منطقة الخطر)', isDanger: true),
          _buildSettingsGroup([
            _buildListTile(
              icon: Icons.inventory_2_rounded, color: _kRed, title: 'حذف المنتجات فقط',
              onTap: () => _clearProductsOnly(context), isDanger: true,
            ),
            const Divider(height: 1, color: _kBorder, indent: 50),
            _buildListTile(
              icon: Icons.people_alt_rounded, color: _kRed, title: 'حذف العملاء والموردين',
              onTap: () => _clearPartiesOnly(context), isDanger: true,
            ),
            const Divider(height: 1, color: _kBorder, indent: 50),
            _buildListTile(
              icon: Icons.receipt_long_rounded, color: _kRed, title: 'حذف الفواتير فقط',
              onTap: () => _clearInvoicesOnly(context), isDanger: true,
            ),
            const Divider(height: 1, color: _kBorder, indent: 50),
            _buildListTile(
              icon: Icons.delete_forever_rounded, color: _kRed, title: 'حذف القيود المالية (تصفير المحاسبة)',
              onTap: () => _clearLedgerOnly(context), isDanger: true,
            ),
          ]),
          const SizedBox(height: 20),

          // زر إعادة ضبط المصنع
          ElevatedButton.icon(
            onPressed: () => _showFactoryResetDialog(context),
            icon: const Icon(Icons.warning_rounded, size: 20),
            label: const Text('إعادة ضبط المصنع (تصفير شامل)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kRed.withOpacity(0.1),
              foregroundColor: _kRed,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: _kRed.withOpacity(0.3))),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ─── WIDGETS ───
  Widget _buildSectionTitle(String title, {bool isDanger = false}) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
      child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDanger ? _kRed : _kText2, letterSpacing: 0.5)),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: _kBorder), boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 3))]),
      child: Column(children: children),
    );
  }

  Widget _buildListTile({required IconData icon, required Color color, required String title, String? subtitle, required VoidCallback onTap, bool isDanger = false}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDanger ? _kRed : _kText1)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 11, color: _kText2)) : null,
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _kBorder),
    );
  }

  // ─── LOGIC & DIALOGS ───
  Future<bool?> _showConfirm(BuildContext context, String title, String msg) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [const Icon(Icons.warning_amber_rounded, color: _kRed), const SizedBox(width: 8), Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
        content: Text(msg, style: const TextStyle(fontSize: 13, color: _kText1)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء', style: TextStyle(color: _kText2))),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _kRed, foregroundColor: Colors.white), onPressed: () => Navigator.pop(ctx, true), child: const Text('نعم، احذف')),
        ],
      ),
    );
  }

  void _showFactoryResetDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.dangerous_rounded, color: _kRed, size: 28),
          SizedBox(width: 8),
          Text('تصفير النظام بالكامل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kRed)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تحذير: سيتم مسح جميع المنتجات، العملاء، الفواتير، والقيود المحاسبية. سيعود البرنامج فارغاً تماماً.', style: TextStyle(fontSize: 13, color: _kText1, height: 1.5)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.blue.shade200)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.lightbulb_outline, color: Colors.blue, size: 18),
                    SizedBox(width: 6),
                    Text('نصيحة هامة!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 12)),
                  ]),
                  const SizedBox(height: 6),
                  const Text('ننصح بأخذ نسخة احتياطية قبل التصفير للرجوع إليها وقت الحاجة.', style: TextStyle(fontSize: 11, color: Colors.blue)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final path = await BackupService.createBackup();
                        if (path != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم أخذ النسخة بنجاح، يمكنك الآن التصفير بأمان.'), backgroundColor: Colors.green));
                          _showFactoryResetDialog(context); 
                        }
                      },
                      icon: const Icon(Icons.cloud_download_rounded, size: 16),
                      label: const Text('أخذ نسخة احتياطية الآن'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, elevation: 0),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: _kText2))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kRed, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await _clearAllData(context);
            },
            child: const Text('نعم، مسح كل البيانات'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearProductsOnly(BuildContext context) async {
    if (await _showConfirm(context, 'حذف المنتجات', 'هل أنت متأكد من حذف جميع المنتجات؟') == true) {
      await _clearBox('products');
      if (context.mounted) { context.read<ProductsProvider>().loadProducts(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحذف بنجاح'), backgroundColor: Colors.green)); }
    }
  }

  Future<void> _clearPartiesOnly(BuildContext context) async {
    if (await _showConfirm(context, 'حذف العملاء والموردين', 'سيتم حذف الأسماء فقط ولن تتأثر القيود السابقة.') == true) {
      await _clearBox('customers'); await _clearBox('suppliers');
      if (context.mounted) { context.read<CustomersProvider>().loadCustomers(); context.read<SuppliersProvider>().loadSuppliers(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحذف بنجاح'), backgroundColor: Colors.green)); }
    }
  }

  Future<void> _clearInvoicesOnly(BuildContext context) async {
    if (await _showConfirm(context, 'حذف الفواتير', 'هل أنت متأكد من حذف سجل الفواتير؟ (لن يتم حذف القيود المالية المرتبطة)') == true) {
      await _clearBox('invoices'); await _clearBox('invoiceitems');
      if (context.mounted) { context.read<InvoicesProvider>().loadInvoices(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحذف بنجاح'), backgroundColor: Colors.green)); }
    }
  }

  Future<void> _clearLedgerOnly(BuildContext context) async {
    if (await _showConfirm(context, 'تصفير المحاسبة', 'هل تريد حذف جميع القيود وتصفير الصندوق وحسابات الأرباح؟') == true) {
      if (context.mounted) {
        await context.read<LedgerProvider>().clearData();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تصفير المحاسبة'), backgroundColor: Colors.green));
      }
    }
  }

 Future<void> _clearAllData(BuildContext context) async {
    try {
      await _clearBox('products'); 
      await _clearBox('customers'); 
      await _clearBox('suppliers');
      await _clearBox('invoices'); 
      await _clearBox('invoiceitems'); 
      await _clearBox('partners');
      // 🔴 شيلنا _clearBox('assets') من هنا لأنها بتعمل Error في الخلفية
      
      if (context.mounted) {
        // 🔴 بننادي على دوال التصفير المخصصة اللي متأمنة بالـ Types
        await context.read<LedgerProvider>().clearData();
        await context.read<AssetsProvider>().clear(); // ← السطر اللي هيحل المشكلة فوراً
        
        context.read<ProductsProvider>().loadProducts();
        context.read<CustomersProvider>().loadCustomers();
        context.read<SuppliersProvider>().loadSuppliers();
        context.read<InvoicesProvider>().loadInvoices();
        
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تصفير النظام بالكامل!'), backgroundColor: Colors.green));
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red));
    }
  }
}