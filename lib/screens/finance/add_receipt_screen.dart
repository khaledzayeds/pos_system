// lib/screens/finance/add_receipt_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/box_provider.dart'; // ✅

class AddReceiptScreen extends StatefulWidget {
  const AddReceiptScreen({Key? key}) : super(key: key);

  @override
  State<AddReceiptScreen> createState() => _AddReceiptScreenState();
}

class _AddReceiptScreenState extends State<AddReceiptScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _date = DateTime.now();
  String _partyType = 'customer'; // 'customer' أو 'supplier'
  String? _selectedPartyId;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سند قبض'),
        backgroundColor: Colors.blue[700],
      ),
      body: Consumer2<CustomersProvider, SuppliersProvider>(
        builder: (ctx, customersProvider, suppliersProvider, _) {
          // ✅ اختيار القائمة حسب النوع
          final allParties = _partyType == 'customer'
              ? customersProvider.customers.map((c) => {
                    'id': c.id,
                    'name': c.name,
                    'balance': -c.balance, // عكس الرصيد للعملاء
                  }).toList()
              : suppliersProvider.suppliers.map((s) => {
                    'id': s.id,
                    'name': s.name,
                    'balance': s.balance,
                  }).toList();

          final selectedParty = _selectedPartyId == null
              ? null
              : allParties.firstWhere(
                  (p) => p['id'] == _selectedPartyId,
                  orElse: () => {},
                );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ اختيار النوع (عميل/مورد)
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'قبض من:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: RadioListTile<String>(
                                  title: const Text('عميل'),
                                  value: 'customer',
                                  groupValue: _partyType,
                                  onChanged: (val) {
                                    setState(() {
                                      _partyType = val!;
                                      _selectedPartyId = null;
                                    });
                                  },
                                ),
                              ),
                              Expanded(
                                child: RadioListTile<String>(
                                  title: const Text('مورد'),
                                  value: 'supplier',
                                  groupValue: _partyType,
                                  onChanged: (val) {
                                    setState(() {
                                      _partyType = val!;
                                      _selectedPartyId = null;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ✅ بيانات الطرف المختار
                  if (selectedParty != null && selectedParty.isNotEmpty)
                    Card(
                      color: Colors.blue[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedParty['name'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'الرصيد: ${(selectedParty['balance'] as double).abs() < 0.01 ? '0.00' : (selectedParty['balance'] as double).toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: (selectedParty['balance'] as double).abs() < 0.01
                                    ? Colors.grey
                                    : ((selectedParty['balance'] as double) > 0
                                        ? Colors.red
                                        : Colors.green),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (selectedParty['balance'] as double).abs() < 0.01
                                  ? '(الحساب صفر)'
                                  : ((selectedParty['balance'] as double) > 0
                                      ? '(${_partyType == 'customer' ? 'العميل' : 'المورد'} عليه ${(selectedParty['balance'] as double).toStringAsFixed(2)} ج)'
                                      : '(أنت مديون له بـ ${((selectedParty['balance'] as double) * -1).toStringAsFixed(2)} ج)'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // ✅ التاريخ
                  Row(
                    children: [
                      Expanded(
                        child: Text('التاريخ: ${_fmtDate(_date)}'),
                      ),
                      TextButton(
                        onPressed: _pickDate,
                        child: const Text('اختيار'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ✅ اختيار الطرف
                  DropdownButtonFormField<String>(
                    value: _selectedPartyId,
                    decoration: InputDecoration(
                      labelText: _partyType == 'customer' ? 'اختر العميل' : 'اختر المورد',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('-- اختر --'),
                      ),
                      ...allParties.map((p) => DropdownMenuItem(
                            value: p['id'] as String,
                            child: Text(
                              '${p['name']} (${(p['balance'] as double).abs() < 0.01 ? '0.00' : (p['balance'] as double).toStringAsFixed(2)})',
                            ),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedPartyId = v);
                    },
                  ),
                  const SizedBox(height: 16),

                  // ✅ المبلغ المستلم
                  TextFormField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'المبلغ المستلم',
                      border: OutlineInputBorder(),
                    ),
                    validator: (_) {
                      if (_amountCtrl.text.isEmpty) return 'أدخل مبلغاً';
                      final v = double.tryParse(_amountCtrl.text);
                      if (v == null || v <= 0) return 'أدخل مبلغاً صحيحاً';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ✅ ملاحظة
                  TextFormField(
                    controller: _noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 24),

                  // ✅ زر الحفظ
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[700],
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('حفظ سند القبض'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPartyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_partyType == 'customer' ? 'اختر عميلاً' : 'اختر مورداً')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final amount = double.parse(_amountCtrl.text);
      final paymentsProvider = context.read<PaymentsProvider>();
      final boxProvider = context.read<BoxProvider>(); // ✅

      // ✅ حفظ سند القبض
      final result = await paymentsProvider.addPayment(
        date: _date,
        method: 'cash',
        amount: amount,
        partyType: _partyType,
        partyId: _selectedPartyId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        paymentType: 'receipt',
      );

      if (!result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('فشل حفظ السند: ${result['message']}')),
          );
        }
        return;
      }

      // ✅ تحديث الرصيد
      String partyName = '';
      if (_partyType == 'customer') {
        final customersProvider = context.read<CustomersProvider>();
        final customer = customersProvider.customers.firstWhere((c) => c.id == _selectedPartyId);
        partyName = customer.name;
        final newBalance = customer.balance - amount; // القبض ينقص الدين
        await customersProvider.updateCustomerBalance(_selectedPartyId!, newBalance);
      } else {
        final suppliersProvider = context.read<SuppliersProvider>();
        final supplier = suppliersProvider.suppliers.firstWhere((s) => s.id == _selectedPartyId);
        partyName = supplier.name;
        final newBalance = supplier.balance - amount; // القبض يقلل المستحق
        await suppliersProvider.updateSupplierBalance(_selectedPartyId!, newBalance);
      }

      // ✅ إضافة للصندوق (دخول)
      await boxProvider.addTransaction(
        type: 'in',
        amount: amount,
        source: 'payment',
        date: _date,
        note: 'سند قبض من $partyName${_noteCtrl.text.isEmpty ? '' : ' - ${_noteCtrl.text}'}',
        partyName: partyName,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ تم استلام ${amount.toStringAsFixed(2)} ج بنجاح'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _amountCtrl.clear();
          _noteCtrl.clear();
          setState(() => _selectedPartyId = null);
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
