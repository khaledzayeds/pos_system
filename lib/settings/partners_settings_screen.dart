import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/ledger_provider.dart';
import '../../providers/partners_provider.dart';
import '../../models/partner.dart';
import '../../models/accounting_models.dart';

// ألوان الثيم التلجي الشيك
const _kBg      = Color(0xFFF3F8FB);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF37474F);
const _kText2   = Color(0xFF78909C);
const _kGreen   = Color(0xFF2E7D32);
const _kRed     = Color(0xFFC62828);
const _kBlue    = Color(0xFF1565C0);
const _kPurple  = Color(0xFF6A1B9A);

class PartnersSettingsScreen extends StatelessWidget {
  const PartnersSettingsScreen({super.key});

  double _getPartnerCapital(String partnerId, LedgerProvider ledger) {
    double balance = 0;
    for (var entry in ledger.journalEntries) {
      for (var line in entry.lines) {
        if (line.accountId == '3010' && line.partyId == partnerId) {
          balance += (line.credit - line.debit);
        }
      }
    }
    return balance;
  }

  double _getUndistributedProfit(LedgerProvider ledger) {
    final revenues = ledger.accounts.where((a) => a.type == AccountType.revenue).toList();
    final expenses = ledger.accounts.where((a) => a.type == AccountType.expense).toList();
    double revTotal = 0, expTotal = 0, distributed = 0;

    for (var entry in ledger.journalEntries) {
      for (var line in entry.lines) {
        if (revenues.any((a) => a.id == line.accountId)) revTotal += (line.credit - line.debit);
        if (expenses.any((a) => a.id == line.accountId)) expTotal += (line.debit - line.credit);
        if (line.accountId == '3020') distributed += (line.debit - line.credit);
      }
    }
    return (revTotal - expTotal) - distributed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('إدارة رأس المال والشركاء', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.white,
        foregroundColor: _kText1,
        elevation: 0,
      ),
      body: Consumer2<PartnersProvider, LedgerProvider>(
        builder: (context, partnersProv, ledger, _) {
          final partners = partnersProv.partners;
          final totalCash = ledger.getAccountBalance('1010'); 
          final undistributedProfit = _getUndistributedProfit(ledger);
          
          double totalCapital = 0;
          for (var p in partners) {
            totalCapital += _getPartnerCapital(p.id, ledger);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildFinancialDashboard(totalCash, totalCapital, undistributedProfit, context, partners, ledger),
              const SizedBox(height: 24),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الشركاء وحقوق الملكية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kText1)),
                  TextButton.icon(
                    onPressed: () => _showAddPartnerDialog(context, partnersProv),
                    icon: const Icon(Icons.person_add, size: 18),
                    label: const Text('شريك جديد', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (partners.isEmpty)
                const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('لا يوجد شركاء. قم بإضافة شريك لبدء ضخ رأس المال.', style: TextStyle(color: _kText2))))
              else
                ...partners.map((p) => _buildPartnerCard(context, p, _getPartnerCapital(p.id, ledger), ledger)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFinancialDashboard(double cash, double capital, double profit, BuildContext context, List<Partner> partners, LedgerProvider ledger) {
    final isLoss = profit < 0; // 🔴 فحص الخسارة
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_kBlue, Color(0xFF1976D2)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x20000000), blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('نظرة عامة على رأس المال', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildDashItem('السيولة النقدية', cash, Icons.account_balance_wallet)),
              Container(width: 1, height: 40, color: Colors.white24),
              Expanded(child: _buildDashItem('إجمالي رأس المال', capital, Icons.business_center)),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(color: Colors.white24, height: 1)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isLoss ? 'خسائر غير محملة للشركاء' : 'أرباح غير موزعة (قابلة للتوزيع)', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text('${NumberFormat('#,##0.00').format(profit)} ج', style: TextStyle(color: isLoss ? Colors.redAccent : Colors.greenAccent, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              // 🔴 الزرار هيظهر لو فيه أرباح أو خسائر (المهم مش صفر)
              if (profit.abs() > 0.01 && partners.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () => _distributeProfitsDialog(context, profit, partners, ledger),
                  icon: Icon(isLoss ? Icons.warning_amber_rounded : Icons.pie_chart, size: 16),
                  label: Text(isLoss ? 'تحميل الخسارة' : 'توزيع الآن', style: const TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: isLoss ? _kRed : _kBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildDashItem(String title, double amount, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 24),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text('${NumberFormat('#,##0').format(amount)} ج', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _buildPartnerCard(BuildContext context, Partner partner, double currentCapital, LedgerProvider ledger) {
    final partnersProv = context.read<PartnersProvider>(); // عشان نستخدمه في المسح والتعديل

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(backgroundColor: _kPurple.withOpacity(0.1), child: Text(partner.name[0], style: const TextStyle(color: _kPurple, fontWeight: FontWeight.bold))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(partner.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kText1)),
                      Text('حصة الأرباح: ${partner.profitPercent}%', style: const TextStyle(fontSize: 11, color: _kText2)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('رصيد الشريك', style: TextStyle(fontSize: 10, color: _kText2)),
                    Text('${NumberFormat('#,##0.00').format(currentCapital)} ج', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kGreen)),
                  ],
                ),
                // 🔴 زرار الخيارات الجديد (تعديل / مسح)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: _kText2),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showEditPartnerDialog(context, partner, partnersProv);
                    } else if (value == 'delete') {
                      _confirmDeletePartner(context, partner, currentCapital, partnersProv);
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18, color: _kBlue), SizedBox(width: 8), Text('تعديل البيانات')])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: _kRed), SizedBox(width: 8), Text('مسح الشريك')])),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kBorder),
          Row(
            children: [
              Expanded(child: _actionBtn(Icons.business_center, 'رأس مال افتتاحي', Colors.orange.shade700, () => _showTransactionDialog(context, partner, ledger, type: 2))),
              Container(width: 1, height: 30, color: _kBorder),
              Expanded(child: _actionBtn(Icons.arrow_downward, 'ضخ سيولة', _kGreen, () => _showTransactionDialog(context, partner, ledger, type: 0))),
              Container(width: 1, height: 30, color: _kBorder),
              Expanded(child: _actionBtn(Icons.arrow_upward, 'سحب شخصي', _kRed, () => _showTransactionDialog(context, partner, ledger, type: 1))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  // type: 0 = ضخ سيولة كاش, 1 = سحب شخصي, 2 = رأس مال افتتاحي بضاعة
  void _showTransactionDialog(BuildContext context, Partner partner, LedgerProvider ledger, {required int type}) {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    
    String title = type == 0 ? 'ضخ سيولة نقدية' : type == 1 ? 'سحب شخصي' : 'إثبات رأس مال افتتاحي';
    Color btnColor = type == 0 ? _kGreen : type == 1 ? _kRed : Colors.orange.shade700;
    IconData icon = type == 0 ? Icons.arrow_downward : type == 1 ? Icons.arrow_upward : Icons.business_center;
    String hint = type == 0 ? '💡 الفلوس ستدخل الصندوق فوراً' : type == 1 ? '💡 الفلوس ستُخصم من الصندوق ورصيد الشريك' : '💡 لتسجيل البضاعة والأصول القديمة. لن تزيد السيولة في الدرج!';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Icon(icon, color: btnColor),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الشريك: ${partner.name}', style: const TextStyle(fontWeight: FontWeight.bold, color: _kText1)),
            const SizedBox(height: 16),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(labelText: 'المبلغ (ج)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), isDense: true),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(labelText: 'ملاحظة البيان', border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), isDense: true),
            ),
            const SizedBox(height: 12),
            Text(hint, style: const TextStyle(fontSize: 11, color: _kText2, height: 1.5)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: btnColor, foregroundColor: Colors.white),
            onPressed: () async {
              // 1. تنظيف الرقم من الفواصل وتحويله
              final cleanedText = amtCtrl.text.replaceAll(',', '');
              final amt = double.tryParse(cleanedText);
              
              if (amt == null || amt <= 0) return;

              // 🔴 الحل هنا: بنخلي السيستم يحسب رصيد الشريك في نفس اللحظة
              final currentCapital = _getPartnerCapital(partner.id, ledger);

              // 2. الضربة القاضية: منع السحب لو الرصيد سالب أو غير كافي
              if (type == 1) { // حالة السحب الشخصي
                if (currentCapital <= 0) {
                  Navigator.pop(ctx);
                  _showWarningDialog(context, 'عفواً، رصيد الشريك صفر أو بالسالب. لا يمكن إجراء سحب نقدي في هذه الحالة.');
                  return;
                }
                if (amt > currentCapital) {
                  Navigator.pop(ctx);
                  _showWarningDialog(context, 'المبلغ المطلوب سحبه ($amt ج) أكبر من رصيد الشريك الحالي (${currentCapital.toStringAsFixed(2)} ج).');
                  return;
                }
              }

              Navigator.pop(ctx);
              
              if (type == 0) {
                await ledger.postCapitalDeposit(partnerId: partner.id, partnerName: partner.name, amount: amt);
              } else if (type == 1) {
                await ledger.postCapitalWithdrawal(partnerId: partner.id, partnerName: partner.name, amount: amt, note: noteCtrl.text.isEmpty ? 'سحب شخصي' : noteCtrl.text);
              } else if (type == 2) {
                await ledger.postOpeningCapital(partnerId: partner.id, partnerName: partner.name, amount: amt);
              }
            },
            child: const Text('تأكيد العملية'),
          ),
        ],
      ),
    );
  }

 void _distributeProfitsDialog(BuildContext context, double totalProfit, List<Partner> partners, LedgerProvider ledger) {
    final isLoss = totalProfit < 0;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isLoss ? 'تحميل الخسائر' : 'توزيع الأرباح', style: TextStyle(fontWeight: FontWeight.bold, color: isLoss ? _kRed : _kText1)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الصافي: ${NumberFormat('#,##0.00').format(totalProfit)} ج', style: TextStyle(fontWeight: FontWeight.bold, color: isLoss ? _kRed : _kGreen)),
            const SizedBox(height: 12),
            Text(isLoss ? 'سيتم خصم الخسائر من رأس مال كل شريك كالتالي:' : 'سيتم إضافة الأرباح إلى رصيد كل شريك كالتالي:', style: const TextStyle(fontSize: 12, color: _kText2)),
            const SizedBox(height: 8),
            ...partners.map((p) {
              final share = totalProfit * (p.profitPercent / 100); // لو خسارة هيطلع الرقم سالب تلقائي
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${p.name} (${p.profitPercent}%)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(
                      '${isLoss ? '-' : '+'} ${NumberFormat('#,##0.00').format(share.abs())} ج', 
                      style: TextStyle(fontSize: 12, color: isLoss ? _kRed : _kBlue, fontWeight: FontWeight.bold)
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: isLoss ? _kRed : _kBlue, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              for (var p in partners) {
                final share = totalProfit * (p.profitPercent / 100); // بيبعت الرقم سالب للدفتر
                if (share.abs() > 0.01) {
                  await ledger.postProfitDistribution(partnerId: p.id, partnerName: p.name, amount: share);
                }
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isLoss ? 'تم تحميل الخسائر للشركاء بنجاح' : 'تم توزيع الأرباح بنجاح'), backgroundColor: isLoss ? _kRed : _kGreen));
              }
            },
            child: Text(isLoss ? 'تأكيد الخصم' : 'تأكيد التوزيع'),
          ),
        ],
      ),
    );
  }

  void _showAddPartnerDialog(BuildContext context, PartnersProvider prov) {
    final nameCtrl = TextEditingController();
    final pctCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة شريك جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الشريك')),
            const SizedBox(height: 8),
            TextField(controller: pctCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نسبة الأرباح (%)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final pct = double.tryParse(pctCtrl.text) ?? 0;
              if (name.isEmpty || pct <= 0) return;
              Navigator.pop(ctx);
              
              final p = Partner(id: prov.generateId(), name: name, profitPercent: pct, createdAt: DateTime.now());
              await prov.addPartner(p);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
  // ─── دالة تعديل بيانات الشريك ───
  void _showEditPartnerDialog(BuildContext context, Partner partner, PartnersProvider prov) {
    final nameCtrl = TextEditingController(text: partner.name);
    final pctCtrl = TextEditingController(text: partner.profitPercent.toString());
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل بيانات الشريك'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الشريك')),
            const SizedBox(height: 8),
            TextField(controller: pctCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نسبة الأرباح (%)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final pct = double.tryParse(pctCtrl.text) ?? 0;
              if (name.isEmpty || pct <= 0) return;
              Navigator.pop(ctx);
              
              partner.name = name;
              partner.profitPercent = pct;
              await prov.updatePartner(partner); // 🔴 بنفترض إنك عامل الدالة دي في الـ Provider
            },
            child: const Text('حفظ التعديلات'),
          ),
        ],
      ),
    );
  }

  // ─── دالة تأكيد المسح (والحماية المحاسبية) ───
  void _confirmDeletePartner(BuildContext context, Partner partner, double currentCapital, PartnersProvider prov) {
    // 🔴 الحماية المحاسبية: ممنوع مسح شريك ليه رصيد!
    if (currentCapital.abs() > 0.01) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(children: [Icon(Icons.warning, color: _kRed), SizedBox(width: 8), Text('لا يمكن الحذف')]),
          content: Text('الشريك "${partner.name}" له رصيد حالي بقيمة ${NumberFormat('#,##0.00').format(currentCapital)} ج.\n\nمحاسبياً لا يجوز حذف شريك له رصيد. الرجاء استخدام زر "سحب شخصي" لتصفية حسابه وجعله (صفر) أولاً قبل الحذف.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً، فهمت')),
          ],
        ),
      );
      return;
    }

    // لو رصيده صفر، نسمح بالمسح
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف', style: TextStyle(color: _kRed)),
        content: Text('هل أنت متأكد من حذف الشريك "${partner.name}" بشكل نهائي؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kRed, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              await prov.deletePartner(partner.id); // 🔴 بنفترض إنك عامل الدالة دي في الـ Provider
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الشريك بنجاح'), backgroundColor: _kGreen));
              }
            },
            child: const Text('نعم، احذف'),
          ),
        ],
      ),
    );
  }
  void _showWarningDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.warning_amber_rounded, color: Colors.orange), SizedBox(width: 8), Text('تنبيه هام')]),
        content: Text(message, style: const TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً')),
        ],
      ),
    );
  }
}