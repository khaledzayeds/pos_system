import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/payment.dart';
import '../providers/customers_provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/payments_provider.dart';
import '../models/customer.dart';

class CustomerAccountStatementScreen extends StatefulWidget {
  const CustomerAccountStatementScreen({Key? key}) : super(key: key);

  @override
  State<CustomerAccountStatementScreen> createState() => _CustomerAccountStatementScreenState();
}

class _CustomerAccountStatementScreenState extends State<CustomerAccountStatementScreen> {
  String? _selectedCustomerId;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _selectedDateRange = DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 90)),
      end: DateTime.now(),
    );
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Colors.teal[700]!),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersProvider = context.watch<CustomersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();
    final paymentsProvider = context.watch<PaymentsProvider>();

    final customer = _selectedCustomerId != null
        ? customersProvider.getCustomerById(_selectedCustomerId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف حساب العميل'),
        backgroundColor: Colors.teal[700],
      ),
      body: Column(
        children: [
          // اختيار العميل
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<String?>(
                  decoration: InputDecoration(
                    labelText: 'اختر العميل *',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.person),
                    filled: true,
                    fillColor: Colors.white,
                    labelStyle: TextStyle(color: Colors.teal[700]),
                  ),
                  value: _selectedCustomerId,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('اختر عميل...')),
                    ...customersProvider.customers.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name),
                      );
                    }),
                  ],
                  onChanged: (val) => setState(() => _selectedCustomerId = val),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text(
                    _selectedDateRange == null
                        ? 'اختر الفترة'
                        : '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year} - ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.teal[700],
                    side: BorderSide(color: Colors.teal[700]!),
                  ),
                ),
              ],
            ),
          ),

          // معلومات العميل
          if (customer != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              child: Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'اسم العميل',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          Text(
                            customer.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'رقم الهاتف',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          Text(customer.phone ?? '-'),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الرصيد الحالي',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          Text(
                            '${(-customer.balance).toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: (-customer.balance) > 0 ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
          ],

          // قائمة الفواتير والمدفوعات
          Expanded(
            child: customer == null
                ? const Center(
                    child: Text(
                      'اختر عميل لعرض كشف حسابه',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : _buildStatementList(customer, invoicesProvider, paymentsProvider),
          ),
        ],
      ),
    );
  }

Widget _buildStatementList(
  Customer customer,
  InvoicesProvider invoicesProvider,
  PaymentsProvider paymentsProvider,
) {
  // ✅ جلب الفواتير
  final invoices = invoicesProvider.invoices.where((inv) {
    if (inv.customerId != customer.id) return false;
    
    if (_selectedDateRange != null) {
      if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
          !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
        return false;
      }
    }
    return true;
  }).toList();

  // ✅ جلب سندات القبض والصرف معاً
  final payments = paymentsProvider.payments.where((pay) {
    if (pay.partyId != customer.id) return false;
    if (pay.partyType != Payment.partyCustomer) return false;
    
    // ✅ قبول القبض والصرف معاً
    if (pay.type != Payment.typeReceipt && pay.type != Payment.typePayment) return false;

    if (_selectedDateRange != null) {
      if (!pay.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
          !pay.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
        return false;
      }
    }
    return true;
  }).toList();

  // ✅ دمج الفواتير والمدفوعات
  final transactions = <Map<String, dynamic>>[
    ...invoices.map((inv) => {
      'type': 'invoice',
      'date': inv.date,
      'invoiceNo': inv.invoiceNo,
      'invoiceType': inv.type,
      'amount': inv.total,
    }),
    ...payments.map((pay) => {
      'type': pay.type, // 'receipt' أو 'payment'
      'date': pay.date,
      'amount': pay.amount,
    }),
  ]..sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));

  if (transactions.isEmpty) {
    return const Center(
      child: Text(
        'لا توجد عمليات في الفترة المحددة',
        style: TextStyle(fontSize: 16, color: Colors.grey),
      ),
    );
  }

  return ListView.builder(
    itemCount: transactions.length + 1,
    itemBuilder: (ctx, i) {
      if (i == 0) {
        return Container(
          color: Colors.teal[50],
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(flex: 2, child: Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
              Expanded(flex: 2, child: Text('البيان', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
              Expanded(flex: 2, child: Text('النوع', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
              Expanded(flex: 2, child: Text('المبلغ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]), textAlign: TextAlign.right)),
            ],
          ),
        );
      }

      final tx = transactions[i - 1];
      final date = tx['date'] as DateTime;
      final isInv = tx['type'] == 'invoice';
      final isReceipt = tx['type'] == 'receipt';
      final isPayment = tx['type'] == 'payment';

      String label = '';
      String typeText = '';
      Color typeColor = Colors.grey;

      if (isInv) {
        label = '#${tx['invoiceNo']}';
        typeText = tx['invoiceType'];
        typeColor = Colors.red;
      } else if (isReceipt) {
        label = 'سند قبض';
        typeText = 'دفعة';
        typeColor = Colors.blue;
      } else if (isPayment) {
        label = 'سند صرف';
        typeText = 'صرف';
        typeColor = Colors.orange;
      }

      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(flex: 2, child: Text('${date.day}/${date.month}/${date.year}')),
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  typeText,
                  style: TextStyle(color: typeColor),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${isInv ? '+' : isReceipt ? '-' : '+'}${(tx['amount'] as double).toStringAsFixed(2)} ج',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isInv ? Colors.red : isReceipt ? Colors.green : Colors.orange,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

}
