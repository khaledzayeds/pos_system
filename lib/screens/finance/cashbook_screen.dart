import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/box_provider.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedCategory = '';

  final List<Map<String, dynamic>> _categories = [
    {'value': '', 'label': 'الكل'},
    {'value': 'sale', 'label': 'مبيعات'},
    {'value': 'purchase', 'label': 'مشتريات'},
    {'value': 'payment', 'label': 'قبض وصرف'},
    {'value': 'expense', 'label': 'مصروفات'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دفتر الخزينة'),
        backgroundColor: Colors.teal[700],
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: Consumer<BoxProvider>(
        builder: (context, boxProvider, _) {
          final allEntries = boxProvider.transactions;

          // ✅ فلترة حسب التواريخ والفئة
          final filteredEntries = allEntries.where((e) {
            if (_fromDate != null && e.date.isBefore(_fromDate!)) return false;
            if (_toDate != null && e.date.isAfter(_toDate!.add(const Duration(days: 1)))) return false;
            
            if (_selectedCategory.isNotEmpty) {
              if (_selectedCategory == 'sale' && e.source != 'sale') return false;
              if (_selectedCategory == 'purchase' && e.source != 'purchase') return false;
              if (_selectedCategory == 'payment' && e.source != 'payment') return false;
              if (_selectedCategory == 'expense' && e.source != 'expense') return false;
            }
            return true;
          }).toList();

          final totalBalance = boxProvider.currentBalance;

          // ✅ حساب إحصائيات الفترة المفلترة
          double totalIn = 0;
          double totalOut = 0;
          for (var entry in filteredEntries) {
            if (entry.type == 'in') {
              totalIn += entry.amount;
            } else {
              totalOut += entry.amount;
            }
          }
          final netFlow = totalIn - totalOut;

          return Column(
            children: [
              // ✅ بطاقة الرصيد الحالي
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal[700]!, Colors.teal[500]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.teal.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'الرصيد الحالي',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 20),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${totalBalance.toStringAsFixed(2)} ج',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ✅ إحصائيات الفترة
              if (filteredEntries.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'إجمالي الوارد',
                          totalIn,
                          Colors.green,
                          Icons.arrow_downward,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'إجمالي الصادر',
                          totalOut,
                          Colors.red,
                          Icons.arrow_upward,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'صافي التدفق',
                          netFlow,
                          netFlow >= 0 ? Colors.blue : Colors.orange,
                          Icons.compare_arrows,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // ✅ فلتر التواريخ
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickFromDate,
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          _fromDate == null ? 'من' : _fmtDate(_fromDate!),
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal[700],
                          side: BorderSide(color: Colors.teal[700]!),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickToDate,
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          _toDate == null ? 'إلى' : _fmtDate(_toDate!),
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal[700],
                          side: BorderSide(color: Colors.teal[700]!),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.clear, color: Colors.red, size: 20),
                      onPressed: _clearDateFilter,
                      tooltip: 'مسح الفلتر',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ✅ فلتر الفئات
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final value = cat['value'] as String;
                    final label = cat['label'] as String;
                    final isSelected = _selectedCategory == value;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(label),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _selectedCategory = isSelected ? '' : value;
                          });
                        },
                        backgroundColor: Colors.grey[200],
                        selectedColor: Colors.teal[400],
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // ✅ الحركات المفلترة
              Expanded(
                child: filteredEntries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox, size: 80, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text(
                              _selectedCategory.isEmpty && _fromDate == null && _toDate == null
                                  ? 'لا توجد حركات بعد'
                                  : 'لا توجد حركات في هذه الفترة',
                              style: const TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredEntries.length,
                        itemBuilder: (ctx, i) {
                          final entry = filteredEntries[i];
                          final isIncome = entry.type == 'in';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: isIncome ? Colors.green[100] : Colors.red[100],
                                radius: 24,
                                child: Icon(
                                  isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isIncome ? Colors.green : Colors.red,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                entry.note ?? 'لا يوجد وصف',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _fmtDate(entry.date),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isIncome ? '+' : '-'}${entry.amount.toStringAsFixed(2)} ج',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isIncome ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, double value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(fontSize: 11, color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              '${value.toStringAsFixed(2)} ج',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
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

  String _fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
