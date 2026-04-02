// lib/screens/reports/expenses_report_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:meezan/providers/box_provider.dart';

class ExpensesReportScreen extends StatefulWidget {
  const ExpensesReportScreen({super.key});

  @override
  State<ExpensesReportScreen> createState() => _ExpensesReportScreenState();
}

class _ExpensesReportScreenState extends State<ExpensesReportScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedCategory = '';

  static const _staticCategories = [
    'كهرباء', 'مياه', 'إيجار', 'رواتب',
    'صيانة', 'إعلانات', 'نقل', 'أخرى',
  ];

  // استخراج الفئة من الـ note
  String _extractCategory(String? note) {
    if (note == null || note.trim().isEmpty) return 'أخرى';
    final parts = note.split(' - ');
    return parts.first.trim();
  }

  // استخراج الملاحظة من الـ note
  String _extractNote(String? note) {
    if (note == null) return '';
    final idx = note.indexOf(' - ');
    if (idx == -1) return '';
    return note.substring(idx + 3).trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المصروفات'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
      ),
      body: Consumer<BoxProvider>(
        builder: (ctx, bp, _) {
          // كل مصروفات الصندوق
          final allExpenses = bp.transactions
              .where((t) => t.source == 'expense' && t.type == 'out')
              .toList();

          // الفئات الموجودة فعلاً في البيانات
          final dynamicCategories = allExpenses
              .map((t) => _extractCategory(t.note))
              .toSet()
              .toList()
            ..sort();

          final allCategories = {
            'الكل',
            ..._staticCategories,
            ...dynamicCategories,
          }.toList();

          // فلترة التاريخ والفئة
          final fromDate = _fromDate == null
              ? null
              : DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
          final toDate = _toDate == null
              ? null
              : DateTime(
                  _toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59, 999);

          final filtered = allExpenses.where((t) {
            if (fromDate != null && t.date.isBefore(fromDate)) return false;
            if (toDate != null && t.date.isAfter(toDate)) return false;
            if (_selectedCategory.isNotEmpty && _selectedCategory != 'الكل') {
              if (_extractCategory(t.note) != _selectedCategory) return false;
            }
            return true;
          }).toList()
            ..sort((a, b) => b.date.compareTo(a.date));

          final total = filtered.fold(0.0, (s, t) => s + t.amount);

          final byCategory = <String, double>{};
          for (final t in filtered) {
            final cat = _extractCategory(t.note);
            byCategory[cat] = (byCategory[cat] ?? 0) + t.amount;
          }

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // ── الإجمالي
                  Card(
                    margin: const EdgeInsets.all(16),
                    color: Colors.orange[50],
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [
                            Icon(Icons.money_off,
                                color: Colors.orange[700], size: 22),
                            const SizedBox(width: 8),
                            const Text('إجمالي المصروفات:',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                          ]),
                          Text(
                            '${total.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Colors.orange[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── فلتر التواريخ
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickFromDate,
                            icon: const Icon(Icons.calendar_today, size: 14),
                            label: Text(
                              _fromDate == null
                                  ? 'من تاريخ'
                                  : _fmtDate(_fromDate!),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickToDate,
                            icon: const Icon(Icons.calendar_today, size: 14),
                            label: Text(
                              _toDate == null
                                  ? 'إلى تاريخ'
                                  : _fmtDate(_toDate!),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.clear,
                              color: Colors.red, size: 20),
                          onPressed: _clearFilters,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                        ),
                      ],
                    ),
                  ),

                  // ── فلتر الفئات
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: allCategories.map((cat) {
                          final isSelected = _selectedCategory == cat;
                          return Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            child: FilterChip(
                              label: Text(cat,
                                  style: const TextStyle(fontSize: 12)),
                              selected: isSelected,
                              onSelected: (_) => setState(() {
                                _selectedCategory = isSelected ? '' : cat;
                              }),
                              backgroundColor: Colors.grey[200],
                              selectedColor: Colors.orange[300],
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87,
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

                  // ── عداد النتائج
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(children: [
                      Icon(Icons.info_outline,
                          size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text('${filtered.length} مصروف',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600])),
                    ]),
                  ),

                  const SizedBox(height: 8),

                  // ── توزيع حسب الفئة
                  if (byCategory.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(Icons.pie_chart,
                                    size: 16, color: Colors.orange[700]),
                                const SizedBox(width: 8),
                                const Text('توزيع حسب الفئة:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                              ]),
                              const SizedBox(height: 12),
                              ...byCategory.entries.map((entry) {
                                final pct = total == 0
                                    ? 0.0
                                    : entry.value / total * 100;
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(entry.key,
                                              style: const TextStyle(
                                                  fontSize: 13)),
                                          Text(
                                            '${entry.value.toStringAsFixed(2)} ج  (${pct.toStringAsFixed(1)}%)',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: pct / 100,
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
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),

                  // ── قائمة المصروفات
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: filtered.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(children: [
                              Icon(Icons.money_off,
                                  size: 56, color: Colors.grey[300]),
                              const SizedBox(height: 8),
                              Text('لا توجد مصروفات',
                                  style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 14)),
                            ]),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            itemBuilder: (ctx, i) {
                              final t = filtered[i];
                              final cat = _extractCategory(t.note);
                              final note = _extractNote(t.note);
                              return Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 4),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.orange[100],
                                    child: const Icon(Icons.money_off,
                                        color: Colors.orange, size: 20),
                                  ),
                                  title: Text(cat,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        const Icon(Icons.calendar_today,
                                            size: 10, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          DateFormat('dd/MM/yyyy - hh:mm a')
                                              .format(t.date),
                                          style: const TextStyle(
                                              fontSize: 11),
                                        ),
                                      ]),
                                      if (note.isNotEmpty)
                                        Text(note,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey)),
                                    ],
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[50],
                                      borderRadius:
                                          BorderRadius.circular(8),
                                      border: Border.all(
                                          color: Colors.orange.shade200),
                                    ),
                                    child: Text(
                                      '${t.amount.toStringAsFixed(2)} ج',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.orange[700],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickFromDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (p != null) setState(() => _fromDate = p);
  }

  Future<void> _pickToDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (p != null) setState(() => _toDate = p);
  }

  void _clearFilters() => setState(() {
        _fromDate = null;
        _toDate = null;
        _selectedCategory = '';
      });

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
