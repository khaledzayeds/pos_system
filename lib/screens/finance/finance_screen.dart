import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../models/accounting_models.dart';

// استدعاء شاشات الإدخال السريعة
import '../Sales/treasury_screen.dart';
import 'add_receipt_screen.dart';
import 'add_payment_screen.dart';
import 'add_expense_screen.dart';
import '../assets_screen.dart';
import 'finance_reports_screen.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedAccountIdForLedger;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      appBar: AppBar(
        title: const Text('المركز المالي (Financial Workspace)', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.account_tree), text: 'شجرة الحسابات'),
            Tab(icon: Icon(Icons.menu_book), text: 'قيود اليومية'),
            Tab(icon: Icon(Icons.library_books), text: 'دفتر الأستاذ'),
            Tab(icon: Icon(Icons.balance), text: 'ميزان المراجعة'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChartOfAccountsTab(),
          _buildJournalEntriesTab(),
          _buildGeneralLedgerTab(),
          _buildTrialBalanceTab(),
        ],
      ),
      // ─── زر الإجراءات السريعة ───
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showQuickActions(context),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('عملية مالية جديدة', style: TextStyle(fontWeight: FontWeight.bold)),
        heroTag: null,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 1. شجرة الحسابات (Chart of Accounts)
  // ══════════════════════════════════════════════════════════════
  Widget _buildChartOfAccountsTab() {
    return Consumer<LedgerProvider>(
      builder: (context, ledger, _) {
        final groupedAccounts = <String, List<Account>>{
          AccountType.asset: [],
          AccountType.liability: [],
          AccountType.equity: [],
          AccountType.revenue: [],
          AccountType.expense: [],
        };

        for (var account in ledger.accounts) {
          groupedAccounts[account.type]?.add(account);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildAccountGroup('الأصول (Assets)', groupedAccounts[AccountType.asset]!, Colors.blue, ledger),
            _buildAccountGroup('الخصوم (Liabilities)', groupedAccounts[AccountType.liability]!, Colors.red, ledger),
            _buildAccountGroup('حقوق الملكية (Equity)', groupedAccounts[AccountType.equity]!, Colors.green, ledger),
            _buildAccountGroup('الإيرادات (Revenues)', groupedAccounts[AccountType.revenue]!, Colors.purple, ledger),
            _buildAccountGroup('المصروفات (Expenses)', groupedAccounts[AccountType.expense]!, Colors.orange, ledger),
          ],
        );
      },
    );
  }

  Widget _buildAccountGroup(String title, List<Account> accounts, Color color, LedgerProvider ledger) {
    if (accounts.isEmpty) return const SizedBox.shrink();
    
    double groupTotal = 0;
    for (var acc in accounts) {
      groupTotal += ledger.getAccountBalance(acc.id);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ExpansionTile(
        initiallyExpanded: true,
        collapsedBackgroundColor: color.withOpacity(0.05),
        backgroundColor: color.withOpacity(0.02),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
        subtitle: Text('الإجمالي: ${groupTotal.toStringAsFixed(2)} ج', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
        children: accounts.map((acc) {
          final balance = ledger.getAccountBalance(acc.id);
          return ListTile(
            leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Text(acc.id, style: TextStyle(color: color, fontSize: 12))),
            title: Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text('${balance.toStringAsFixed(2)} ج', style: TextStyle(fontWeight: FontWeight.bold, color: balance >= 0 ? color : Colors.red, fontSize: 15)),
          );
        }).toList(),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 2. قيود اليومية (Journal Entries)
  // ══════════════════════════════════════════════════════════════
  Widget _buildJournalEntriesTab() {
    return Consumer<LedgerProvider>(
      builder: (context, ledger, _) {
        final entries = ledger.journalEntries;
        if (entries.isEmpty) {
          return const Center(child: Text('لا توجد قيود يومية مسجلة', style: TextStyle(color: Colors.grey, fontSize: 16)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: entries.length,
          itemBuilder: (ctx, i) {
            final entry = entries[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: const CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.compare_arrows, color: Colors.white)),
                title: Text(entry.description, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(DateFormat('yyyy-MM-dd HH:mm').format(entry.date), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                children: [
                  Container(
                    color: Colors.grey[50],
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Expanded(flex: 2, child: Text('الحساب', style: TextStyle(fontWeight: FontWeight.bold))),
                            Expanded(child: Text('مدين', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue))),
                            Expanded(child: Text('دائن', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                          ],
                        ),
                        const Divider(),
                        ...entry.lines.map((line) {
                          final account = ledger.accounts.firstWhere((a) => a.id == line.accountId, orElse: () => Account(id: '', name: 'مجهول', type: ''));
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(flex: 2, child: Text('${account.id} - ${account.name}', style: const TextStyle(fontSize: 12))),
                                Expanded(child: Text(line.debit > 0 ? line.debit.toStringAsFixed(2) : '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.blue))),
                                Expanded(child: Text(line.credit > 0 ? line.credit.toStringAsFixed(2) : '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.red))),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 3. دفتر الأستاذ (General Ledger / كشف حساب)
  // ══════════════════════════════════════════════════════════════
  Widget _buildGeneralLedgerTab() {
    return Consumer<LedgerProvider>(
      builder: (context, ledger, _) {
        List<Map<String, dynamic>> accountTransactions = [];
        double runningBalance = 0.0;
        Account? selectedAccount;

        if (_selectedAccountIdForLedger != null) {
          selectedAccount = ledger.accounts.firstWhere((a) => a.id == _selectedAccountIdForLedger);
          
          // تجميع الحركات من الأقدم للأحدث عشان نحسب الرصيد المتراكم
          final allEntries = ledger.journalEntries.reversed.toList();
          
          for (var entry in allEntries) {
            for (var line in entry.lines) {
              if (line.accountId == _selectedAccountIdForLedger) {
                // حساب الرصيد (مدين - دائن)
                runningBalance += (line.debit - line.credit);
                accountTransactions.add({
                  'date': entry.date,
                  'description': entry.description,
                  'debit': line.debit,
                  'credit': line.credit,
                  'balance': runningBalance,
                });
              }
            }
          }
          // عكس الترتيب تاني عشان نعرض الأحدث فوق
          accountTransactions = accountTransactions.reversed.toList();
        }

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'اختر الحساب لعرض الدفتر',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.search),
                ),
                value: _selectedAccountIdForLedger,
                items: ledger.accounts.map((acc) {
                  return DropdownMenuItem(value: acc.id, child: Text('${acc.id} - ${acc.name}'));
                }).toList(),
                onChanged: (val) => setState(() => _selectedAccountIdForLedger = val),
              ),
            ),
            if (selectedAccount != null)
               Container(
                 padding: const EdgeInsets.all(16),
                 color: Colors.teal[50],
                 child: Row(
                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                   children: [
                     const Text('الرصيد النهائي:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                     Text('${ledger.getAccountBalance(selectedAccount.id).toStringAsFixed(2)} ج', 
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.teal[800])),
                   ],
                 ),
               ),
            Expanded(
              child: accountTransactions.isEmpty
                  ? const Center(child: Text('اختر حساباً لعرض حركاته، أو لا توجد حركات'))
                  : ListView.builder(
                      itemCount: accountTransactions.length,
                      itemBuilder: (ctx, i) {
                        final tx = accountTransactions[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: ListTile(
                            title: Text(tx['description'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: Text(DateFormat('yyyy-MM-dd HH:mm').format(tx['date']), style: const TextStyle(fontSize: 11)),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (tx['debit'] > 0) Text('مدين: ${tx['debit'].toStringAsFixed(2)}', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12)),
                                if (tx['credit'] > 0) Text('دائن: ${tx['credit'].toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                                Text('رصيد: ${tx['balance'].toStringAsFixed(2)}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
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
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 4. ميزان المراجعة (Trial Balance)
  // ══════════════════════════════════════════════════════════════
  Widget _buildTrialBalanceTab() {
    return Consumer<LedgerProvider>(
      builder: (context, ledger, _) {
        double totalDebit = 0.0;
        double totalCredit = 0.0;
        List<Map<String, dynamic>> tbLines = [];

        for (var account in ledger.accounts) {
          // هنجيب الرصيد الخام (المدين - الدائن) للحساب من دفتر الأستاذ مباشرة
          double rawBal = 0.0;
          for (var entry in ledger.journalEntries) {
            for (var line in entry.lines) {
              if (line.accountId == account.id) {
                rawBal += (line.debit - line.credit);
              }
            }
          }

          // لو الرصيد صفر، منتجاهلوش لو حابب، بس الأفضل إخفاؤه للنظافة
          if (rawBal.abs() < 0.01) continue;

          double debitBal = rawBal > 0 ? rawBal : 0;
          double creditBal = rawBal < 0 ? rawBal.abs() : 0;

          totalDebit += debitBal;
          totalCredit += creditBal;

          tbLines.add({
            'account': account,
            'debit': debitBal,
            'credit': creditBal,
          });
        }

        final isBalanced = (totalDebit - totalCredit).abs() < 0.1;

        return Column(
          children: [
            // ── كارت الوزن ──
            Container(
              padding: const EdgeInsets.all(16),
              color: isBalanced ? Colors.green[50] : Colors.red[50],
              child: Row(
                children: [
                  Icon(isBalanced ? Icons.check_circle : Icons.warning, color: isBalanced ? Colors.green : Colors.red, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isBalanced ? 'الميزان متزن تماماً' : 'يوجد فرق في الميزان!', style: TextStyle(fontWeight: FontWeight.bold, color: isBalanced ? Colors.green[800] : Colors.red[800], fontSize: 16)),
                        Text('إجمالي المدين: ${totalDebit.toStringAsFixed(2)} | إجمالي الدائن: ${totalCredit.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // ── هيدر الجدول ──
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.grey[200],
              child: const Row(
                children: [
                  Expanded(flex: 2, child: Text('الحساب', style: TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(child: Text('مدين (Debit)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
                  Expanded(child: Text('دائن (Credit)', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            
            // ── سطور الميزان ──
            Expanded(
              child: ListView.builder(
                itemCount: tbLines.length,
                itemBuilder: (ctx, i) {
                  final line = tbLines[i];
                  final Account acc = line['account'];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black12))),
                    child: Row(
                      children: [
                        Expanded(flex: 2, child: Text('${acc.id} - ${acc.name}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                        Expanded(child: Text(line['debit'] > 0 ? line['debit'].toStringAsFixed(2) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))),
                        Expanded(child: Text(line['credit'] > 0 ? line['credit'].toStringAsFixed(2) : '-', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // ── الإجماليات تحت ──
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.teal[700],
              child: Row(
                children: [
                  const Expanded(flex: 2, child: Text('الإجمالي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                  Expanded(child: Text(totalDebit.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                  Expanded(child: Text(totalCredit.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════
  // قائمة الإجراءات السريعة
  // ══════════════════════════════════════════════════════════════
  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ماذا تريد أن تفعل؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                _buildQuickActionBtn(ctx, Icons.download_done, 'سند قبض', Colors.green, const AddReceiptScreen()),
                _buildQuickActionBtn(ctx, Icons.upload, 'سند صرف', Colors.red, const AddPaymentScreen()),
                _buildQuickActionBtn(ctx, Icons.account_balance_wallet_rounded, 'الخزينة', Colors.indigo, const TreasuryScreen()),
                _buildQuickActionBtn(ctx, Icons.money_off, 'مصروف', Colors.orange, const AddExpenseScreen()),
                _buildQuickActionBtn(ctx, Icons.business_center, 'أصول ثابتة', Colors.teal, const AssetsScreen()),
                _buildQuickActionBtn(ctx, Icons.pie_chart, 'تقارير مالية', Colors.blue, const FinanceReportsScreen()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionBtn(BuildContext ctx, IconData icon, String label, Color color, Widget screen) {
    return InkWell(
      onTap: () {
  Navigator.pop(ctx);
  Future.delayed(const Duration(milliseconds: 100), () {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    
  });
},
      borderRadius: BorderRadius.circular(12),
      
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}