// lib/screens/finance/add_receipt_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/payments_provider.dart';

class AddReceiptScreen extends StatefulWidget {
  const AddReceiptScreen({super.key});

  @override
  State<AddReceiptScreen> createState() => _AddReceiptScreenState();
}

class _AddReceiptScreenState extends State<AddReceiptScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _date = DateTime.now();
  String? _selectedCustomerId;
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
      body: Consumer<CustomersProvider>(
        builder: (ctx, customersProvider, _) {
          final allCustomers = customersProvider.customers;

          // ✅ العميل المختار من قائمة العملاء
          final selectedCustomer = _selectedCustomerId == null
              ? null
              : (() {
                  final matches =
                      allCustomers.where((c) => c.id == _selectedCustomerId);
                  return matches.isEmpty ? null : matches.first;
                })();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ بيانات العميل المختار مع شرح الرصيد
                  if (selectedCustomer != null)
                    Card(
                      color: Colors.blue[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedCustomer.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'الرصيد: ${(-selectedCustomer.balance).toStringAsFixed(2)} ج',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: (-selectedCustomer.balance) > 0
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (-selectedCustomer.balance) > 0
                                  ? '(العميل عليه ${(-selectedCustomer.balance).toStringAsFixed(2)} ج)'
                                  : (-selectedCustomer.balance) < 0
                                      ? '(أنت مديون للعميل بـ ${(selectedCustomer.balance).toStringAsFixed(2)} ج)'
                                      : '(الحساب صفر)',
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
                  // ✅ اختيار العميل من Hive
                  DropdownButtonFormField<String>(
                    value: _selectedCustomerId,
                    decoration: const InputDecoration(
                      labelText: 'اختر العميل',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('-- بدون عميل --'),
                      ),
                      ...allCustomers.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                                '${c.name} (${(-c.balance).toStringAsFixed(2)})'),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedCustomerId = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  // ✅ المبلغ المقبوض
                  TextFormField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'المبلغ المقبوض',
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
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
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
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر عميلاً')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final amount = double.parse(_amountCtrl.text);
      final customersProvider = context.read<CustomersProvider>();
      final paymentsProvider = context.read<PaymentsProvider>();

      final selectedCustomer = customersProvider.customers
          .firstWhere((c) => c.id == _selectedCustomerId);

      // ✅ 1. حفظ سند القبض في PaymentsProvider
      final result = await paymentsProvider.addReceipt(
        date: _date,
        method: 'cash',
        amount: amount,
        partyType: 'customer',
        partyId: _selectedCustomerId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );

      if (!result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('فشل حفظ السند: ${result['message']}')),
          );
        }
        return;
      }

      // ✅ 2. تحديث رصيد العميل (الرصيد بيزيد لما العميل يدفع)
      final newBalance = selectedCustomer.balance + amount;
      await customersProvider.updateCustomerBalance(
        _selectedCustomerId!,
        newBalance,
      );

      if (!mounted) return;

      // ✅ 3. رسالة النجاح
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ تم قبض ${amount.toStringAsFixed(2)} ج من ${selectedCustomer.name}',
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _amountCtrl.clear();
          _noteCtrl.clear();
          setState(() => _selectedCustomerId = null);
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
