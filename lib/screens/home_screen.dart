// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';

import '../providers/ledger_provider.dart';
import '../providers/settings_provider.dart';

import '../settings/partners_settings_screen.dart';
import 'purchases/add_purchase_screen.dart';
import 'Sales/add_sale_screen.dart';
import 'finance/add_receipt_screen.dart';
import 'finance/add_payment_screen.dart';
import 'finance/add_expense_screen.dart';
import 'reports/cash_flow_report_screen.dart';

// ── ألوان الثيم التلجي ──
const _kBg = Color(0xFFF3F8FB);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder = Color(0xFFDCE6EC);
const _kText1 = Color(0xFF37474F);
const _kText2 = Color(0xFF78909C);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Consumer2<LedgerProvider, SettingsProvider>(
          builder: (context, ledger, settings, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 800;
                return SingleChildScrollView(
                  padding: EdgeInsets.all(isDesktop ? 24 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. الترحيب ورصيد الصندوق
                      _buildWelcomeBanner(settings, ledger, isDesktop),
                      const SizedBox(height: 20),

                      // 2. إحصائيات اليوم (من القيود المحاسبية)
                      _buildTodayStats(ledger, isDesktop),
                      const SizedBox(height: 24),

                      // 3. دورة العمل (QuickBooks Style)
                      const Text('دورة العمل والتدفق النقدي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kText1)),
                      const SizedBox(height: 12),
                      _buildQuickBooksWorkflow(context, isDesktop),
                      const SizedBox(height: 24),

                      // 4. الإجراءات السريعة
                      const Text('الوصول السريع', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kText1)),
                      const SizedBox(height: 12),
                      _buildQuickActions(context, isDesktop),
                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 1. Welcome Banner
  // ════════════════════════════════════════════════════════════
  Widget _buildWelcomeBanner(SettingsProvider settings, LedgerProvider ledger, bool isDesktop) {
    final balance = ledger.getAccountBalance('1010'); // رصيد الصندوق من شجرة الحسابات
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE، d MMMM yyyy', 'ar').format(now);

    return Container(
      padding: EdgeInsets.all(isDesktop ? 20 : 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          Container(
            width: isDesktop ? 56 : 48,
            height: isDesktop ? 56 : 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.4)),
            ),
            child: settings.logoPath != null && settings.logoPath!.isNotEmpty
                ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(settings.logoPath!), fit: BoxFit.cover))
                : Icon(Icons.storefront, color: Colors.white, size: isDesktop ? 30 : 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.companyName.isEmpty ? 'أهلاً بك 👋' : 'أهلاً، ${settings.companyName}',
                  style: TextStyle(color: Colors.white, fontSize: isDesktop ? 18 : 16, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(dateStr, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 16 : 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('السيولة بالصندوق', style: TextStyle(color: Colors.white70, fontSize: 10)),
                const SizedBox(height: 2),
                Text('${NumberFormat('#,##0').format(balance)} ج', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 2. Today's Stats (من المحرك المالي)
  // ════════════════════════════════════════════════════════════
  Widget _buildTodayStats(LedgerProvider ledger, bool isDesktop) {
    double todaySales = 0;
    double todayPurchases = 0;
    double todayCogs = 0;
    double todayExp = 0;

    final today = DateTime.now();

    for (var entry in ledger.journalEntries) {
      if (entry.date.year == today.year && entry.date.month == today.month && entry.date.day == today.day) {
        for (var line in entry.lines) {
          if (line.accountId == '4010') todaySales += (line.credit - line.debit); // إيرادات المبيعات
          if (line.accountId == '5010') todayCogs += (line.debit - line.credit); // تكلفة المبيعات
          if (line.accountId == '6010') todayExp += (line.debit - line.credit); // المصروفات
          // مشتريات اليوم (زيادة المخزون من فواتير الشراء)
          if (entry.referenceType == 'purchase' && line.accountId == '1020') {
            todayPurchases += line.debit;
          }
        }
      }
    }

    final todayProfit = todaySales - todayCogs - todayExp;

    return GridView.count(
      crossAxisCount: isDesktop ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: isDesktop ? 2.2 : 1.8, // نسبة طول لعرض أفضل للموبايل
      children: [
        _buildStatCard('مبيعات اليوم', todaySales, Colors.green, Icons.trending_up),
        _buildStatCard('مشتريات اليوم', todayPurchases, Colors.orange, Icons.shopping_cart),
        _buildStatCard('مصروفات اليوم', todayExp, Colors.red, Icons.money_off),
        _buildStatCard('صافي ربح اليوم', todayProfit, todayProfit >= 0 ? Colors.blue : Colors.red, Icons.account_balance_wallet),
      ],
    );
  }

  Widget _buildStatCard(String label, double value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
        boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: _kText2), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    NumberFormat('#,##0.00').format(value),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 3. QuickBooks Style Workflow
  // ════════════════════════════════════════════════════════════
  Widget _buildQuickBooksWorkflow(BuildContext context, bool isDesktop) {
    final nodes = [
      _WfNode(icon: Icons.people, title: 'الشركاء', sub: 'رأس المال', color: Colors.purple, screen: const PartnersSettingsScreen()),
      _WfNode(icon: Icons.account_balance_wallet, title: 'الصندوق', sub: 'السيولة المتاحة', color: Colors.teal, screen: const CashFlowReportScreen()),
      _WfNode(icon: Icons.shopping_cart, title: 'المشتريات', sub: 'شراء بضاعة', color: Colors.orange, screen: const AddPurchaseScreen()),
      _WfNode(icon: Icons.point_of_sale, title: 'المبيعات', sub: 'بيع للعملاء', color: Colors.green, screen: const AddSaleScreen()),
    ];

    Widget buildNode(int index) {
      final node = nodes[index];
      Widget content = InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => node.screen)),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: isDesktop ? null : 115, // عرض ثابت للموبايل عشان ميتكسرش
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: _kSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: node.color.withOpacity(0.3), width: 1.5),
            boxShadow: [BoxShadow(color: node.color.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: node.color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(node.icon, color: node.color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(node.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: node.color), textAlign: TextAlign.center),
              const SizedBox(height: 2),
              Text(node.sub, style: const TextStyle(fontSize: 10, color: _kText2), textAlign: TextAlign.center),
            ],
          ),
        ),
      );

      return isDesktop ? Expanded(child: content) : content;
    }

    Widget buildArrow() {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Icon(Icons.arrow_back, color: Colors.grey.shade400, size: 20),
      );
    }

    Widget workflowRow = Row(
      mainAxisAlignment: isDesktop ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        buildNode(0), buildArrow(),
        buildNode(1), buildArrow(),
        buildNode(2), buildArrow(),
        buildNode(3),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _kBorder)),
      child: Column(
        children: [
          isDesktop
              ? workflowRow
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal, // سحب أفقي للموبايل
                  child: workflowRow,
                ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.info_outline, color: Colors.blue, size: 16),
                const SizedBox(width: 8),
                const Expanded( // Expanded لمنع كسر النص على الموبايل
                  child: Text(
                    'تتراكم في الحسابات، وتوزع على الشركاء يدوياً من شاشة الشركاء',
                    style: TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // 4. Quick Actions
  // ════════════════════════════════════════════════════════════
  Widget _buildQuickActions(BuildContext context, bool isDesktop) {
    final actions = [
      _QAction('بيع جديد', Icons.add_shopping_cart, Colors.green, const AddSaleScreen()),
      _QAction('شراء جديد', Icons.shopping_cart_checkout, Colors.orange, const AddPurchaseScreen()),
      _QAction('سند قبض', Icons.call_received, Colors.teal, const AddReceiptScreen()),
      _QAction('سند صرف', Icons.call_made, Colors.red, const AddPaymentScreen()),
      _QAction('مصروف', Icons.money_off, Colors.brown, const AddExpenseScreen()),
      _QAction('الشركاء', Icons.people, Colors.purple, const PartnersSettingsScreen()),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 6 : 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: isDesktop ? 1.1 : 0.95, // تعديل الارتفاع للموبايل
      ),
      itemCount: actions.length,
      itemBuilder: (_, i) {
        final a = actions[i];
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => a.screen)),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _kBorder)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(a.icon, color: a.color, size: 26),
                const SizedBox(height: 8),
                Text(a.title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _kText1), textAlign: TextAlign.center),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WfNode {
  final IconData icon;
  final String title;
  final String sub;
  final Color color;
  final Widget screen;
  _WfNode({required this.icon, required this.title, required this.sub, required this.color, required this.screen});
}

class _QAction {
  final String title;
  final IconData icon;
  final Color color;
  final Widget screen;
  _QAction(this.title, this.icon, this.color, this.screen);
}