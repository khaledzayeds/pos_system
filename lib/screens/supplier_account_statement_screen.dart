import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/suppliers_provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/payments_provider.dart';
import '../models/supplier.dart';
import '../models/payment.dart';

class SupplierAccountStatementScreen extends StatefulWidget {
  const SupplierAccountStatementScreen({Key? key}) : super(key: key);

  @override
  State<SupplierAccountStatementScreen> createState() => _SupplierAccountStatementScreenState();
}

class _SupplierAccountStatementScreenState extends State<SupplierAccountStatementScreen> {
  String? _selectedSupplierId;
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
            colorScheme: ColorScheme.light(primary: Colors.indigo[700]!),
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
    final suppliersProvider = context.watch<SuppliersProvider>();
    final invoicesProvider = context.watch<InvoicesProvider>();
    final paymentsProvider = context.watch<PaymentsProvider>();

    final supplier = _selectedSupplierId != null
        ? suppliersProvider.getSupplierById(_selectedSupplierId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف حساب المورد'),
        backgroundColor: Colors.indigo[700],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<String?>(
                  decoration: InputDecoration(
                    labelText: 'اختر المورد *',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.local_shipping),
                    filled: true,
                    fillColor: Colors.white,
                    labelStyle: TextStyle(color: Colors.indigo[700]),
                  ),
                  value: _selectedSupplierId,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('اختر مورد...')),
                    ...suppliersProvider.suppliers.map((s) {
                      return DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name),
                      );
                    }),
                  ],
                  onChanged: (val) => setState(() => _selectedSupplierId = val),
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
                    foregroundColor: Colors.indigo[700],
                    side: BorderSide(color: Colors.indigo[700]!),
                  ),
                ),
              ],
            ),
          ),

          if (supplier != null) ...[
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
                            'اسم المورد',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          Text(
                            supplier.name,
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
                          Text(supplier.phone ?? '-'),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الرصيد المستحق',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          Text(
                            '${supplier.balance.toStringAsFixed(2)} ج',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: supplier.balance > 0 ? Colors.red : Colors.green,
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

          Expanded(
            child: supplier == null
                ? const Center(
                    child: Text(
                      'اختر مورد لعرض كشف حسابه',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : _buildStatementList(supplier, invoicesProvider, paymentsProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildStatementList(
    Supplier supplier,
    InvoicesProvider invoicesProvider,
    PaymentsProvider paymentsProvider,
  ) {
    // ✅ جلب الفواتير
    final invoices = invoicesProvider.invoices.where((inv) {
      if (inv.customerId != supplier.id) return false;
      if (!inv.type.startsWith('شراء')) return false;

      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }
      return true;
    }).toList();

    // ✅ جلب سندات القبض والصرف
    final payments = paymentsProvider.payments.where((pay) {
      if (pay.partyId != supplier.id) return false;
      if (pay.partyType != 'supplier') return false;
      
      if (pay.type != 'receipt' && pay.type != 'payment') return false;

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
            color: Colors.indigo[50],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo[700]))),
                Expanded(flex: 2, child: Text('البيان', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo[700]))),
                Expanded(flex: 2, child: Text('النوع', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo[700]))),
                Expanded(flex: 2, child: Text('المبلغ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo[700]), textAlign: TextAlign.right)),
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
          typeText = (tx['invoiceType'] as String).replaceAll('شراء-', '');
          typeColor = typeText == 'مرتجع' ? Colors.orange : Colors.blue;
        } else if (isReceipt) {
          label = 'سند قبض';
          typeText = 'قبض';
          typeColor = Colors.green;
        } else if (isPayment) {
          label = 'سند صرف';
          typeText = 'صرف';
          typeColor = Colors.red;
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
                    '${isInv ? '+' : isPayment ? '-' : '+'}${(tx['amount'] as double).toStringAsFixed(2)} ج',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: typeColor,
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
