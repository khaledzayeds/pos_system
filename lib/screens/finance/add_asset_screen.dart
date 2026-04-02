import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/assets_provider.dart';
import '../../../providers/box_provider.dart';
import '../../providers/ledger_provider.dart';

class AddAssetScreen extends StatefulWidget {
  const AddAssetScreen({super.key});

  @override
  State<AddAssetScreen> createState() => _AddAssetScreenState();
}

class _AddAssetScreenState extends State<AddAssetScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl     = TextEditingController();
  final _costCtrl     = TextEditingController();
  final _lifeCtrl     = TextEditingController(text: '60');
  final _notesCtrl    = TextEditingController();

  String? _selectedCategory;
  DateTime _purchaseDate = DateTime.now();
  bool _isSaving = false;
  bool _deductFromBox = true; // هل يتخصم من الصندوق؟

  final List<String> _categories = [
    'تجهيزات',
    'أثاث',
    'معدات',
    'مركبات',
    'أجهزة كمبيوتر',
    'أخرى',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _costCtrl.dispose();
    _lifeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(primary: Colors.teal[700]!),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _purchaseDate = picked);
  }

  // ─── حساب الإهلاك الشهري (preview) ───
  double get _monthlyDepreciation {
    final cost  = double.tryParse(_costCtrl.text) ?? 0;
    final life  = int.tryParse(_lifeCtrl.text) ?? 1;
    if (life <= 0) return 0;
    return cost / life;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final assetsProvider = context.read<AssetsProvider>();
    final ledgerProvider = context.read<LedgerProvider>(); // استخدمنا المحرك المالي

    final cost = double.parse(_costCtrl.text.trim());
    final life = int.parse(_lifeCtrl.text.trim());
    final assetName = _nameCtrl.text.trim();

    final success = await assetsProvider.addAsset(
      name:             assetName,
      cost:             cost,
      usefulLifeMonths: life,
      purchaseDate:     _purchaseDate,
      notes:            _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      category:         _selectedCategory,
    );

    if (success) {
      // 🔴 السطر السحري: تسجيل القيد في المحرك المالي
      await ledgerProvider.postAssetPurchase(
        assetId: DateTime.now().millisecondsSinceEpoch.toString(),
        cost: cost,
        isCash: _deductFromBox, // لو true هيخصم من الصندوق، لو false هيسجلها التزام
        name: assetName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✅ تم إضافة الأصل وخصم التكلفة بنجاح'),
          backgroundColor: Colors.green,
        ));
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('❌ حدث خطأ أثناء الحفظ'),
          backgroundColor: Colors.red,
        ));
      }
    }

    if (mounted) setState(() => _isSaving = false);
  }

  Widget _buildField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
    String? suffix,
    bool required = false,
    bool isNum = false,
    int maxLines = 1,
    VoidCallback? onChanged,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      maxLines: maxLines,
      onChanged: onChanged != null ? (_) => onChanged() : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        prefixIcon: Icon(icon, size: 18),
        suffixText: suffix,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      validator: required
          ? (v) {
              if (v == null || v.trim().isEmpty) return 'مطلوب';
              if (isNum && double.tryParse(v.trim()) == null) {
                return 'رقم غير صحيح';
              }
              return null;
            }
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إضافة أصل ثابت'),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ─── بطاقة المعلومات الأساسية ───
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.business_center,
                            color: Colors.teal[700], size: 20),
                        const SizedBox(width: 8),
                        Text('المعلومات الأساسية',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.teal[700])),
                      ]),
                      const Divider(height: 20),
                      _buildField(
                        _nameCtrl, 'اسم الأصل *', Icons.label,
                        required: true,
                      ),
                      const SizedBox(height: 12),

                      // ─── الفئة ───
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'الفئة',
                          border: OutlineInputBorder(),
                          prefixIcon:
                              Icon(Icons.category, size: 18),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                        ),
                        items: _categories
                            .map((c) => DropdownMenuItem(
                                value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedCategory = v),
                      ),
                      const SizedBox(height: 12),

                      // ─── التكلفة والعمر ───
                      Row(children: [
                        Expanded(
                          child: _buildField(
                            _costCtrl, 'التكلفة *', Icons.attach_money,
                            keyboard: TextInputType.number,
                            suffix: 'ج',
                            required: true, isNum: true,
                            onChanged: () => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildField(
                            _lifeCtrl, 'العمر الافتراضي *',
                            Icons.hourglass_bottom,
                            keyboard: TextInputType.number,
                            suffix: 'شهر',
                            required: true, isNum: true,
                            onChanged: () => setState(() {}),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),

                      // ─── تاريخ الشراء ───
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'تاريخ الشراء',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(
                                Icons.calendar_today, size: 18),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                          child: Text(
                            DateFormat('yyyy-MM-dd')
                                .format(_purchaseDate),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      _buildField(
                        _notesCtrl, 'ملاحظات (اختياري)',
                        Icons.notes,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ─── بطاقة الإهلاك (preview) ───
              Card(
                elevation: 2,
                color: Colors.teal[50],
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.trending_down,
                            color: Colors.teal[700], size: 20),
                        const SizedBox(width: 8),
                        Text('معلومات الإهلاك',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.teal[700])),
                      ]),
                      const Divider(height: 20),
                      _infoRow('الإهلاك الشهري',
                          '${_monthlyDepreciation.toStringAsFixed(2)} ج',
                          Colors.teal),
                      const SizedBox(height: 8),
                      _infoRow('الإهلاك السنوي',
                          '${(_monthlyDepreciation * 12).toStringAsFixed(2)} ج',
                          Colors.orange),
                      const SizedBox(height: 8),
                      _infoRow('نهاية الإهلاك',
                          int.tryParse(_lifeCtrl.text) != null
                              ? DateFormat('yyyy-MM').format(
                                  DateTime(
                                    _purchaseDate.year,
                                    _purchaseDate.month +
                                        (int.tryParse(_lifeCtrl.text) ?? 0),
                                  ))
                              : '-',
                          Colors.grey[700]!),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ─── خصم من الصندوق ───
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: SwitchListTile(
                  value: _deductFromBox,
                  onChanged: (v) =>
                      setState(() => _deductFromBox = v),
                  activeThumbColor: Colors.teal[700],
                  title: const Text('خصم التكلفة من الصندوق',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text(
                      'سيتم تسجيل خروج الكاش من الصندوق تلقائياً'),
                  secondary:
                      Icon(Icons.account_balance_wallet,
                          color: Colors.teal[700]),
                ),
              ),
              const SizedBox(height: 24),

              // ─── زر الحفظ ───
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save),
                  label: Text(
                      _isSaving ? 'جاري الحفظ...' : 'حفظ الأصل'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: Colors.black54)),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color)),
      ],
    );
  }
}
