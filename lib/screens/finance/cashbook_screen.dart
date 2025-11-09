// lib/screens/finance/cashbook_screen.dart
import 'package:flutter/material.dart';
import '../../services/cashbook_service.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedCategory = ''; // ✅ تصحيح: String عادي مش nullable

  final List<Map<String, dynamic>> _categories = [
    {'value': '', 'label': 'الكل'},
    {'value': 'sales', 'label': 'مبيعات'},
    {'value': 'purchase', 'label': 'مشتريات'},
    {'value': 'receipt', 'label': 'قبوض'},
    {'value': 'payout', 'label': 'صرفيات'},

  ];

  @override
  Widget build(BuildContext context) {
    final allEntries = CashbookService.getCashbookEntries();

    // ✅ فلترة حسب التواريخ والفئة
    final filteredEntries = allEntries.where((e) {
      if (_fromDate != null && e.date.isBefore(_fromDate!)) return false;
      if (_toDate != null && e.date.isAfter(_toDate!)) return false;
      
      if (_selectedCategory.isNotEmpty) {
        if (_selectedCategory == 'sales' && !e.description.contains('مبيعات')) return false;
        if (_selectedCategory == 'purchase' && !e.description.contains('مشتريات')) return false;
        if (_selectedCategory == 'receipt' && e.type != 'receipt') return false;
        if (_selectedCategory == 'payout' && e.type != 'payout') return false;
        
      }
      return true;
    }).toList();

    final totalBalance = CashbookService.calculateCashBalance();

    double runningBalance = 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('دفتر الخزينة'),
        backgroundColor: Colors.teal[700],
      ),
      body: Column(
        children: [
          // ✅ الرصيد الحالي
          Card(
            margin: const EdgeInsets.all(16),
            color: Colors.teal[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'الرصيد الحالي:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '${totalBalance.toStringAsFixed(2)} ج',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.teal[700],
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
                  icon: const Icon(Icons.clear, color: Colors.red, size: 20),
                  onPressed: _clearDateFilter,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
          ),
          // ✅ فلتر الفئات
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  final value = cat['value'] as String;
                  final label = cat['label'] as String;
                  final isSelected = _selectedCategory == value;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(label),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = isSelected ? '' : value;
                        });
                      },
                      backgroundColor: Colors.grey[200],
                      selectedColor: Colors.teal[300],
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // ✅ الحركات المفلترة
          Expanded(
            child: filteredEntries.isEmpty
                ? const Center(child: Text('لا توجد حركات في هذه الفترة'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: filteredEntries.length,
                    itemBuilder: (ctx, i) {
                      final entry = filteredEntries[i];
                      runningBalance += entry.type == 'receipt'
                          ? entry.amount
                          : -entry.amount;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: entry.type == 'receipt'
                                ? Colors.green[100]
                                : Colors.red[100],
                            child: Icon(
                              entry.type == 'receipt'
                                  ? Icons.arrow_downward
                                  : Icons.arrow_upward,
                              color: entry.type == 'receipt'
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                          title: Text(
                            entry.description,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            _fmtDate(entry.date),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${entry.amount.toStringAsFixed(2)} ج',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: entry.type == 'receipt'
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                              Text(
                                'الرصيد: ${runningBalance.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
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
