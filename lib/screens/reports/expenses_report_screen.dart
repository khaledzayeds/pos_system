// lib/screens/reports/expenses_report_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/expenses_provider.dart';

class ExpensesReportScreen extends StatefulWidget {
  const ExpensesReportScreen({super.key});

  @override
  State<ExpensesReportScreen> createState() => _ExpensesReportScreenState();
}

class _ExpensesReportScreenState extends State<ExpensesReportScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedCategory = '';

  static const List<String> allCategories = [
    'الكل',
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المصروفات'),
        backgroundColor: Colors.orange[700],
      ),
      body: Consumer<ExpensesProvider>(
        builder: (ctx, expensesProvider, _) {
          final allExpenses = expensesProvider.expenses;

          // ✅ فلترة حسب التاريخ والفئة
          final filteredExpenses = allExpenses.where((e) {
            if (_fromDate != null && e.date.isBefore(_fromDate!)) return false;
            if (_toDate != null && e.date.isAfter(_toDate!)) return false;
            if (_selectedCategory.isNotEmpty &&
                _selectedCategory != 'الكل' &&
                e.category != _selectedCategory) return false;
            return true;
          }).toList();

          // ✅ حساب الإجماليات
          final totalExpenses =
              filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);

          // ✅ تجميع حسب الفئة
          final expensesByCategory = <String, double>{};
          for (var expense in filteredExpenses) {
            expensesByCategory[expense.category] =
                (expensesByCategory[expense.category] ?? 0) + expense.amount;
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                // ✅ الإجمالي العام
                Card(
                  margin: const EdgeInsets.all(16),
                  color: Colors.orange[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'إجمالي المصروفات:',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${totalExpenses.toStringAsFixed(2)} ج',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.orange[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // ✅ فلتر التواريخ
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _pickFromDate,
                          child: Text(
                            _fromDate == null ? 'من' : _fmtDate(_fromDate!),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _pickToDate,
                          child: Text(
                            _toDate == null ? 'إلى' : _fmtDate(_toDate!),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(Icons.clear,
                            color: Colors.red, size: 20),
                        onPressed: _clearDateFilter,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                            minWidth: 32, minHeight: 32),
                      ),
                    ],
                  ),
                ),
                // ✅ فلتر الفئات
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: allCategories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            label: Text(cat),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedCategory = isSelected ? '' : cat;
                              });
                            },
                            backgroundColor: Colors.grey[200],
                            selectedColor: Colors.orange[300],
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // ✅ توزيع حسب الفئة
                if (expensesByCategory.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'توزيع المصروفات حسب الفئة:',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            ...expensesByCategory.entries.map((e) {
                              final percentage =
                                  (e.value / totalExpenses * 100);
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(e.key),
                                        Text(
                                          '${e.value.toStringAsFixed(2)} ج (${percentage.toStringAsFixed(1)}%)',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: percentage / 100,
                                        minHeight: 6,
                                        backgroundColor: Colors.grey[300],
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.orange[400]!),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                // ✅ قائمة المصروفات
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: filteredExpenses.isEmpty
                      ? const Center(child: Text('لا توجد مصروفات'))
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredExpenses.length,
                          itemBuilder: (ctx, i) {
                            final expense = filteredExpenses[i];
                            return Card(
                              margin:
                                  const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.orange[100],
                                  child: const Icon(Icons.money_off,
                                      color: Colors.orange),
                                ),
                                title: Text(expense.category),
                                subtitle: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(_fmtDate(expense.date),
                                        style: const TextStyle(fontSize: 11)),
                                    if (expense.note != null)
                                      Text(expense.note!,
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey)),
                                  ],
                                ),
                                trailing: Text(
                                  '${expense.amount.toStringAsFixed(2)} ج',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.orange,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _fromDate = picked);
    }
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _toDate = picked);
    }
  }

  void _clearDateFilter() {
    setState(() {
      _fromDate = null;
      _toDate = null;
    });
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
