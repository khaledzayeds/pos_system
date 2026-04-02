import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
// import '../../models/accounting_models.dart'; // لو هتحتاج نوع الحساب

// ألوان الثيم التلجي
const _kBg      = Color(0xFFF6FAFC);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF546874);
const _kText2   = Color(0xFF8C9DA8);
const _kGreen   = Color(0xFF27AE60);
const _kRed     = Color(0xFFE74C3C);
const _kBlue    = Color(0xFF2980B9);

class CashFlowReportScreen extends StatefulWidget {
  const CashFlowReportScreen({super.key});

  @override
  State<CashFlowReportScreen> createState() => _CashFlowReportScreenState();
}

class _CashFlowReportScreenState extends State<CashFlowReportScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate   = DateTime.now();

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: _kText1)), child: child!),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) _startDate = picked; else _endDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: _kText1),
        title: const Text('حركة الصندوق (Cash Flow)', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          // 1. البحث عن حساب الصندوق الأساسي (بالـ ID أو بالاسم)
          final cashAccount = ledger.accounts.cast().firstWhere(
            (a) => a.id == '1010' || a.name.contains('صندوق') || a.name.contains('خزينة'),
            orElse: () => null,
          );

          if (cashAccount == null) {
            return const Center(child: Text('لم يتم العثور على حساب الصندوق في شجرة الحسابات!', style: TextStyle(color: _kRed, fontWeight: FontWeight.bold)));
          }

          // 2. فلترة وتجميع الحركات
          double openingBalance = 0;
          double totalIn = 0;
          double totalOut = 0;
          
          final List<Map<String, dynamic>> periodTransactions = [];

          // فرز القيود تصاعدياً حسب التاريخ
          final sortedEntries = ledger.journalEntries.toList()
            ..sort((a, b) => a.date.compareTo(b.date));

          for (var entry in sortedEntries) {
            double lineDebit = 0;
            double lineCredit = 0;
            bool affectsCash = false;

            for (var line in entry.lines) {
              if (line.accountId == cashAccount.id) {
                affectsCash = true;
                lineDebit += line.debit;
                lineCredit += line.credit;
              }
            }

            if (affectsCash) {
              // حساب الأصول: المدين (+) والدائن (-)
              final amountChange = lineDebit - lineCredit;

              if (entry.date.isBefore(_startDate)) {
                // حركات ما قبل الفترة تتحط في الرصيد الافتتاحي
                openingBalance += amountChange;
              } else if (entry.date.isBefore(_endDate.add(const Duration(days: 1)))) {
                // حركات خلال الفترة
                if (amountChange > 0) totalIn += amountChange;
                if (amountChange < 0) totalOut += amountChange.abs();

                periodTransactions.add({
                  'date': entry.date,
                  'desc': entry.description,
                  'in': amountChange > 0 ? amountChange : 0.0,
                  'out': amountChange < 0 ? amountChange.abs() : 0.0,
                  'ref': entry.referenceId,
                });
              }
            }
          }

          final finalBalance = openingBalance + totalIn - totalOut;

          return Column(
            children: [
              // فلتر التاريخ
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: _kBorder)),
                child: Row(children: [
                  const Icon(Icons.date_range, color: _kText2, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: _dateBtn('من: ${DateFormat('yyyy-MM-dd').format(_startDate)}', () => _pickDate(true))),
                  const SizedBox(width: 8),
                  Expanded(child: _dateBtn('إلى: ${DateFormat('yyyy-MM-dd').format(_endDate)}', () => _pickDate(false))),
                ]),
              ),

              // كروت الملخص (KPIs)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: _buildSummaryCard('رصيد افتتاحي', openingBalance, _kText2)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryCard('إجمالي الوارد', totalIn, _kGreen)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryCard('إجمالي الصادر', totalOut, _kRed)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryCard('رصيد نهائي', finalBalance, _kBlue)),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // هيدر الجدول
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _kBorder.withOpacity(0.4),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: const Row(
                  children: [
                    Expanded(flex: 3, child: Text('التاريخ / البيان', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kText1))),
                    Expanded(flex: 1, child: Text('وارد (+)', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kGreen))),
                    Expanded(flex: 1, child: Text('صادر (-)', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kRed))),
                    Expanded(flex: 1, child: Text('الرصيد', textAlign: TextAlign.left, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kBlue))),
                  ],
                ),
              ),

              // سطور الحركات
              Expanded(
                child: periodTransactions.isEmpty
                    ? const Center(child: Text('لا توجد حركات نقدية في هذه الفترة', style: TextStyle(color: _kText2, fontSize: 13)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: periodTransactions.length,
                        itemBuilder: (ctx, i) {
                          final t = periodTransactions[i];
                          
                          // حساب الرصيد التراكمي للسطر الحالي
                          double runningBalance = openingBalance;
                          for (int j = 0; j <= i; j++) {
                            runningBalance += (periodTransactions[j]['in'] as double) - (periodTransactions[j]['out'] as double);
                          }

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: const BoxDecoration(
                              color: _kSurface,
                              border: Border(bottom: BorderSide(color: _kBorder), left: BorderSide(color: _kBorder), right: BorderSide(color: _kBorder)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(DateFormat('yyyy-MM-dd HH:mm').format(t['date'] as DateTime), style: const TextStyle(fontSize: 10, color: _kText2)),
                                      const SizedBox(height: 2),
                                      Text(t['desc'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText1), maxLines: 2, overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                                Expanded(flex: 1, child: Text((t['in'] as double) > 0 ? NumberFormat('#,##0.00').format(t['in']) : '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kGreen))),
                                Expanded(flex: 1, child: Text((t['out'] as double) > 0 ? NumberFormat('#,##0.00').format(t['out']) : '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kRed))),
                                Expanded(flex: 1, child: Text(NumberFormat('#,##0.00').format(runningBalance), textAlign: TextAlign.left, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText1))),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    );
  }

  Widget _dateBtn(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFFEFF5F8), borderRadius: BorderRadius.circular(6), border: Border.all(color: _kBorder)),
      alignment: Alignment.center,
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kText1)),
    ),
  );

  Widget _buildSummaryCard(String title, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 9, color: _kText1, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(NumberFormat('#,##0').format(amount), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}