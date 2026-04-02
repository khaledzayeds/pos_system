import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../providers/settings_provider.dart';
import 'package:path_provider/path_provider.dart';

class CompanySettingsScreen extends StatefulWidget {
  const CompanySettingsScreen({super.key});

  @override
  State<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends State<CompanySettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _printerCtrl;
  late TextEditingController _userNameCtrl; // ← إضافة
  late TextEditingController _defaultNotesCtrl; // ← إضافة

  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _currencyCtrl = TextEditingController();
    _printerCtrl = TextEditingController();
    _userNameCtrl = TextEditingController(); // ← إضافة
    _defaultNotesCtrl = TextEditingController(); // ← إضافة
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final settings = context.read<SettingsProvider>();
      _nameCtrl.text = settings.companyName;
      _addressCtrl.text = settings.companyAddress;
      _phoneCtrl.text = settings.companyPhone;
      _currencyCtrl.text = settings.currency;
      _printerCtrl.text = settings.printerName;
      _userNameCtrl.text = settings.userName; // ← إضافة
      _defaultNotesCtrl.text = settings.defaultNotes; // ← إضافة
      _isInitialized = true;
      
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _currencyCtrl.dispose();
    _printerCtrl.dispose();
    _userNameCtrl.dispose(); // ← إضافة
    _defaultNotesCtrl.dispose(); // ← إضافة
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null && mounted) {
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'logo_${DateTime.now().millisecondsSinceEpoch}.png';
        final permanentPath = '${appDir.path}/$fileName';
        final savedImage = await File(pickedFile.path).copy(permanentPath);
        await context.read<SettingsProvider>().saveSettings(logoPath: savedImage.path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✓ تم تحديث الشعار بنجاح')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('حدث خطأ أثناء حفظ الشعار: $e')),
          );
        }
      }
    }
  }

  Future<void> _removeLogo() async {
    await context.read<SettingsProvider>().removeLogo();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حذف الشعار')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    await context.read<SettingsProvider>().saveSettings(
      companyName: _nameCtrl.text,
      companyAddress: _addressCtrl.text,
      companyPhone: _phoneCtrl.text,
      currency: _currencyCtrl.text,
      printerName: _printerCtrl.text.trim(),
      userName: _userNameCtrl.text.trim(), // ← إضافة
      defaultNotes: _defaultNotesCtrl.text.trim(), // ← إضافة
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم حفظ الإعدادات'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('بيانات الشركة والطابعة'),
        backgroundColor: Colors.blue[700],
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── الشعار
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickLogo,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[400]!),
                          ),
                          child: settings.logoPath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(File(settings.logoPath!), fit: BoxFit.cover),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey[600]),
                                    const SizedBox(height: 8),
                                    Text('اختر شعار', style: TextStyle(color: Colors.grey[600])),
                                  ],
                                ),
                        ),
                      ),
                      if (settings.logoPath != null) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _removeLogo,
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('حذف الشعار'),
                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── اسم الشركة
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الشركة / المحل',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'أدخل اسم الشركة' : null,
                ),
                const SizedBox(height: 16),

                // ── رقم الهاتف
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف (يظهر في الفاتورة)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),

                // ── العنوان
                TextFormField(
                  controller: _addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'العنوان (يظهر في الفاتورة)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                const Divider(),
                const SizedBox(height: 8),
                Text('إعدادات الطباعة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue[700])),
                const SizedBox(height: 12),

                // ── اسم الطابعة
                TextFormField(
                  controller: _printerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الطابعة (Printer Name)',
                    hintText: 'مثال: NCR 7197 Receipt',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.print),
                    helperText: 'اكتب اسم الطابعة كما هو مسجل في لوحة تحكم الويندوز بالظبط',
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'أدخل اسم الطابعة' : null,
                ),
                const SizedBox(height: 16),

                // ── اسم المستخدم ← إضافة
                TextFormField(
                  controller: _userNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الكاشير / المستخدم',
                    hintText: 'الاسم اللي هيظهر في الفاتورة',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 16),

                const Divider(),
                const SizedBox(height: 8),

                // ── العملة
                TextFormField(
                  controller: _currencyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رمز العملة',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.attach_money),
                    hintText: 'مثال: ج، ريال، د.ك',
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'أدخل رمز العملة' : null,
                ),
                const SizedBox(height: 16),

                // ── ملاحظات افتراضية
                TextFormField(
                  controller: _defaultNotesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات افتراضية',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLines: 3,
                ),

                const SizedBox(height: 24),
                

                // ── زر الحفظ
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('حفظ الإعدادات',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}