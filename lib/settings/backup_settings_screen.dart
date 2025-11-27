import 'package:flutter/material.dart';
import '../../services/backup_service.dart';

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({Key? key}) : super(key: key);

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('النسخ الاحتياطية'),
        backgroundColor: Colors.orange[700],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ✅ إنشاء نسخة احتياطية
          Card(
            child: ListTile(
              leading: const Icon(Icons.backup, color: Colors.blue, size: 32),
              title: const Text('إنشاء نسخة احتياطية'),
              subtitle: const Text('حفظ نسخة من كل البيانات'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => _createBackup(context),
            ),
          ),
          const SizedBox(height: 16),

          // ✅ استعادة من نسخة احتياطية
          Card(
            child: ListTile(
              leading: const Icon(Icons.restore, color: Colors.green, size: 32),
              title: const Text('استعادة من نسخة احتياطية'),
              subtitle: const Text('استيراد بيانات من نسخة سابقة'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => _restoreBackup(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createBackup(BuildContext context) async {
    try {
      _showLoadingDialog(context, 'جاري إنشاء النسخة الاحتياطية...');
      final filePath = await BackupService.createBackup();
      Navigator.pop(context);

      if (filePath != null && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('✓ تم إنشاء النسخة'),
            content: const Text('تم حفظ النسخة الاحتياطية بنجاح'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('⚠️ تحذير'),
        content: const Text('سيتم استبدال كل البيانات الحالية!\nهل أنت متأكد؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      _showLoadingDialog(context, 'جاري استعادة البيانات...');
      final success = await BackupService.restoreBackup();
      Navigator.pop(context);

      if (success && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('✓ تم استعادة البيانات'),
            content: const Text('سيتم إعادة تشغيل التطبيق'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showLoadingDialog(BuildContext context, String message) {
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
}
