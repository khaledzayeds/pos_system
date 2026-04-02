import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';

const _kBg      = Color(0xFFF6FAFC);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF546874);

class TrialBalanceScreen extends StatelessWidget {
  const TrialBalanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: _kText1),
        title: const Text('ميزان المراجعة (Trial Balance)', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          double totalGlobalDebit = 0;
          double totalGlobalCredit = 0;

          // تجميع المجاميع لكل حساب
          final List<Map<String, dynamic>> balances = [];

          for (var acc in ledger.accounts) {
            double accDebit = 0;
            double accCredit = 0;

            for (var entry in ledger.journalEntries) {
              for (var line in entry.lines) {
                if (line.accountId == acc.id) {
                  accDebit += line.debit;
                  accCredit += line.credit;
                }
              }
            }

            if (accDebit > 0 || accCredit > 0) {
              totalGlobalDebit += accDebit;
              totalGlobalCredit += accCredit;

              balances.add({
                'name': acc.name,
                'debit': accDebit,
                'credit': accCredit,
              });
            }
          }

          final isBalanced = (totalGlobalDebit - totalGlobalCredit).abs() < 0.01;

          return Column(
            children: [
              // كارت التوازن
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isBalanced ? Colors.teal.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isBalanced ? Colors.teal : Colors.red),
                ),
                child: Row(
                  children: [
                    Icon(isBalanced ? Icons.check_circle : Icons.error, color: isBalanced ? Colors.teal : Colors.red, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isBalanced ? 'الميزان متطابق تماماً!' : 'تنبيه: يوجد خلل في التوازن المحاسبي!',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isBalanced ? Colors.teal[800] : Colors.red[800]),
                      ),
                    ),
                  ],
                ),
              ),

              // هيدر الجدول
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: _kText1.withOpacity(0.1), borderRadius: const BorderRadius.vertical(top: Radius.circular(10))),
                child: const Row(
                  children: [
                    Expanded(flex: 2, child: Text('الحساب', style: TextStyle(fontWeight: FontWeight.bold, color: _kText1))),
                    Expanded(child: Text('مدين (Debit)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue))),
                    Expanded(child: Text('دائن (Credit)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple))),
                  ],
                ),
              ),

              // قائمة الحسابات
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: balances.length,
                  itemBuilder: (ctx, i) {
                    final b = balances[i];
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: const BoxDecoration(color: _kSurface, border: Border(bottom: BorderSide(color: _kBorder), left: BorderSide(color: _kBorder), right: BorderSide(color: _kBorder))),
                      child: Row(
                        children: [
                          Expanded(flex: 2, child: Text(b['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _kText1))),
                          Expanded(child: Text(b['debit'] > 0 ? NumberFormat('#,##0.00').format(b['debit']) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))),
                          Expanded(child: Text(b['credit'] > 0 ? NumberFormat('#,##0.00').format(b['credit']) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold))),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // الإجمالي النهائي
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _kBorder, width: 2)),
                child: Row(
                  children: [
                    const Expanded(flex: 2, child: Text('الإجمالي العام:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                    Expanded(child: Text(NumberFormat('#,##0.00').format(totalGlobalDebit), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.blue, fontSize: 16))),
                    Expanded(child: Text(NumberFormat('#,##0.00').format(totalGlobalCredit), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.purple, fontSize: 16))),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}