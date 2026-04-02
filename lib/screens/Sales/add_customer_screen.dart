import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/customers_provider.dart';
import '../../models/customer.dart';
import '../../providers/ledger_provider.dart';

class AddCustomerScreen extends StatefulWidget {
  final Customer? customer;

  const AddCustomerScreen({super.key, this.customer});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.customer != null) {
      _isEditing = true;
      _nameController.text = widget.customer!.name;
      _phoneController.text = widget.customer!.phone ?? '';
      _addressController.text = widget.customer!.address ?? '';
      _balanceController.text = widget.customer!.balance.toString();
      _notesController.text = widget.customer!.notes ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _balanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

 // ══════════════════════════════════════════════════════════════
  // دالة حفظ العميل (مربوطة بالمحرك المالي للأرصدة الافتتاحية)
  // ══════════════════════════════════════════════════════════════
  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<CustomersProvider>();
    final balance = double.parse(_balanceController.text); // سحبنا الرصيد في متغير

    final customer = Customer(
      id: _isEditing ? widget.customer!.id : provider.generateId(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
      balance: balance,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    Map<String, dynamic> result;
    if (_isEditing) {
      result = await provider.updateCustomer(customer);
    } else {
      result = await provider.addCustomer(customer);
      
      // ✅ ترحيل قيد الرصيد الافتتاحي للعميل الجديد
      if (result['success'] == true && balance != 0) {
        await context.read<LedgerProvider>().postOpeningBalance(
          referenceId: customer.id,
          accountId: '1030', // حساب ذمم العملاء (أصول)
          amount: balance,
          partyId: customer.id,
          note: 'رصيد افتتاحي أول المدة للعميل: ${customer.name}',
        );
      }
    }

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? Colors.green : Colors.red,
        ),
      );

      if (result['success']) {
        Navigator.pop(context);
      }
    }
  }

  InputDecoration _inputDec(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF8C9DA8), size: 20),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7E1E8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7E1E8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF8C9DA8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      appBar: AppBar(
        title: Text(
          _isEditing ? 'تعديل بيانات العميل' : 'إضافة عميل جديد',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFEAF3F7),
        foregroundColor: const Color(0xFF546874),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBFD),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDCE6EC)),
          ),
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF5F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _isEditing ? Icons.manage_accounts : Icons.person_add_alt_1,
                        color: const Color(0xFF7A9BAA),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'تعديل البيانات' : 'تسجيل عميل',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF546874),
                          ),
                        ),
                        Text(
                          'أدخل البيانات الأساسية للعميل',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blueGrey.shade400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                TextFormField(
                  controller: _nameController,
                  decoration: _inputDec('اسم العميل *', Icons.person_outline),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'اسم العميل مطلوب';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        decoration: _inputDec('رقم الهاتف', Icons.phone_outlined),
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _balanceController,
                        decoration: _inputDec('الرصيد الافتتاحي *', Icons.account_balance_wallet_outlined, hint: '0.00'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'مطلوب';
                          if (double.tryParse(v) == null) return 'أدخل رقماً صحيحاً';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _addressController,
                  decoration: _inputDec('العنوان', Icons.location_on_outlined),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _notesController,
                  decoration: _inputDec('ملاحظات إضافية', Icons.notes_outlined),
                  maxLines: 3,
                ),

                const SizedBox(height: 32),
                const Divider(color: Color(0xFFDCE6EC)),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade400,
                        side: BorderSide(color: Colors.red.shade200),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('إلغاء'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveCustomer,
                      icon: _isSaving 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ البيانات'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8C9DA8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}