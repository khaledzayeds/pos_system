import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/customers_provider.dart';
import '../providers/invoices_provider.dart';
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
                            '${customer.balance.toStringAsFixed(2)} ج',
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

          // قائمة الفواتير
          Expanded(
            child: customer == null
                ? const Center(
                    child: Text(
                      'اختر عميل لعرض كشف حسابه',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : _buildStatementList(customer, invoicesProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildStatementList(Customer customer, InvoicesProvider invoicesProvider) {
    // فلترة الفواتير للعميل في الفترة المحددة
    var customerInvoices = invoicesProvider.invoices.where((inv) {
      if (inv.customerId != customer.id) return false;
      if (inv.type.startsWith('شراء')) return false; // استبعاد فواتير الشراء

      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }
      return true;
    }).toList();

    // ترتيب حسب التاريخ (الأقدم أولاً)
    customerInvoices.sort((a, b) => a.date.compareTo(b.date));

    // حسابات
    double totalBilled = 0;
    double totalPaid = 0;
    double balance = 0;

    for (var inv in customerInvoices) {
      if (inv.type == 'مرتجع') {
        totalBilled -= inv.total;
      } else {
        totalBilled += inv.total;
      }
    }

    balance = totalBilled - totalPaid;

    if (customerInvoices.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد فواتير في الفترة المحددة',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: customerInvoices.length + 1,
      itemBuilder: (ctx, i) {
        // رأس الجدول
        if (i == 0) {
          return Container(
            color: Colors.teal[50],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
                Expanded(flex: 2, child: Text('الفاتورة', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
                Expanded(flex: 2, child: Text('النوع', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]))),
                Expanded(flex: 2, child: Text('المبلغ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal[700]), textAlign: TextAlign.right)),
              ],
            ),
          );
        }

        final invoice = customerInvoices[i - 1];
        final date = invoice.date;
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('${date.day}/${date.month}/${date.year}'),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '#${invoice.invoiceNo}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    invoice.type,
                    style: TextStyle(
                      color: invoice.type == 'مرتجع' ? Colors.red : Colors.green,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${invoice.total.toStringAsFixed(2)} ج',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: invoice.type == 'مرتجع' ? Colors.red : Colors.green,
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
