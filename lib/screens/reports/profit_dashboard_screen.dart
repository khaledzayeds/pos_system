import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../models/accounting_models.dart';

// ألوان الثيم التلجي
const _kBg      = Color(0xFFF6FAFC);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF546874);
const _kText2   = Color(0xFF8C9DA8);
const _kGreen   = Color(0xFF27AE60);
const _kRed     = Color(0xFFE74C3C);
const _kBlue    = Color(0xFF2980B9);

class ProfitDashboardScreen extends StatefulWidget {
  const ProfitDashboardScreen({super.key});

  @override
  State<ProfitDashboardScreen> createState() => _ProfitDashboardScreenState();
}

class _ProfitDashboardScreenState extends State<ProfitDashboardScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate   = DateTime.now();

  double _getAccountBalance(Account acc, LedgerProvider ledger) {
    double debit = 0, credit = 0;
    for (var entry in ledger.journalEntries) {
      if (entry.date.isBefore(_startDate) || entry.date.isAfter(_endDate.add(const Duration(days: 1)))) continue;
      for (var line in entry.lines) {
        if (line.accountId == acc.id) {
          debit += line.debit;
          credit += line.credit;
        }
      }
    }
    return (acc.type == AccountType.expense) ? (debit - credit) : (credit - debit);
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: _kText1)), child: child!),
    );
    if (picked != null) setState(() { if (isFrom) _startDate = picked; else _endDate = picked; });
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
        title: const Text('أرباح وخسائر (قائمة الدخل)', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          final revenues = ledger.accounts.where((a) => a.type == AccountType.revenue).toList();
          final expenses = ledger.accounts.where((a) => a.type == AccountType.expense).toList();

          double totalRev = 0, totalExp = 0;
          final revData = <Account, double>{};
          final expData = <Account, double>{};

          for (var acc in revenues) {
            double bal = _getAccountBalance(acc, ledger);
            if (bal != 0) { revData[acc] = bal; totalRev += bal; }
          }
          for (var acc in expenses) {
            double bal = _getAccountBalance(acc, ledger);
            if (bal != 0) { expData[acc] = bal; totalExp += bal; }
          }

          final netProfit = totalRev - totalExp;

          return Column(
            children: [
              // فلتر التاريخ
              Container(
                margin: const EdgeInsets.all(12),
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

              // كارت الصافي
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: netProfit >= 0 ? _kGreen.withOpacity(0.1) : _kRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: netProfit >= 0 ? _kGreen.withOpacity(0.3) : _kRed.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(netProfit >= 0 ? 'صافي الربح' : 'صافي الخسارة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: netProfit >= 0 ? _kGreen : _kRed)),
                    Text('${NumberFormat('#,##0.00').format(netProfit)} ج', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: netProfit >= 0 ? _kGreen : _kRed)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // القوائم
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  children: [
                    _buildSection('الإيرادات (المبيعات)', revData, totalRev, _kBlue),
                    const SizedBox(height: 12),
                    _buildSection('المصروفات (وتكلفة المبيعات)', expData, totalExp, _kRed),
                  ],
                ),
              ),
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

  Widget _buildSection(String title, Map<Account, double> data, double total, Color color) {
    return Container(
      decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _kBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
                Text('${NumberFormat('#,##0.00').format(total)} ج', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
          if (data.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('لا توجد حركات', style: TextStyle(color: _kText2, fontSize: 11))))
          else
            ...data.entries.map((e) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _kBorder))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(e.key.name, style: const TextStyle(fontSize: 12, color: _kText1, fontWeight: FontWeight.w600)),
                  Text(NumberFormat('#,##0.00').format(e.value), style: const TextStyle(fontSize: 12, color: _kText1)),
                ],
              ),
            )),
        ],
      ),
    );
  }
}