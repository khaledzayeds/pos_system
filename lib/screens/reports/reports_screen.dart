// lib/screens/reports/reports_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../models/accounting_models.dart';
import 'aging_report_screen.dart';
import 'cash_flow_report_screen.dart';
import 'financial_summary_screen.dart';
import 'inventory_movement_report_screen.dart';
import 'profit_dashboard_screen.dart';
import 'trial_balance_screen.dart';

// ══════════════════════════════════════════════════════════
// ثيم البرنامج الأصلي (الثلجي)
// ══════════════════════════════════════════════════════════
const _kBg      = Color(0xFFF6FAFC);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF546874);
const _kText2   = Color(0xFF8C9DA8);
const _kGreen   = Color(0xFF27AE60);
const _kRed     = Color(0xFFE74C3C);
const _kBlue    = Color(0xFF2980B9);
const _kGold    = Color(0xFFF39C12);

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;

  DateTime _fromDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _toDate   = DateTime.now();
  int      _touchedBar = -1;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  double _calc(List<Account> accounts, LedgerProvider ledger) {
    double total = 0;
    for (var acc in accounts) {
      double d = 0, c = 0;
      for (var entry in ledger.journalEntries) {
        if (entry.date.isBefore(_fromDate) ||
            entry.date.isAfter(_toDate.add(const Duration(days: 1)))) continue;
        for (var line in entry.lines) {
          if (line.accountId == acc.id) { d += line.debit; c += line.credit; }
        }
      }
      total += (acc.type == AccountType.asset || acc.type == AccountType.expense)
          ? (d - c) : (c - d);
    }
    return total;
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _fromDate : _toDate,
      firstDate:   isFrom ? DateTime(2020) : _fromDate,
      lastDate:    isFrom ? _toDate : DateTime.now(),
      locale: const Locale('ar'),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _kText1, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) _fromDate = picked; else _toDate = picked;
      _animCtrl.forward(from: 0);
    });
  }

  String _fmtDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  String _fmtNum(double v) {
    if (v.abs() >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}م';
    if (v.abs() >= 1000)    return '${(v / 1000).toStringAsFixed(1)}ك';
    return v.toStringAsFixed(0); // شلنا الكسور عشان نصغر حجم الرقم ويبقى أشيك
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: _kText1),
        title: const Text('لوحة التقارير المالية',
            style: TextStyle(
              color: _kText1, fontWeight: FontWeight.bold,
              fontSize: 16, fontFamily: 'Cairo', // تصغير الخط درجة
            )),
      ),
      body: Consumer<LedgerProvider>(
        builder: (context, ledger, _) {
          final revenues = ledger.accounts.where((a) => a.type == AccountType.revenue).toList();
          final expenses = ledger.accounts.where((a) => a.type == AccountType.expense).toList();
          final assets   = ledger.accounts.where((a) => a.type == AccountType.asset).toList();

          final totalRevenue = _calc(revenues, ledger);
          final totalExpense = _calc(expenses, ledger);
          final totalAssets  = _calc(assets, ledger);
          final netProfit    = totalRevenue - totalExpense;
          final margin = totalRevenue > 0
              ? (netProfit / totalRevenue * 100).clamp(-999.0, 999.0)
              : 0.0;

          return FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24), // تقليل الـ Padding الخارجي
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  // ── فلتر من / إلى ──
                  _DateRangeFilter(
                    fromDate: _fromDate, toDate: _toDate,
                    onFromTap: () => _pickDate(true),
                    onToTap:   () => _pickDate(false),
                    fmtDate: _fmtDate,
                  ),
                  const SizedBox(height: 12),

                  // ── KPI Cards ──
                  isDesktop
                      ? Row(children: [
                          Expanded(child: _KpiCard(label: 'الإيرادات',      value: totalRevenue, color: _kGreen, icon: Icons.trending_up_rounded,     fmtNum: _fmtNum)),
                          const SizedBox(width: 8),
                          Expanded(child: _KpiCard(label: 'المصروفات',      value: totalExpense, color: _kRed,   icon: Icons.trending_down_rounded,   fmtNum: _fmtNum)),
                          const SizedBox(width: 8),
                          Expanded(child: _KpiCard(label: 'صافي الربح',    value: netProfit,    color: netProfit >= 0 ? _kBlue : _kRed, icon: Icons.account_balance_rounded, fmtNum: _fmtNum)),
                          const SizedBox(width: 8),
                          Expanded(child: _KpiCard(label: 'إجمالي الأصول', value: totalAssets,  color: _kGold,  icon: Icons.savings_rounded,         fmtNum: _fmtNum)),
                        ])
                      : Column(children: [
                          Row(children: [
                            Expanded(child: _KpiCard(label: 'الإيرادات', value: totalRevenue, color: _kGreen, icon: Icons.trending_up_rounded,   fmtNum: _fmtNum)),
                            const SizedBox(width: 8),
                            Expanded(child: _KpiCard(label: 'المصروفات', value: totalExpense, color: _kRed,   icon: Icons.trending_down_rounded, fmtNum: _fmtNum)),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(child: _KpiCard(label: 'صافي الربح', value: netProfit,   color: netProfit >= 0 ? _kBlue : _kRed, icon: Icons.account_balance_rounded, fmtNum: _fmtNum)),
                            const SizedBox(width: 8),
                            Expanded(child: _KpiCard(label: 'الأصول',     value: totalAssets, color: _kGold,  icon: Icons.savings_rounded, fmtNum: _fmtNum)),
                          ]),
                        ]),
                  const SizedBox(height: 10),

                  // ── هامش الربح ──
                  _MarginBar(margin: margin.toDouble()),
                  const SizedBox(height: 10),

                  // ── Bar Chart ──
                  _BarChartCard(
                    revenue: totalRevenue, expense: totalExpense, profit: netProfit,
                    touchedIndex: _touchedBar,
                    onTouch: (i) => setState(() => _touchedBar = i),
                    fmtNum: _fmtNum,
                  ),
                  const SizedBox(height: 10),

                  // ── Donut ──
                  if (totalRevenue > 0 || totalExpense > 0) ...[
                    _DonutCard(revenue: totalRevenue, expense: totalExpense, fmtNum: _fmtNum),
                    const SizedBox(height: 14),
                  ],

                  // ── عنوان التقارير ──
                  Row(children: [
                    Container(width: 3, height: 14,
                        decoration: BoxDecoration(color: _kText1, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 6),
                    const Text('التقارير التفصيلية',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _kText1, fontFamily: 'Cairo')),
                  ]),
                  const SizedBox(height: 10),

                  // ── كروت التقارير ──
                  _ReportsGrid(isDesktop: isDesktop),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
// Date Range Filter
// ══════════════════════════════════════════════════════════
class _DateRangeFilter extends StatelessWidget {
  const _DateRangeFilter({
    required this.fromDate, required this.toDate,
    required this.onFromTap, required this.onToTap,
    required this.fmtDate,
  });
  final DateTime fromDate, toDate;
  final VoidCallback onFromTap, onToTap;
  final String Function(DateTime) fmtDate;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // تقليل البادينج
        decoration: BoxDecoration(
          color: _kSurface, borderRadius: BorderRadius.circular(10), // حواف أنعم
          border: Border.all(color: _kBorder),
          boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 4, offset: Offset(0, 2))], // ظل أخف
        ),
        child: Row(children: [
          const Icon(Icons.date_range_rounded, color: _kText2, size: 16),
          const SizedBox(width: 8),
          const Text('من', style: TextStyle(fontSize: 11, color: _kText2, fontFamily: 'Cairo')),
          const SizedBox(width: 6),
          Expanded(child: _DateChip(label: fmtDate(fromDate), onTap: onFromTap)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('إلى', style: TextStyle(fontSize: 11, color: _kText2, fontFamily: 'Cairo')),
          ),
          Expanded(child: _DateChip(label: fmtDate(toDate), onTap: onToTap)),
        ]),
      );
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.onTap});
  final String label; final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF5F8), borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _kBorder),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _kText1, fontFamily: 'Cairo')),
            const SizedBox(width: 2),
            const Icon(Icons.expand_more_rounded, color: _kText2, size: 13),
          ]),
        ),
      );
}

