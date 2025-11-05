import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/payments_provider.dart';
import '../../providers/customers_provider.dart';
import '../../models/payment.dart';
import '../../models/customer.dart';

class AddReceiptScreen extends StatefulWidget {
  const AddReceiptScreen({super.key});

  @override
  State<AddReceiptScreen> createState() => _AddReceiptScreenState();
}

class _AddReceiptScreenState extends State<AddReceiptScreen> {
  final _formKey = GlobalKey<FormState>();

  DateTime _date = DateTime.now();
  String _method = Payment.methodCash;
  String? _selectedCustomerId;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _invoiceIdCtrl = TextEditingController();

  bool _saving = false;
  List<Customer> _customers = [];
  late CustomersProvider _customersProvider;

  @override
  void initState() {
    super.initState();
    _customersProvider = context.read<CustomersProvider>();
    _customers = List.from(_customersProvider.customers);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _invoiceIdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCustomer = _selectedCustomerId == null
        ? null
        : _customers.firstWhere(
            (c) => c.id == _selectedCustomerId,
            orElse: () => _customersProvider.getCustomerById(_selectedCustomerId!)!,
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('إضافة سند قبض'),
        backgroundColor: Colors.green[700],
        elevation: 2,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _saving
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (selectedCustomer != null)
                        Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          color: Colors.green[50],
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.green,
                              child: Icon(Icons.person, color: Colors.white),
                            ),
                            title: Text(selectedCustomer.name),
                            subtitle: Text(
                              'الرصيد الحالي: ${selectedCustomer.balance.toStringAsFixed(2)} ج',
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),

                      _sectionTitle('البيانات الأساسية'),
                      const SizedBox(height: 10),

                      _buildDatePicker(),
                      const SizedBox(height: 16),
                      _buildPaymentMethod(),
                      const SizedBox(height: 16),
                      _buildCustomerDropdown(),

                      const SizedBox(height: 30),
                      _sectionTitle('التفاصيل المالية'),
                      const SizedBox(height: 10),

                      _buildAmountField(),
                      const SizedBox(height: 16),
                      _buildInvoiceField(),
                      const SizedBox(height: 16),
                      _buildNoteField(),

                      const SizedBox(height: 30),
                      _buildSaveButton(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 17,
          color: Colors.teal,
        ),
      );

  Widget _buildDatePicker() => Row(
        children: [
          Expanded(
            child: Text(
              'التاريخ: ${_fmtDate(_date)}',
              style: const TextStyle(fontSize: 16),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today, size: 18),
            label: const Text('اختيار'),
          ),
        ],
      );

  Widget _buildPaymentMethod() => DropdownButtonFormField<String>(
        value: _method,
        decoration: const InputDecoration(
          labelText: 'طريقة الدفع',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.payment),
        ),
        items: const [
          DropdownMenuItem(value: 'cash', child: Text('نقدي')),
          DropdownMenuItem(value: 'bank', child: Text('بنك')),
        ],
        onChanged: (v) => setState(() => _method = v ?? Payment.methodCash),
      );

  Widget _buildCustomerDropdown() => DropdownButtonFormField<String?>(
        value: _selectedCustomerId,
        decoration: const InputDecoration(
          labelText: 'اختر العميل',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.person_search),
        ),
        items: [
          const DropdownMenuItem(
              value: null, child: Text('-- بدون عميل (عام) --')),
          ..._customers.map(
            (c) => DropdownMenuItem(
              value: c.id,
              child:
                  Text('${c.name} (رصيد: ${c.balance.toStringAsFixed(2)} ج)'),
            ),
          ),
        ],
        onChanged: (v) => setState(() => _selectedCustomerId = v),
      );

  Widget _buildAmountField() => TextFormField(
        controller: _amountCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'المبلغ',
          border: OutlineInputBorder(),
          suffixText: 'ج',
          prefixIcon: Icon(Icons.attach_money),
        ),
        validator: (_) {
          final v = double.tryParse(_amountCtrl.text);
          if (v == null || v <= 0) return 'أدخل مبلغاً صحيحاً';
          return null;
        },
      );

  Widget _buildInvoiceField() => TextFormField(
        controller: _invoiceIdCtrl,
        decoration: const InputDecoration(
          labelText: 'رقم الفاتورة (اختياري)',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.receipt_long),
        ),
      );

  Widget _buildNoteField() => TextFormField(
        controller: _noteCtrl,
        decoration: const InputDecoration(
          labelText: 'ملاحظات',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.note_alt_outlined),
        ),
        maxLines: 2,
      );

  Widget _buildSaveButton() => SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save, size: 22),
          label: const Text('حفظ سند القبض', style: TextStyle(fontSize: 16)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[700],
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final amount = double.parse(_amountCtrl.text);
      final paymentsProvider = context.read<PaymentsProvider>();

      final partyType = _selectedCustomerId == null
          ? Payment.partyGeneral
          : Payment.partyCustomer;

      final res = await paymentsProvider.addReceipt(
        date: _date,
        method: _method,
        amount: amount,
        partyType: partyType,
        partyId: _selectedCustomerId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        invoiceId: _invoiceIdCtrl.text.trim().isEmpty
            ? null
            : _invoiceIdCtrl.text.trim(),
      );

      if (res['success'] == true && _selectedCustomerId != null) {
        final customer =
            _customersProvider.getCustomerById(_selectedCustomerId!);
        if (customer != null) {
          final newBalance = customer.balance - amount;
          await _customersProvider.updateCustomerBalance(
              customer.id, newBalance);
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] as String),
          backgroundColor:
              (res['success'] == true) ? Colors.green : Colors.redAccent,
        ),
      );

      if (res['success'] == true && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء الحفظ: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
