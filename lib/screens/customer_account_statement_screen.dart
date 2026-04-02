import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/payment.dart';
import '../providers/customers_provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/payments_provider.dart';
import '../models/customer.dart';

class CustomerAccountStatementScreen extends StatefulWidget {
  const CustomerAccountStatementScreen({super.key});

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
          // 1. اختيار العميل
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
                  initialValue: _selectedCustomerId,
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

          // 2. كارت الرصيد
          if (customer != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              child: Card(
                elevation: 3,
                color: customer.balance > 0 ? Colors.red[50] : (customer.balance < 0 ? Colors.green[50] : Colors.white),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('اسم العميل', style: TextStyle(color: Colors.grey[700])),
                          Text(
                            customer.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('رقم الهاتف', style: TextStyle(color: Colors.grey[700])),
                          Text(customer.phone ?? '-'),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('الرصيد الحالي', style: TextStyle(color: Colors.grey[700])),
                          Text(
                            _getBalanceText(customer.balance),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: customer.balance > 0 ? Colors.red : Colors.green,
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

          // 3. القائمة (List)
          Expanded(
            child: customer == null
                ? const Center(child: Text('اختر عميل لعرض كشف حسابه', style: TextStyle(fontSize: 16, color: Colors.grey)))
                : _buildStatementList(customer, invoicesProvider, paymentsProvider),
          ),
        ],
      ),
    );
  }

  String _getBalanceText(double balance) {
    if (balance.abs() < 0.01) return '0.00';
    return balance > 0 
        ? '${balance.toStringAsFixed(2)} (عليه)' 
        : '${balance.abs().toStringAsFixed(2)} (له)';
  }

  Widget _buildStatementList(
    Customer customer,
    InvoicesProvider invoicesProvider,
    PaymentsProvider paymentsProvider,
  ) {
    // 1. الفواتير
    final invoices = invoicesProvider.invoices.where((inv) {
      if (inv.customerId != customer.id) return false;
      if (inv.type.startsWith('شراء')) return false; // تجاهل فواتير الشراء

      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }
      return true;
    }).toList();

    // 2. السندات
    final payments = paymentsProvider.payments.where((pay) {
      if (pay.partyId != customer.id) return false;
      // التأكد أن النوع هو "customer"
      if (pay.partyType != 'customer') return false; 
      
      if (_selectedDateRange != null) {
        if (!pay.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !pay.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }
      return true;
    }).toList();

    // 3. الدمج
    final transactions = <Map<String, dynamic>>[
      ...invoices.map((inv) => {
        'rowType': 'invoice',
        'date': inv.date,
        'invoiceNo': inv.invoiceNo,
        'invoiceType': inv.type,
        'amount': inv.total,
      }),
      ...payments.map((pay) => {
        'rowType': 'payment',
        // هنا السر: بنسحب النوع اللي متخزن في قاعدة البيانات
        'storedType': pay.type, 
        'date': pay.date,
        'amount': pay.amount,
        'note': pay.note,
      }),
    ]..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    if (transactions.isEmpty) {
      return const Center(child: Text('لا توجد عمليات في الفترة المحددة', style: TextStyle(fontSize: 16, color: Colors.grey)));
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
        final rowType = tx['rowType'] as String;

        String label = '';
        String typeText = '';
        Color amountColor = Colors.grey;
        String sign = '';

        if (rowType == 'invoice') {
          label = '#${tx['invoiceNo']}';
          final invType = tx['invoiceType'] as String;
          typeText = invType.replaceAll('بيع-', '');
          
          if (invType == 'بيع-آجل') {
            amountColor = Colors.red;
            sign = '+';
          } else if (invType == 'بيع-مرتجع') {
            amountColor = Colors.green;
            sign = '-';
          } else {
            amountColor = Colors.grey;
            sign = '';
          }
        } else if (rowType == 'payment') {
          // ✅ الحل السحري هنا:
          // بنحول النص لحروف صغيرة وبنتأكد هل يحتوي على كلمة "receipt" ولا لأ
          final storedType = tx['storedType']?.toString().toLowerCase().trim() ?? '';
          
          if (storedType.contains('receipt') || storedType.contains('قبض')) {
            label = 'سند قبض';
            typeText = 'تسديد';
            amountColor = Colors.green; // أخضر
            sign = '-';
          } else {
            // أي حاجة تانية بنعتبرها صرف (Payment)
            label = 'سند صرف';
            typeText = 'صرف';
            amountColor = Colors.red; // أحمر
            sign = '+';
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('${date.day}/${date.month}/${date.year}')),
                Expanded(flex: 2, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text(typeText, style: TextStyle(color: amountColor, fontWeight: FontWeight.w500))),
                Expanded(flex: 2, child: Text('$sign${(tx['amount'] as double).toStringAsFixed(2)}', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, color: amountColor))),
              ],
            ),
          ),
        );
      },
    );
  }
}
