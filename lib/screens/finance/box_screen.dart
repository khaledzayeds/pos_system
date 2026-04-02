// lib/screens/finance/box_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/box_transaction.dart';
import '../../providers/box_provider.dart';

import 'chart_of_accounts.dart';

class BoxScreen extends StatefulWidget {
  const BoxScreen({Key? key}) : super(key: key);

  @override
  State<BoxScreen> createState() => _BoxScreenState();
}

class _BoxScreenState extends State<BoxScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boxProvider = context.watch<BoxProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6FAFC),
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF546874)),
        title: const Text(
          'دفتر الأستاذ العام',
          style: TextStyle(
            color: Color(0xFF546874),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF8C9DA8),
          labelColor: const Color(0xFF546874),
          unselectedLabelColor: const Color(0xFF9BA6B0),
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.account_balance), text: 'ميزان المراجعة'),
            Tab(icon: Icon(Icons.menu_book), text: 'القيود اليومية'),
            Tab(icon: Icon(Icons.account_balance_wallet), text: 'حركات الصندوق'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ═══════ TAB 1: ميزان المراجعة ═══════
          _buildTrialBalanceTab(boxProvider),
          // ═══════ TAB 2: قيود اليومية ═══════
          _buildJournalEntriesTab(boxProvider),
          // ═══════ TAB 3: حركات الصندوق ═══════
          _buildCashMovementsTab(boxProvider),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════
  // TAB 1: ميزان المراجعة
  // ════════════════════════════════════════════════════════
  
  Widget _buildTrialBalanceTab(BoxProvider boxProvider) {
    final accountsData = <String, double>{};
    
    // جلب أرصدة كل الحسابات
    for (final code in Accounts.allAccountCodes) {
      accountsData[code] = boxProvider.getAccountBalance(code);
    }

    double totalAssets = 0;
    double totalLiabilities = 0;
    double totalEquity = 0;
    double totalRevenue = 0;
    double totalExpenses = 0;

    for (final entry in accountsData.entries) {
      final code = entry.key;
      final balance = entry.value;
      
      if (code.startsWith('1')) {
        totalAssets += balance;
      } else if (code.startsWith('2')) {
        totalLiabilities += balance;
      } else if (code.startsWith('3')) {
        totalEquity += balance;
      } else if (code.startsWith('4')) {
        totalRevenue += balance;
      } else if (code.startsWith('5') || code.startsWith('6')) {
        totalExpenses += balance;
      }
    }

    // الأرباح المحتجزة (الإيرادات - المصروفات)
    final retainedEarnings = totalRevenue - totalExpenses;
    final netEquity = totalEquity + retainedEarnings;
    final totalLiabAndEq = totalLiabilities + netEquity;
    
    final balanceDiff = (totalAssets - totalLiabAndEq).abs();
    final isBalanced = balanceDiff <= 0.5;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _balanceBanner(totalAssets, totalLiabAndEq, isBalanced),
          const SizedBox(height: 20),
          
          _section(
            title: 'الأصول',
            icon: Icons.account_balance,
            color: Colors.blue.shade700,
            rows: [
              _row('الصندوق', accountsData[Accounts.cash] ?? 0),
              _row('المخزون', accountsData[Accounts.inventory] ?? 0),
              _row('ذمم العملاء', accountsData[Accounts.accountsReceivable] ?? 0),
              _row('الأصول الثابتة', accountsData[Accounts.fixedAssets] ?? 0),
              if ((accountsData[Accounts.accumulatedDepreciation] ?? 0) != 0)
                _row('مجمع الإهلاك', -(accountsData[Accounts.accumulatedDepreciation] ?? 0)),
            ],
            total: totalAssets,
          ),
          
          const SizedBox(height: 16),
          
          _section(
            title: 'الخصوم',
            icon: Icons.receipt_long,
            color: Colors.red.shade700,
            rows: [
              _row('ذمم الموردين', accountsData[Accounts.accountsPayable] ?? 0),
              _row('القروض', accountsData[Accounts.loans] ?? 0),
            ],
            total: totalLiabilities,
          ),
          
          const SizedBox(height: 16),
          
          _section(
            title: 'حقوق الملكية والأرباح',
            icon: Icons.people_outline,
            color: Colors.green.shade700,
            rows: [
              _row('رأس مال الشركاء', accountsData[Accounts.partnersCapital] ?? 0),
              if ((accountsData[Accounts.partnersDrawings] ?? 0) != 0)
                _row('مسحوبات الشركاء', -(accountsData[Accounts.partnersDrawings] ?? 0)),
              _row('الأرصدة الافتتاحية', accountsData[Accounts.openingBalanceEquity] ?? 0),
              _row('إيرادات المبيعات', accountsData[Accounts.sales] ?? 0),
              _row('إيرادات أخرى', accountsData[Accounts.otherIncome] ?? 0),
              _row('تكلفة البضاعة', -(accountsData[Accounts.cogs] ?? 0)),
              _row('مصروفات عامة', -(accountsData[Accounts.generalExpenses] ?? 0)),
              const Divider(height: 24),
              _rowBold('صافي حقوق الملكية', netEquity),
            ],
            total: netEquity,
            hideTotal: true,
          ),
          
          const SizedBox(height: 24),
          _equationWidget(totalAssets, totalLiabilities, netEquity),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════
  // TAB 2: قيود اليومية
  // ════════════════════════════════════════════════════════

  Widget _buildJournalEntriesTab(BoxProvider boxProvider) {
    final journalEntries = <String, List<BoxTransaction>>{};
    for (var t in boxProvider.transactions) {
      final ref = t.referenceId ?? 'manual_${t.id}';
      journalEntries.putIfAbsent(ref, () => []).add(t);
    }

    final sortedEntries = journalEntries.entries.toList()
      ..sort((a, b) => b.value.first.date.compareTo(a.value.first.date));

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCE6EC)),
            boxShadow: const [
              BoxShadow(color: Color(0x11000000), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.menu_book, color: Color(0xFF8C9DA8), size: 24),
                  SizedBox(width: 12),
                  Text(
                    'سجل القيود المزدوجة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF546874)),
                  ),
                ],
              ),
              Text(
                '${sortedEntries.length} قيد',
                style: const TextStyle(fontSize: 14, color: Color(0xFF9BA6B0), fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        
        Expanded(
          child: sortedEntries.isEmpty
              ? _emptyWidget(Icons.receipt_long, 'لا توجد قيود مسجلة')
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sortedEntries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = sortedEntries[index];
                    final firstTx = entry.value.first;
                    
                    final totalDebit = entry.value
                        .where((t) => t.type == 'in')
                        .fold<double>(0, (s, t) => s + t.amount);
                        
                    final totalCredit = entry.value
                        .where((t) => t.type == 'out')
                        .fold<double>(0, (s, t) => s + t.amount);

                    return Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF5F8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _getJournalIcon(firstTx.source),
                            color: const Color(0xFF607985),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          firstTx.note ?? firstTx.source,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF455A64)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy - hh:mm a', 'ar').format(firstTx.date),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              children: [
                                // رؤوس الجدول
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 2, child: Text('الحساب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                      Expanded(child: Text('مدين', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue))),
                                      Expanded(child: Text('دائن', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.purple))),
                                    ],
                                  ),
                                ),
                                // بنود القيد
                                ...entry.value.map((tx) {
                                  final isDebit = tx.type == 'in';
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            '${tx.accountId} - ${Accounts.getAccountName(tx.accountId)}',
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            isDebit ? tx.amount.toStringAsFixed(2) : '-',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDebit ? Colors.blue.shade700 : Colors.grey),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            !isDebit ? tx.amount.toStringAsFixed(2) : '-',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: !isDebit ? Colors.purple.shade700 : Colors.grey),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                const Divider(height: 1),
                                // المجاميع
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: Row(
                                    children: [
                                      const Expanded(flex: 2, child: Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                      Expanded(
                                        child: Text(
                                          totalDebit.toStringAsFixed(2),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          totalCredit.toStringAsFixed(2),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.purple),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // TAB 3: حركات الصندوق (كاش)
  // ════════════════════════════════════════════════════════

  Widget _buildCashMovementsTab(BoxProvider boxProvider) {
    final cashTransactions = boxProvider.getByAccount(Accounts.cash);
    final cashBalance = boxProvider.getAccountBalance(Accounts.cash);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6B8E8E), Color(0xFF8C9DA8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Color(0x22000000), blurRadius: 15, offset: Offset(0, 8)),
            ],
          ),
          child: Column(
            children: [
              const Icon(Icons.account_balance_wallet, size: 48, color: Colors.white),
              const SizedBox(height: 12),
              const Text('الرصيد النقدي', style: TextStyle(color: Colors.white70, fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                '${cashBalance.toStringAsFixed(2)} ج.م',
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('حركات الصندوق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
              Text('${cashTransactions.length} حركة', style: const TextStyle(color: Color(0xFF9BA6B0), fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        
        Expanded(
          child: cashTransactions.isEmpty
              ? _emptyWidget(Icons.inbox, 'لا توجد حركات في الصندوق')
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: cashTransactions.length,
                  itemBuilder: (context, index) {
                    final tx = cashTransactions[index];
                    final isIncome = tx.type == 'in';
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isIncome ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                          child: Icon(
                            isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                            color: isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                        title: Text(
                          tx.note ?? tx.source,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy - hh:mm a', 'ar').format(tx.date),
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        trailing: Text(
                          '${isIncome ? '+' : '-'}${tx.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // Helpers & UI Widgets
  // ════════════════════════════════════════════════════════

  Widget _balanceBanner(double assets, double liabAndEq, bool isBalanced) {
    final diff = (assets - liabAndEq).abs();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isBalanced ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isBalanced ? Colors.green.shade300 : Colors.orange.shade300),
      ),
      child: Row(
        children: [
          Icon(
            isBalanced ? Icons.check_circle : Icons.info_outline,
            color: isBalanced ? Colors.green.shade700 : Colors.orange.shade700,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBalanced ? 'الميزانية متوازنة تماماً' : 'يوجد فرق: ${diff.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isBalanced ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
                Text(
                  'وفقاً لمبدأ القيد المزدوج في دفتر الأستاذ',
                  style: TextStyle(
                    fontSize: 12,
                    color: isBalanced ? Colors.green.shade700 : Colors.orange.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> rows,
    required double total,
    bool hideTotal = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ...rows,
                if (!hideTotal) ...[
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
                      Text(
                        total.toStringAsFixed(2),
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: color),
                      ),
                    ],
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, double value) {
    if (value == 0) return const SizedBox.shrink(); // إخفاء الحسابات الصفرية
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF546874), fontWeight: FontWeight.w600)),
          Text(
            value < 0 ? '(${value.abs().toStringAsFixed(2)})' : value.toStringAsFixed(2),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: value < 0 ? Colors.red.shade700 : const Color(0xFF455A64),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowBold(String label, double value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
          Text(
            value < 0 ? '(${value.abs().toStringAsFixed(2)})' : value.toStringAsFixed(2),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: value < 0 ? Colors.red.shade700 : Colors.green.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _equationWidget(double assets, double liab, double equity) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF455A64), // لون داكن أنيق يتماشى مع الثيم
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Text('معادلة الميزانية العمومية', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _eqItem('الأصول', assets, Colors.blue.shade300),
              const Text('=', style: TextStyle(color: Colors.white, fontSize: 22)),
              _eqItem('الخصوم', liab, Colors.red.shade300),
              const Text('+', style: TextStyle(color: Colors.white, fontSize: 22)),
              _eqItem('حقوق الملكية', equity, Colors.green.shade300),
            ],
          ),
        ],
      ),
    );
  }

  Widget _eqItem(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: color.withOpacity(0.9), fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value.toStringAsFixed(0),
          style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  IconData _getJournalIcon(String source) {
    switch (source) {
      case 'sale': return Icons.sell_outlined;
      case 'purchase': return Icons.shopping_cart_outlined;
      case 'expense': return Icons.payments_outlined;
      case 'payment': return Icons.receipt_long_outlined;
      case 'opening_balance': return Icons.account_balance_wallet_outlined;
      default: return Icons.compare_arrows_outlined;
    }
  }

  Widget _emptyWidget(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 70, color: const Color(0xFFDCE6EC)),
          const SizedBox(height: 12),
          Text(msg, style: const TextStyle(fontSize: 16, color: Color(0xFF9BA6B0), fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}