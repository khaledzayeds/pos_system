import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/accounting_models.dart';
import '../../providers/ledger_provider.dart';

// ── ألوان الثيم (متناسقة مع باقي النظام) ──
const _kBg = Color(0xFFF3F8FB);
const _kCardBg = Color(0xFFF8FBFD);
const _kBorder = Color(0xFFDCE6EC);
const _kAccent = Color(0xFF5C7C8A);
const _kHeaderBg = Color(0xFFEAF3F7);

class TreasuryScreen extends StatefulWidget {
  const TreasuryScreen({super.key});

  @override
  State<TreasuryScreen> createState() => _TreasuryScreenState();
}

class _TreasuryScreenState extends State<TreasuryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('الخزينة والتحويلات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: _kHeaderBg,
        foregroundColor: const Color(0xFF546874),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: _kAccent,
          unselectedLabelColor: Colors.grey.shade500,
          indicatorColor: _kAccent,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'الخزن والمحافظ', icon: Icon(Icons.account_balance_wallet_outlined)),
            Tab(text: 'تحويل داخلي', icon: Icon(Icons.sync_alt)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _WalletsTab(),
          _TransferTab(),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 1. تاب الخزن والمحافظ (Wallets Tab)
// ══════════════════════════════════════════════════════════════
class _WalletsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LedgerProvider>();
    
    // التريك هنا: بنفلتر الحسابات عشان نجيب الأصول (النقدية) ونستبعد المخزون والعملاء والأصول الثابتة
    final safeAccounts = ledger.accounts.where((acc) => 
      acc.type == AccountType.asset && 
      !['1020', '1030', '1040'].contains(acc.id)
    ).toList();

    // حساب إجمالي النقدية في المحل كله
    final totalCash = safeAccounts.fold(0.0, (sum, acc) => sum + ledger.getAccountBalance(acc.id));

    return Column(
      children: [
        // كارت الإجمالي
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF5C7C8A), Color(0xFF7A9BAA)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: _kAccent.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('إجمالي النقدية والمحافظ', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  SizedBox(height: 4),
                  Text('السيولة المتاحة حالياً', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              Text('${totalCash.toStringAsFixed(2)} ج', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
            ],
          ),
        ),
        
        // زرار إضافة خزنة جديدة
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showAddWalletDialog(context),
              icon: const Icon(Icons.add_card),
              label: const Text('إضافة خزنة أو محفظة جديدة (مثال: فودافون كاش)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kAccent,
                side: const BorderSide(color: _kAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // لستة الخزن
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: safeAccounts.length,
            itemBuilder: (context, index) {
              final acc = safeAccounts[index];
              final balance = ledger.getAccountBalance(acc.id);
              
              return Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: _kBorder)),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: _kAccent.withOpacity(0.1),
                    child: const Icon(Icons.account_balance_wallet, color: _kAccent),
                  ),
                  title: Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(acc.id == '1010' ? 'الخزينة الرئيسية' : 'محفظة فرعية', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  trailing: Text('${balance.toStringAsFixed(2)} ج', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _kAccent)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddWalletDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة محفظة مالية'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'اسم المحفظة (مثال: ماكينة فوري)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kAccent),
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              // بنعمل ID جديد يبدأ بـ 101 عشان السيستم يفهم إنه نقدية
              final newId = '101_${const Uuid().v4().substring(0, 5)}'; 
              
              // التريك هنا إننا بنضيف حساب جديد في شجرة الحسابات مباشرة
              // بس هنحتاج نفتح ملف ledger_provider.dart ونضيف دالة صغيرة اسمها addAccount
              // هنكتبها تحت الكود ده.
              context.read<LedgerProvider>().addAccount(
                Account(id: newId, name: nameCtrl.text.trim(), type: AccountType.asset, isSystem: false)
              );
              Navigator.pop(ctx);
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// 2. تاب التحويلات النقدية الداخلية (Transfer Tab)
// ══════════════════════════════════════════════════════════════
class _TransferTab extends StatefulWidget {
  @override
  State<_TransferTab> createState() => _TransferTabState();
}

class _TransferTabState extends State<_TransferTab> {
  String? _fromAccountId;
  String? _toAccountId;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final ledger = context.watch<LedgerProvider>();
    final safeAccounts = ledger.accounts.where((a) => a.type == AccountType.asset && !['1020', '1030', '1040'].contains(a.id)).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('نقل الأموال بين الخزن', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
            const SizedBox(height: 8),
            const Text('استخدم هذه الشاشة لنقل السيولة من الدرج للبنك أو شحن أرصدة الماكينات.', style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 24),

            // محول من
            DropdownButtonFormField<String>(
              decoration: _inputDec('سحب من محفظة (المصدر)', Icons.arrow_upward),
              value: _fromAccountId,
              items: safeAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} (متاح: ${ledger.getAccountBalance(a.id).toStringAsFixed(0)} ج)'))).toList(),
              onChanged: (v) => setState(() => _fromAccountId = v),
            ),
            const SizedBox(height: 16),

            // محول إلى
            DropdownButtonFormField<String>(
              decoration: _inputDec('إيداع إلى محفظة (الوجهة)', Icons.arrow_downward),
              value: _toAccountId,
              items: safeAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
              onChanged: (v) => setState(() => _toAccountId = v),
            ),
            const SizedBox(height: 16),

            // المبلغ
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: _inputDec('المبلغ المراد تحويله', Icons.attach_money),
            ),
            const SizedBox(height: 16),

            // الملاحظات
            TextField(
              controller: _noteCtrl,
              decoration: _inputDec('البيان / ملاحظات التحويل', Icons.notes),
              maxLines: 2,
            ),
            const SizedBox(height: 32),

            // زر الحفظ
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : () async {
                  if (_fromAccountId == null || _toAccountId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار الخزن')));
                    return;
                  }
                  if (_fromAccountId == _toAccountId) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يمكن التحويل لنفس الخزنة')));
                    return;
                  }
                  final amount = double.tryParse(_amountCtrl.text) ?? 0;
                  if (amount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('المبلغ غير صحيح')));
                    return;
                  }
                  
                  final balance = ledger.getAccountBalance(_fromAccountId!);
                  if (amount > balance) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرصيد في الخزنة المصدر لا يكفي!')));
                    return;
                  }

                  setState(() => _isSaving = true);
                  
                  try {
                    await ledger.postMoneyTransfer(
                      fromAccountId: _fromAccountId!,
                      toAccountId: _toAccountId!,
                      amount: amount,
                      note: _noteCtrl.text.isNotEmpty ? _noteCtrl.text : 'تحويل داخلي',
                    );
                    
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم التحويل بنجاح!'), backgroundColor: Colors.green));
                      setState(() {
                        _amountCtrl.clear();
                        _noteCtrl.clear();
                        _fromAccountId = null;
                        _toAccountId = null;
                      });
                    }
                  } catch(e) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
                  } finally {
                    if (mounted) setState(() => _isSaving = false);
                  }
                },
                icon: _isSaving ? const SizedBox() : const Icon(Icons.sync, color: Colors.white),
                label: Text(_isSaving ? 'جاري التحويل...' : 'تأكيد التحويل النقدي', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _kAccent),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: const Color(0xFFF8FBFD),
    );
  }
}