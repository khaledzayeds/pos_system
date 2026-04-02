import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../models/accounting_models.dart';

const _kBg      = Color(0xFFF6FAFC);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF546874);
const _kText2   = Color(0xFF8C9DA8);

class FinancialSummaryScreen extends StatefulWidget {
  const FinancialSummaryScreen({super.key});

  @override
  State<FinancialSummaryScreen> createState() => _FinancialSummaryScreenState();
}

class _FinancialSummaryScreenState extends State<FinancialSummaryScreen> {
  DateTime _asOfDate = DateTime.now();

  double _getAccountBalance(Account acc, LedgerProvider ledger) {
    double debit = 0, credit = 0;
    for (var entry in ledger.journalEntries) {
      if (entry.date.isAfter(_asOfDate.add(const Duration(days: 1)))) continue;
      for (var line in entry.lines) {
        if (line.accountId == acc.id) {
          debit += line.debit;
          credit += line.credit;
        }
      }
    }
    return (acc.type == AccountType.asset || acc.type == AccountType.expense) ? (debit - credit) : (credit - debit);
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
        title: const Text('المركز المالي (الميزانية)', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(context: context, initialDate: _asOfDate, firstDate: DateTime(2020), lastDate: DateTime.now());
              if (picked != null) setState(() => _asOfDate = picked);
            },
            icon: const Icon(Icons.date_range, color: _kText2, size: 16),
            label: Text('حتى: ${DateFormat('yyyy-MM-dd').format(_asOfDate)}', style: const TextStyle(fontSize: 11, color: _kText1, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          // جلب الحسابات
          final assets = ledger.accounts.where((a) => a.type == AccountType.asset).toList();
          final liabilities = ledger.accounts.where((a) => a.type == AccountType.liability).toList();
          final equities = ledger.accounts.where((a) => a.type == AccountType.equity).toList();
          
          // حساب أرباح العام الحالي لترحيلها للميزانية
          final revenues = ledger.accounts.where((a) => a.type == AccountType.revenue).toList();
          final expenses = ledger.accounts.where((a) => a.type == AccountType.expense).toList();
          double netProfit = 0;
          for (var a in revenues) netProfit += _getAccountBalance(a, ledger);
          for (var a in expenses) netProfit -= _getAccountBalance(a, ledger);

          double totalAssets = 0, totalLiab = 0, totalEquity = 0;
          final assetsData = <Account, double>{};
          final liabData = <Account, double>{};
          final eqData = <Account, double>{};

          for (var acc in assets) { double bal = _getAccountBalance(acc, ledger); if (bal != 0) { assetsData[acc] = bal; totalAssets += bal; } }
          for (var acc in liabilities) { double bal = _getAccountBalance(acc, ledger); if (bal != 0) { liabData[acc] = bal; totalLiab += bal; } }
          for (var acc in equities) { double bal = _getAccountBalance(acc, ledger); if (bal != 0) { eqData[acc] = bal; totalEquity += bal; } }

          double totalLiabAndEq = totalLiab + totalEquity + netProfit;
          bool isBalanced = (totalAssets - totalLiabAndEq).abs() < 0.1;

          return Column(
            children: [
              // كارت الميزان
              Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isBalanced ? Colors.teal.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isBalanced ? Colors.teal.withOpacity(0.3) : Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(isBalanced ? Icons.balance : Icons.warning_amber, color: isBalanced ? Colors.teal : Colors.orange, size: 24),
                    const SizedBox(width: 8),
                    Expanded(child: Text(isBalanced ? 'الميزانية متزنة تماماً' : 'يوجد فرق بمقدار ${(totalAssets - totalLiabAndEq).abs().toStringAsFixed(2)} ج', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isBalanced ? Colors.teal[800] : Colors.orange[800]))),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _buildSection('الأصول (ممتلكات وحقوق)', assetsData, totalAssets, Colors.blue),
                    const SizedBox(height: 12),
                    _buildSection('الخصوم (التزامات)', liabData, totalLiab, Colors.purple),
                    const SizedBox(height: 12),
                    _buildSection('حقوق الملكية (رأس المال)', eqData, totalEquity, Colors.brown, extraRow: 'صافي ربح الفترة', extraVal: netProfit),
                    
                    const SizedBox(height: 16),
                    // الإجماليات النهائية
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _kBorder, width: 2)),
                      child: Column(
                        children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('إجمالي الأصول:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 14)),
                            Text('${NumberFormat('#,##0.00').format(totalAssets)} ج', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.blue, fontSize: 16)),
                          ]),
                          const Divider(height: 20),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('إجمالي الخصوم والملكية:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple, fontSize: 14)),
                            Text('${NumberFormat('#,##0.00').format(totalLiabAndEq)} ج', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.purple, fontSize: 16)),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection(String title, Map<Account, double> data, double total, Color color, {String? extraRow, double? extraVal}) {
    return Container(
      decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: _kBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: const BorderRadius.vertical(top: Radius.circular(10))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
                Text('${NumberFormat('#,##0.00').format(total + (extraVal ?? 0))} ج', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
          ...data.entries.map((e) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(e.key.name, style: const TextStyle(fontSize: 12, color: _kText1)),
                Text(NumberFormat('#,##0.00').format(e.value), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText1)),
              ],
            ),
          )),
          if (extraRow != null && extraVal != null)
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
               decoration: const BoxDecoration(border: Border(top: BorderSide(color: _kBorder, style: BorderStyle.solid))),
               child: Row(
                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
                 children: [
                   Text(extraRow, style: TextStyle(fontSize: 12, color: extraVal >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                   Text(NumberFormat('#,##0.00').format(extraVal), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: extraVal >= 0 ? Colors.green : Colors.red)),
                 ],
               ),
             ),
        ],
      ),
    );
  }
}