// ══════════════════════════════════════════════════════════
// KPI Card
// ══════════════════════════════════════════════════════════
class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, required this.color, required this.icon, required this.fmtNum});
  final String label; final double value; final Color color; final IconData icon;
  final String Function(double) fmtNum;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10), // تصغير البادينج جداً
        decoration: BoxDecoration(
          color: _kSurface, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kBorder),
          boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Icon(icon, color: color, size: 14)), // أيقونة أصغر
            Container(width: 4, height: 4, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 6),
          Text(fmtNum(value), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color, fontFamily: 'Cairo')), // رقم أصغر وأشيك
          Text(label, style: const TextStyle(fontSize: 9, color: _kText2, fontFamily: 'Cairo')),
        ]),
      );
}

// ══════════════════════════════════════════════════════════
// Margin Bar
// ══════════════════════════════════════════════════════════
class _MarginBar extends StatelessWidget {
  const _MarginBar({required this.margin});
  final double margin;

  @override
  Widget build(BuildContext context) {
    final color = margin >= 0 ? _kGreen : _kRed;
    final pct   = (margin.abs() / 100).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _kSurface, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
        boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('هامش الربح الصافي', style: TextStyle(fontSize: 10, color: _kText2, fontFamily: 'Cairo')),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(value: pct, minHeight: 4, // شريط أرفع
                  backgroundColor: const Color(0xFFEFF5F8),
                  valueColor: AlwaysStoppedAnimation<Color>(color))),
        ])),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text('${margin >= 0 ? '+' : ''}${margin.toStringAsFixed(1)}%',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color, fontFamily: 'Cairo')),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
