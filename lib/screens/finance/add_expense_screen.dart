// lib/screens/finance/add_expense_screen.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/expense.dart';
import '../../providers/expenses_provider.dart';
import '../../providers/ledger_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  
  DateTime _date = DateTime.now();
  String _category = 'كهرباء';
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool _saving = false;

  static const List<String> categories = [
    'كهرباء',
    'مياه',
    'إيجار',
    'رواتب',
    'صيانة',
    'إعلانات',
    'نقل',
    'أخرى',
  ];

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
        title: const Text('إضافة مصروف'),
        backgroundColor: Colors.orange[700],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'الفئة',
                  border: OutlineInputBorder(),
                ),
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  setState(() => _category = v ?? 'كهرباء');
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
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange[700],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('حفظ المصروف'),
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
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // دالة حفظ المصروفات (مربوطة بالمحرك المالي)
  // ══════════════════════════════════════════════════════════════
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final amount = double.parse(_amountCtrl.text);
      final String expenseId = const Uuid().v4();

      // 1. حفظ المصروف في قاعدة البيانات مباشرة (عشان نتجنب أي تعقيد في الـ Provider القديم)
      final newExpense = Expense(
        id: expenseId,
        date: _date,
        category: _category,
        amount: amount,
        note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
      );
      await Hive.box<Expense>('expenses').put(expenseId, newExpense);

      // 2. ترحيل القيد للمحرك المالي
      await context.read<LedgerProvider>().postExpense(
        expenseId: expenseId,
        amount: amount,
        category: _category,
        date: _date,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حفظ المصروف وتوجيه القيد بنجاح'), backgroundColor: Colors.green),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
