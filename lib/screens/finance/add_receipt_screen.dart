import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/customers_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/box_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/receipt_printer_service.dart';
import '../../widgets/searchable_party_picker.dart';
import 'package:intl/intl.dart';
import '../../providers/ledger_provider.dart';
import '../../models/payment.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

const _kBg      = Color(0xFFF3F8FB);
const _kCardBg  = Color(0xFFF8FBFD);
const _kBorder  = Color(0xFFDCE6EC);
const _kAccent  = Color(0xFF3A7D55);
const _kMuted   = Color(0xFF607985);

class AddReceiptScreen extends StatefulWidget {
  const AddReceiptScreen({super.key});

  @override
  State<AddReceiptScreen> createState() => _AddReceiptScreenState();
}

class _AddReceiptScreenState extends State<AddReceiptScreen> {
  final _formKey    = GlobalKey<FormState>();
  DateTime _date    = DateTime.now();
  String _partyType = 'customer';
  String? _selectedPartyId;
  String? _selectedPartyName;          // ← جديد
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();
  bool _saving = false;
  String? _savedPaymentId;
  String  _savedPartyName = '';
  double  _savedAmount    = 0;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _storeName() {
    final v = context.read<SettingsProvider>().companyName.trim();
    return v.isNotEmpty ? v : 'اسم المحل';
  }
  String _storePhone()   => context.read<SettingsProvider>().companyPhone.trim();
  String _storeAddress() => context.read<SettingsProvider>().companyAddress.trim();
  String _printerName() {
    final v = context.read<SettingsProvider>().printerName.trim();
    return v.isNotEmpty ? v : 'Microsoft Print to PDF';
  }
  String? _logoPath() {
    final p = context.read<SettingsProvider>().logoPath?.trim();
    return (p == null || p.isEmpty) ? null : p;
  }
  String _userName() {
    final v = context.read<SettingsProvider>().userName.trim();
    return v.isNotEmpty ? v : 'المستخدم';
  }