// Bar Chart
// ══════════════════════════════════════════════════════════
class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.revenue, required this.expense, required this.profit, required this.touchedIndex, required this.onTouch, required this.fmtNum});
  final double revenue, expense, profit; final int touchedIndex;
  final ValueChanged<int> onTouch; final String Function(double) fmtNum;

  @override
  Widget build(BuildContext context) {
    final vals   = [revenue, expense, profit.abs()];
    final colors = [_kGreen, _kRed, profit >= 0 ? _kBlue : _kRed];
    final labels = ['الإيرادات', 'المصروفات', 'الربح'];
    final maxY   = (vals.reduce((a, b) => a > b ? a : b) * 1.25).clamp(1.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(12), // تصغير
      decoration: BoxDecoration(
        color: _kSurface, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
        boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('ملخص المالية', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText1, fontFamily: 'Cairo')),
          Icon(Icons.bar_chart_rounded, color: _kText2, size: 16),
        ]),
        const SizedBox(height: 12),
        SizedBox(height: 140, child: BarChart(BarChartData( // ارتفاع أصغر
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            enabled: true,
            touchCallback: (_, resp) => onTouch(resp?.spot?.touchedBarGroupIndex ?? -1),
            touchTooltipData: BarTouchTooltipData(
              tooltipBgColor: const Color(0xFF2C3E50).withOpacity(0.9),
              tooltipRoundedRadius: 6,
              getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                '${labels[gi]}\n${vals[gi].toStringAsFixed(0)} ج',
                TextStyle(color: colors[gi], fontWeight: FontWeight.bold, fontSize: 10, fontFamily: 'Cairo'),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox();
                  return Padding(padding: const EdgeInsets.only(top: 4),
                      child: Text(labels[i], style: const TextStyle(fontSize: 9, color: _kText2, fontFamily: 'Cairo')));
                })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32,
                getTitlesWidget: (v, _) {
                  if (v == 0) return const SizedBox();
                  return Text(fmtNum(v), style: const TextStyle(fontSize: 8, color: _kText2, fontFamily: 'Cairo'));
                })),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => const FlLine(color: _kBorder, strokeWidth: 0.8, dashArray: [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(3, (i) {
            final touched = touchedIndex == i;
            return BarChartGroupData(x: i, barRods: [BarChartRodData(
              toY: vals[i] == 0 ? 0.5 : vals[i],
              color: touched ? colors[i] : colors[i].withOpacity(0.7),
              width: touched ? 20 : 16, // عواميد أرفع
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: const Color(0xFFEFF5F8)),
            )]);
          }),
        ))),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════
// Donut Card
// ══════════════════════════════════════════════════════════
class _DonutCard extends StatefulWidget {
  const _DonutCard({required this.revenue, required this.expense, required this.fmtNum});
  final double revenue, expense; final String Function(double) fmtNum;
  @override State<_DonutCard> createState() => _DonutCardState();
}

