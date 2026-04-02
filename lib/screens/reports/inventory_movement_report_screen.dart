import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../models/accounting_models.dart';

class InventoryMovementReportScreen extends StatefulWidget {
  const InventoryMovementReportScreen({super.key});

  @override
  State<InventoryMovementReportScreen> createState() => _InventoryMovementReportScreenState();
}

class _InventoryMovementReportScreenState extends State<InventoryMovementReportScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      appBar: AppBar(
        title: const Text('تقرير حركة المخزون الحقيقية', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF37474F),
        elevation: 0,
        actions: [
          _buildDateFilter(context),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          // 1. تجميع الحركات التي تمس حساب المخزون '1020' وفلترتها بالتاريخ
          final inventoryEntries = ledger.journalEntries.where((e) {
            bool hasInventoryLine = e.lines.any((l) => l.accountId == '1020');
            bool inDateRange = e.date.isAfter(_startDate.subtract(const Duration(seconds: 1))) && 
                               e.date.isBefore(_endDate.add(const Duration(days: 1)));
            return hasInventoryLine && inDateRange;
          }).toList();

          if (inventoryEntries.isEmpty) {
            return const Center(child: Text('لا توجد حركات مخزون في هذه الفترة'));
          }

          // 2. حساب الأرصدة الافتتاحية والنهائية
          double openingBalance = 0;
          double inflows = 0;
          double outflows = 0;

          // الرصيد الافتتاحي (كل القيود قبل تاريخ البداية)
          for (var entry in ledger.journalEntries.where((e) => e.date.isBefore(_startDate))) {
            for (var line in entry.lines) {
              if (line.accountId == '1020') openingBalance += (line.debit - line.credit);
            }
          }

          // الحركات في الفترة الحالية
          for (var entry in inventoryEntries) {
            for (var line in entry.lines) {
              if (line.accountId == '1020') {
                inflows += line.debit;
                outflows += line.credit;
              }
            }
          }

          final finalBalance = openingBalance + inflows - outflows;

          return Column(
            children: [
              // كروت الملخص فوق
              _buildSummaryHeader(openingBalance, inflows, outflows, finalBalance),
              const Divider(thickness: 1.5, color: Color(0xFFE2E8F0)),
              
              // هيدر الجدول
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.grey[100],
                child: const Row(
                  children: [
                    Expanded(flex: 2, child: Text('التاريخ / القيد', style: TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(child: Text('وارد (+)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                    Expanded(child: Text('صادر (-)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                    Expanded(child: Text('الرصيد', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
              ),

              // سطور كشف الحساب
              Expanded(
                child: ListView.builder(
                  itemCount: inventoryEntries.length,
                  itemBuilder: (ctx, i) {
                    final entry = inventoryEntries[i];
                    double debit = 0;
                    double credit = 0;
                    for (var line in entry.lines) {
                      if (line.accountId == '1020') {
                        debit += line.debit;
                        credit += line.credit;
                      }
                    }
                    
                    // حساب الرصيد التراكمي في السطر
                    double currentBal = openingBalance;
                    for (int j = 0; j <= i; j++) {
                      for (var line in inventoryEntries[j].lines) {
                        if (line.accountId == '1020') currentBal += (line.debit - line.credit);
                      }
                    }

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(DateFormat('yyyy-MM-dd HH:mm').format(entry.date), style: const TextStyle(fontSize: 12)),
                                Text(entry.description, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF546874))),
                              ],
                            ),
                          ),
                          Expanded(child: Text(debit > 0 ? NumberFormat('#,##0.00').format(debit) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                          Expanded(child: Text(credit > 0 ? NumberFormat('#,##0.00').format(credit) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                          Expanded(child: Text(NumberFormat('#,##0.00').format(currentBal), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
                        ],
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

  // --- ويدجت الكروت السريعة الملخصة ---
  Widget _buildSummaryHeader(double opening, double inflows, double outflows, double finalBal) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        children: [
          _buildSummaryCard('رصيد افتتاحي', opening, Colors.grey),
          _buildSummaryCard('إجمالي الوارد', inflows, Colors.green),
          _buildSummaryCard('إجمالي الصادر', outflows, Colors.red),
          _buildSummaryCard('رصيد نهائي', finalBal, Colors.teal),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color color) {
    return Expanded(
      child: Card(
        elevation: 0,
        color: color.withOpacity(0.05),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: color.withOpacity(0.1))),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              const SizedBox(height: 4),
              Text(NumberFormat('#,##0.00').format(amount), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilter(BuildContext context) {
    final df = DateFormat('yyyy-MM-dd');
    return TextButton.icon(
      onPressed: () async {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
          builder: (context, child) {
            return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Colors.teal)), child: child!);
          },
        );
        if (picked != null) {
          setState(() {
            _startDate = picked.start;
            _endDate = picked.end;
          });
        }
      },
      icon: const Icon(Icons.date_range, color: Colors.teal, size: 18),
      label: Text('${df.format(_startDate)} - ${df.format(_endDate)}', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}