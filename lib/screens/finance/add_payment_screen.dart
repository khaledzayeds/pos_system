// lib/screens/finance/add_payment_screen.dart
import 'package:flutter/material.dart';

class AddPaymentScreen extends StatefulWidget {
  const AddPaymentScreen({super.key});

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _date = DateTime.now();
  String _method = 'cash';
  String? _selectedCustomerId;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<Map<String, dynamic>> _customers = [
    {'id': '1', 'name': 'أحمد محمد', 'balance': 5000},
    {'id': '2', 'name': 'فاطمة علي', 'balance': 3500},
    {'id': '3', 'name': 'محمود حسن', 'balance': 2000},
  ];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCustomer = _selectedCustomerId == null
        ? null
        : _customers.firstWhere((c) => c['id'] == _selectedCustomerId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('سند صرف'),
        backgroundColor: Colors.red[700],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectedCustomer != null)
                Card(
                  color: Colors.red[50],
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedCustomer['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'الرصيد: ${selectedCustomer['balance'].toStringAsFixed(2)} ج',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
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
              DropdownButtonFormField(
                value: _method,
                decoration: const InputDecoration(
                  labelText: 'الطريقة',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('نقدي')),
                  DropdownMenuItem(value: 'bank', child: Text('بنك')),
                ],
                onChanged: (v) {
                  setState(() => _method = v ?? 'cash');
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                value: _selectedCustomerId,
                decoration: const InputDecoration(
                  labelText: 'اختر العميل',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('-- بدون عميل --'),
                  ),
                  ..._customers.map((c) => DropdownMenuItem<String?>(
                        value: c['id'] as String?,
                        child: Text('${c['name']} (${c['balance'].toStringAsFixed(2)})'),
                      )),
                ],
                onChanged: (String? v) {
                  setState(() => _selectedCustomerId = v);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'المبلغ',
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
              TextFormField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('حفظ سند الصرف'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✓ تم حفظ سند الصرف')),
    );

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) Navigator.pop(context);
    });
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