class _DonutCardState extends State<_DonutCard> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final total = widget.revenue + widget.expense;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kSurface, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
        boxShadow: const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('توزيع النقدية',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _kText1, fontFamily: 'Cairo')),
        const SizedBox(height: 12),
        Row(children: [
          SizedBox(width: 90, height: 90, child: PieChart(PieChartData( // دونات أصغر
            sectionsSpace: 2, centerSpaceRadius: 28, startDegreeOffset: -90,
            pieTouchData: PieTouchData(touchCallback: (_, resp) =>
                setState(() => _touched = resp?.touchedSection?.touchedSectionIndex ?? -1)),
            sections: [
              PieChartSectionData(value: widget.revenue, color: _kGreen, radius: _touched == 0 ? 24 : 20, title: ''),
              PieChartSectionData(value: widget.expense, color: _kRed,   radius: _touched == 1 ? 24 : 20, title: ''),
            ],
          ))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _LegendRow(color: _kGreen, label: 'الإيرادات', value: widget.revenue, pct: total > 0 ? widget.revenue / total * 100 : 0, fmtNum: widget.fmtNum),
            const SizedBox(height: 10),
            _LegendRow(color: _kRed,   label: 'المصروفات', value: widget.expense, pct: total > 0 ? widget.expense / total * 100 : 0, fmtNum: widget.fmtNum),
          ])),
        ]),
      ]),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label, required this.value, required this.pct, required this.fmtNum});
  final Color color; final String label; final double value, pct; final String Function(double) fmtNum;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 10, color: _kText2, fontFamily: 'Cairo')),
        ]),
        const SizedBox(height: 2),
        Text('${fmtNum(value)} ج', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color, fontFamily: 'Cairo')),
        const SizedBox(height: 2),
        ClipRRect(borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: pct / 100, minHeight: 3,
                backgroundColor: const Color(0xFFEFF5F8),
                valueColor: AlwaysStoppedAnimation<Color>(color.withOpacity(0.7)))),
      ]);
}

// ══════════════════════════════════════════════════════════
// Reports Grid – 3 في صف = أصغر وأشيك
// ══════════════════════════════════════════════════════════
// ══════════════════════════════════════════════════════════
// Reports Grid – 3 في صف = أصغر وأشيك
// ══════════════════════════════════════════════════════════
class _ReportsGrid extends StatelessWidget {
  const _ReportsGrid({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    // 🔴 شيلنا الـ const من النفيجيشن عشان المترجم ميعملش كراش
    final items = [
      _RItem('المركز المالي',  Icons.balance_rounded,       const Color(0xFF2980B9), 'ميزانية الأصول',   () => Navigator.push(context, MaterialPageRoute(builder: (_) => FinancialSummaryScreen()))),
      _RItem('أرباح وخسائر',   Icons.analytics_rounded,     const Color(0xFF8E44AD), 'قائمة الدخل',      () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfitDashboardScreen()))),
      _RItem('حركة الصندوق',   Icons.point_of_sale_rounded, _kGold,                  'كاش فلو',          () => Navigator.push(context, MaterialPageRoute(builder: (_) => CashFlowReportScreen()))),
      _RItem('ميزان المراجعة', Icons.fact_check_rounded,    _kGreen,                 'التوازن المحاسبي', ()=>Navigator.push(context, MaterialPageRoute(builder: (_) => TrialBalanceScreen()))),
      _RItem('حركة المخزون',   Icons.inventory_2_rounded,   const Color(0xFFD35400), 'تتبع الكميات',     () => Navigator.push(context, MaterialPageRoute(builder: (_) => InventoryMovementReportScreen()))),
      _RItem('اعمار الديون',   Icons.schedule_rounded,      const Color(0xFF16A085), 'اعمار الديون ', () => Navigator.push(context, MaterialPageRoute(builder: (_) => AgingReportScreen()))),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 4 : 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.15, 
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => _RCard(item: items[i]),
    );
  }
}

class _RItem {
  // 🔴 شيلنا الـ const من هنا كمان للضمان
  _RItem(this.title, this.icon, this.color, this.sub, this.onTap);
  final String title, sub; final IconData icon; final Color color; final VoidCallback? onTap;
}

class _RCard extends StatelessWidget {
  const _RCard({required this.item});
  final _RItem item;

  @override
  Widget build(BuildContext context) {
    final locked = item.onTap == null;
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: locked ? _kSurface : item.color.withOpacity(0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: locked ? _kBorder : item.color.withOpacity(0.2)),
          boxShadow: const [BoxShadow(color: Color(0x03000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Container(padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: item.color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                child: Icon(item.icon, color: item.color, size: 14)),
            Icon(locked ? Icons.lock_outline_rounded : Icons.chevron_left_rounded,
                color: locked ? _kBorder : item.color, size: 12),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                color: locked ? _kText2 : _kText1, fontFamily: 'Cairo')),
            Text(item.sub, style: const TextStyle(fontSize: 8, color: _kText2, fontFamily: 'Cairo')),
          ]),
        ]),
      ),
    );
  }
}