  double? get _selectedBalance {
    if (_selectedPartyId == null) return null;
    if (_partyType == 'customer') {
      return context.read<CustomersProvider>()
          .getCustomerById(_selectedPartyId!)?.balance;
    } else {
      return context.read<SuppliersProvider>()
          .getSupplierById(_selectedPartyId!)?.balance;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kAccent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'سند قبض نقدية',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── اختيار النوع ──────────────────────
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel(label: 'قبض من:', icon: Icons.call_received, color: _kAccent),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _PartyTypeButton(
                              label: 'عميل',
                              icon: Icons.person_outline,
                              value: 'customer',
                              groupValue: _partyType,
                              color: _kAccent,
                              onChanged: (v) => setState(() {
                                _partyType         = v!;
                                _selectedPartyId   = null;
                                _selectedPartyName = null;
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PartyTypeButton(
                              label: 'مورد',
                              icon: Icons.local_shipping_outlined,
                              value: 'supplier',
                              groupValue: _partyType,
                              color: _kAccent,
                              onChanged: (v) => setState(() {
                                _partyType         = v!;
                                _selectedPartyId   = null;
                                _selectedPartyName = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── بطاقة الرصيد ──────────────────────
                if (_selectedPartyId != null && _selectedPartyName != null) ...[
                  _BalanceBanner(
                    name:      _selectedPartyName!,
                    balance:   _selectedBalance ?? 0,
                    partyType: _partyType,
                  ),
                  const SizedBox(height: 12),
                ],

                // ── اختيار الطرف ──────────────────────
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionLabel(
                        label: _partyType == 'customer' ? 'العميل' : 'المورد',
                        icon: Icons.person_search_outlined,
                        color: _kAccent,
                      ),
                      const SizedBox(height: 10),
                      // ✅ SearchablePartyPicker بدل Dropdown
                      SearchablePartyPicker(
                        key:        ValueKey(_partyType),
                        partyType:  _partyType == 'customer'
                            ? PartyType.customer
                            : PartyType.supplier,
                        selectedId: _selectedPartyId,
                        label: _partyType == 'customer' ? 'ابحث عن عميل...' : 'ابحث عن مورد...',
                        onSelected: (id, name, balance) => setState(() {
                          _selectedPartyId   = id;
                          _selectedPartyName = name;
                        }),
                      ),
                      if (_saving == false && _selectedPartyId == null && _formKey.currentState != null)
                        const Padding(
                          padding: EdgeInsets.only(top: 6, right: 12),
                          child: Text('اختر الطرف',
                              style: TextStyle(color: Colors.red, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── بيانات السند ──────────────────────
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel(label: 'بيانات السند', icon: Icons.receipt_outlined, color: _kAccent),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _kBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, color: _kAccent, size: 18),
                              const SizedBox(width: 10),
                              Text(DateFormat('yyyy-MM-dd').format(_date),
                                  style: const TextStyle(fontSize: 14)),
                              const Spacer(),
                              const Text('تغيير', style: TextStyle(color: _kAccent, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'المبلغ المقبوض',
                          hintText: '0.00',
                          prefixIcon: const Icon(Icons.attach_money, color: _kAccent),
                          suffixText: 'ج',
                          filled: true,
                          fillColor: Colors.white,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBorder)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBorder)),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'أدخل المبلغ';
                          if (double.tryParse(v) == null || double.parse(v) <= 0) return 'مبلغ غير صحيح';
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _noteCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'ملاحظة (اختياري)',
                          prefixIcon: const Icon(Icons.notes_outlined, color: _kMuted),
                          filled: true,
                          fillColor: Colors.white,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBorder)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBorder)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── أزرار الحفظ والطباعة ──────────────
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(width: 18, height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.save_outlined, color: Colors.white),
                        label: Text(
                          _saving ? 'جاري الحفظ...' : 'حفظ السند',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                    if (_savedPaymentId != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _printVoucher,
                          icon: const Icon(Icons.print_outlined, color: Colors.white),
                          label: const Text('طباعة', style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueGrey.shade600,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  // ══════════════════════════════════════════════════════════════
  // دالة حفظ سند القبض (مربوطة بالمحرك المالي)
  // ══════════════════════════════════════════════════════════════
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPartyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('برجاء اختيار العميل!'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final amount = double.parse(_amountCtrl.text);
      final paymentId = const Uuid().v4();

      // 1. حفظ السند في قاعدة البيانات
      final newPayment = Payment(
        id: paymentId,
        date: _date,
        type: Payment.typeReceipt,
        partyType: Payment.partyCustomer,
        partyId: _selectedPartyId,
        method: Payment.methodCash,
        amount: amount,
        note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
      );
      await Hive.box<Payment>('payments').put(paymentId, newPayment);

      // 2. ترحيل القيد للمحرك المالي
      await context.read<LedgerProvider>().postReceipt(
        paymentId: paymentId,
        amount: amount,
        customerId: _selectedPartyId!,
        date: _date,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ تم حفظ سند القبض وتوجيه القيد بنجاح'), backgroundColor: Colors.green),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) Navigator.pop(context);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showPrintDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: _kCardBg,
        title: const Text('تم الحفظ بنجاح ✓'),
        content: const Text('هل تريد طباعة سند القبض؟'),
        actions: [
          TextButton(
            onPressed: () { Navigator.pop(ctx); Navigator.pop(context); },
            child: const Text('لا، رجوع'),
          ),
          ElevatedButton.icon(
            onPressed: () { Navigator.pop(ctx); _printVoucher(); },
            icon: const Icon(Icons.print, color: Colors.white, size: 18),
            label: const Text('طباعة', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kAccent, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printVoucher() async {
    try {
      await ReceiptPrinterService.printPaymentVoucher(
        printerName: _printerName(),
        storeName:   _storeName(),
        phone:       _storePhone(),
        address:     _storeAddress(),
        logoPath:    _logoPath(),
        voucherType: 'receipt',
        partyType:   _partyType,
        partyName:   _savedPartyName,
        amount:      _savedAmount,
        date:        DateFormat('yyyy-MM-dd HH:mm').format(_date),
        cashierName: _userName(),
        note:        _noteCtrl.text.trim(),
        voucherId:   _savedPaymentId ?? '',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الطباعة: $e'), backgroundColor: Colors.red));
      }
    }
  }
}

// ═══════════════════════════════════════════
//           WIDGETS (بدون تغيير)
// ═══════════════════════════════════════════

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.icon, required this.color});
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
      ],
    );
  }
}

class _PartyTypeButton extends StatelessWidget {
  const _PartyTypeButton({
    required this.label, required this.icon, required this.value,
    required this.groupValue, required this.color, required this.onChanged,
  });
  final String label, value, groupValue;
  final IconData icon;
  final Color color;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(.10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : _kBorder, width: selected ? 1.5 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : _kMuted, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: selected ? color : _kMuted,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _BalanceBanner extends StatelessWidget {
  const _BalanceBanner({required this.name, required this.balance, required this.partyType});
  final String name, partyType;
  final double balance;

  String _label() {
    if (balance.abs() < 0.01) return 'الرصيد: صفر';
    if (partyType == 'customer') {
      return balance > 0
          ? 'عليه: ${balance.toStringAsFixed(2)} ج (مدين)'
          : 'له: ${balance.abs().toStringAsFixed(2)} ج (دائن)';
    } else {
      return balance > 0
          ? 'له: ${balance.toStringAsFixed(2)} ج (دائن)'
          : 'عليه: ${balance.abs().toStringAsFixed(2)} ج (مدين)';
    }
  }

  Color _color() {
    if (balance.abs() < 0.01) return Colors.blueGrey.shade300;
    return balance > 0 ? Colors.red.shade400 : Colors.green.shade500;
  }

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withOpacity(.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withOpacity(.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: c.withOpacity(.18),
            radius: 20,
            child: Icon(Icons.account_balance_wallet_outlined, color: c, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(_label(), style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}               