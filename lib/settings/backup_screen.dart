// lib/screens/settings/backup_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/backup_service.dart';


class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});


  @override
  State<BackupScreen> createState() => _BackupScreenState();
}


class _BackupScreenState extends State<BackupScreen> {
  // حالة التحميل الحالية لتجنب أي تعارضات مع الـ build
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String> _loadingMsgNotifier = ValueNotifier<String>('');


  @override
  void dispose() {
    _isLoadingNotifier.dispose();
    _loadingMsgNotifier.dispose();
    super.dispose();
  }


  void _setLoading(bool value, [String msg = '']) {
    _isLoadingNotifier.value = value;
    _loadingMsgNotifier.value = msg;
  }


  // ─── Create Backup ───
  Future<void> _createBackup() async {
    _setLoading(true, 'جاري إنشاء النسخة الاحتياطية...');
    try {
      final filePath = await BackupService.createBackup();
      _setLoading(false);
      if (!mounted) return;
      
      if (filePath != null) {
        _showSuccessCreate(filePath);
      } else {
        _showError('فشل إنشاء النسخة الاحتياطية');
      }
    } catch (e) {
      _setLoading(false);
      if (mounted) _showError('حدث خطأ أثناء الإنشاء: $e');
    }
  }


  // ─── Restore Internal ───
  Future<void> _restoreInternal() async {
    _setLoading(true, 'جاري جلب النسخ الاحتياطية...');
    try {
      final backupsList = await BackupService.getBackupsListWithDetails();
      _setLoading(false);
      
      if (!mounted) return;
      if (backupsList.isEmpty) {
        _showError('لا توجد نسخ احتياطية داخلية محفوظة.\nاستخدم "استعادة من ملف".');
        return;
      }


      // اختيار نسخة من القائمة
      final selected = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('اختر نسخة للاستعادة'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: backupsList.length,
              itemBuilder: (_, i) {
                final b = backupsList[i];
                final d = b['date'] as DateTime;
                return Card(
                  child: ListTile(
                    leading: Icon(Icons.restore, color: Colors.blue[700]),
                    title: Text(b['name'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      'التاريخ: ${d.day}/${d.month}/${d.year}\n'
                      'الوقت: ${d.hour}:${d.minute.toString().padLeft(2, '0')}\n'
                      'الحجم: ${b['size']} KB',
                    ),
                    onTap: () => Navigator.pop(ctx, b),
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


      if (selected == null || !mounted) return;


      final confirmed = await _showConfirm('سيتم استبدال كل البيانات الحالية بالنسخة المختارة!\nهل أنت متأكد؟');
      if (confirmed != true || !mounted) return;


      _setLoading(true, 'جاري استعادة البيانات، الرجاء الانتظار...');
      final success = await BackupService.restoreBackup(filePath: selected['path']);
      _setLoading(false);


      if (!mounted) return;
      if (success) {
        _showSuccessRestore();
      } else {
        _showError('فشلت عملية الاستعادة. تأكد من صحة الملف.');
      }
    } catch (e) {
      _setLoading(false);
      if (mounted) _showError('حدث خطأ أثناء الاستعادة: $e');
    }
  }


  // ─── Restore From File ───
  Future<void> _restoreFromFile() async {
    final confirmed = await _showConfirm('سيتم استبدال كل البيانات بملف النسخة الاحتياطية الذي ستختاره!\nهل أنت متأكد؟');
    if (confirmed != true || !mounted) return;


    _setLoading(true, 'جاري استعادة البيانات من الملف...');
    try {
      final success = await BackupService.restoreBackup();
      _setLoading(false);


      if (!mounted) return;
      if (success) {
        _showSuccessRestore();
      } else {
        _showError('تم إلغاء الاستعادة أو فشل قراءة الملف.');
      }
    } catch (e) {
      _setLoading(false);
      if (mounted) _showError('حدث خطأ: $e');
    }
  }


  // ─── Dialogs ───
  Future<bool?> _showConfirm(String message) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
            const SizedBox(width: 8),
            const Text('تحذير هام'),
          ]),
          content: Text(message, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('نعم، تأكيد', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );


  void _showError(String msg) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.error_outline, color: Colors.red[700]),
          const SizedBox(width: 8),
          const Text('خطأ'),
        ]),
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('حسناً')),
        ],
      ),
    );
  }


  void _showSuccessCreate(String filePath) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.check_circle, color: Colors.green[700]),
          const SizedBox(width: 8),
          const Text('تمت العملية بنجاح'),
        ]),
        content: const Text('تم إنشاء النسخة الاحتياطية بنجاح! ✅'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('موافق')),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await BackupService.shareBackup(filePath);
            },
            icon: const Icon(Icons.share),
            label: const Text('مشاركة الملف'),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }


  void _showSuccessRestore() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.check_circle, color: Colors.green[700]),
          const SizedBox(width: 8),
          const Text('تم الاستعادة بنجاح'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('تم استعادة البيانات بنجاح! ✅'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline, color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يتوجب إغلاق التطبيق وإعادة فتحه لضمان تحديث جميع البيانات بشكل صحيح.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ]),
            ),
          ],
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              SystemNavigator.pop();
            },
            icon: const Icon(Icons.exit_to_app),
            label: const Text('إغلاق التطبيق الآن'),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }


  // ─── Build ───
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        title: const Text('إدارة النسخ الاحتياطية'),
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildSectionTitle('إنشاء نسخة احتياطية جديدة'),
              const SizedBox(height: 10),
              _buildActionCard(
                icon: Icons.backup_outlined,
                color: Colors.blue,
                title: 'إنشاء نسخة احتياطية',
                subtitle: 'لحفظ بياناتك الحالية وتأمينها (ملف JSON)',
                onTap: _createBackup,
              ),
              const SizedBox(height: 24),


              _buildSectionTitle('استعادة البيانات السابقة'),
              const SizedBox(height: 10),
              _buildActionCard(
                icon: Icons.restore_outlined,
                color: Colors.orange,
                title: 'استعادة من النسخ الداخلية',
                subtitle: 'اختر من النسخ المحفوظة مسبقاً داخل الجهاز',
                onTap: _restoreInternal,
              ),
              const SizedBox(height: 12),
              _buildActionCard(
                icon: Icons.file_open_outlined,
                color: Colors.purple,
                title: 'استعادة من ملف خارجي',
                subtitle: 'استيراد ملف JSON من الذاكرة أو جهاز آخر',
                onTap: _restoreFromFile,
              ),
              const SizedBox(height: 24),


              // ─ Warning Box ─
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.amber[700], size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'ملاحظة: عند عملية الاستعادة، سيتم مسح كافة البيانات الحالية واستبدالها بالبيانات الموجودة في ملف النسخة الاحتياطية المختارة.',
                        style: TextStyle(fontSize: 12, height: 1.6, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),


          // ─ Loading Overlay Using ValueListenableBuilder ─
          ValueListenableBuilder<bool>(
            valueListenable: _isLoadingNotifier,
            builder: (context, isLoading, child) {
              if (!isLoading) return const SizedBox.shrink();
              return Container(
                color: Colors.black54,
                child: Center(
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          ValueListenableBuilder<String>(
                            valueListenable: _loadingMsgNotifier,
                            builder: (context, msg, child) {
                              return Text(msg, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }


  Widget _buildSectionTitle(String title) => Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[700],
          letterSpacing: 0.5,
        ),
      );


  Widget _buildActionCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }
}