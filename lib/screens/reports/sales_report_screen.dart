import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/customers_provider.dart';
import '../../models/invoice.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({Key? key}) : super(key: key);

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  DateTimeRange? _selectedDateRange;
  String _selectedType = 'الكل';
  String? _selectedCustomerId;
  
  final List<String> _types = ['الكل', 'نقدي', 'آجل', 'مرتجع'];

  @override
  void initState() {
    super.initState();
    _selectedDateRange = DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 30)),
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
            colorScheme: ColorScheme.light(primary: Colors.green[700]!),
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
    final invoicesProvider = context.watch<InvoicesProvider>();
    final customersProvider = context.watch<CustomersProvider>();

    // ✅ فلترة فواتير البيع (استثناء فواتير الشراء)
    var filteredInvoices = invoicesProvider.invoices.where((inv) {
      // استثناء فواتير الشراء
      if (inv.type.startsWith('شراء')) return false;

      // فلترة حسب التاريخ
      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }

      // فلترة حسب النوع
      if (_selectedType != 'الكل' && inv.type != _selectedType) {
        return false;
      }

      // فلترة حسب العميل
      if (_selectedCustomerId != null && inv.customerId != _selectedCustomerId) {
        return false;
      }

      return true;
    }).toList();

    // ترتيب حسب التاريخ (الأحدث أولاً)
    filteredInvoices.sort((a, b) => b.date.compareTo(a.date));

    // ✅ حسابات إحصائية متقدمة
    final totalSales = filteredInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
    final cashSales = filteredInvoices.where((inv) => inv.type == 'نقدي').fold<double>(0, (sum, inv) => sum + inv.total);
    final creditSales = filteredInvoices.where((inv) => inv.type == 'آجل').fold<double>(0, (sum, inv) => sum + inv.total);
    final returns = filteredInvoices.where((inv) => inv.type == 'مرتجع').fold<double>(0, (sum, inv) => sum + inv.total);
    final netSales = totalSales - returns;

    // ✅ حساب التكلفة وهامش الربح
    double totalCost = 0;
    for (var inv in filteredInvoices) {
      final items = invoicesProvider.getInvoiceItems(inv.id);
      totalCost += items.fold<double>(0, (sum, item) => sum + (item.costPrice * item.quantity));
    }
    final profitMargin = netSales - totalCost;
    final profitPercentage = netSales > 0 ? (profitMargin / netSales) * 100 : 0;
    final avgInvoiceValue = filteredInvoices.isEmpty ? 0 : netSales / filteredInvoices.length;

    // ✅ أفضل 5 عملاء
    final customerSales = <String, double>{};
    for (var inv in filteredInvoices) {
      if (inv.type != 'مرتجع') {
        customerSales[inv.customerId] = (customerSales[inv.customerId] ?? 0) + inv.total;
      }
    }
    final topCustomers = customerSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5Customers = topCustomers.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المبيعات'),
        backgroundColor: Colors.green[700],
      ),
      body: Column(
        children: [
          // الفلاتر
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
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
                    foregroundColor: Colors.green[700],
                    side: BorderSide(color: Colors.green[700]!),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'نوع الفاتورة',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          labelStyle: TextStyle(color: Colors.green[700]),
                        ),
                        value: _selectedType,
                        items: _types.map((type) {
                          return DropdownMenuItem(value: type, child: Text(type));
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedType = val!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        decoration: InputDecoration(
                          labelText: 'العميل',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          labelStyle: TextStyle(color: Colors.green[700]),
                        ),
                        value: _selectedCustomerId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('الكل')),
                          ...customersProvider.customers.map((c) {
                            return DropdownMenuItem(value: c.id, child: Text(c.name));
                          }),
                        ],
                        onChanged: (val) => setState(() => _selectedCustomerId = val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ✅ الإحصائيات الرئيسية
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // الصف الأول
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryCard(
                                'إجمالي المبيعات',
                                '${totalSales.toStringAsFixed(2)} ج',
                                Colors.green,
                                Icons.shopping_cart,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'صافي المبيعات',
                                '${netSales.toStringAsFixed(2)} ج',
                                Colors.teal,
                                Icons.shopping_bag,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // الصف الثاني
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryCard(
                                'هامش الربح',
                                '${profitMargin.toStringAsFixed(2)} ج',
                                Colors.indigo,
                                Icons.trending_up,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'نسبة الربح',
                                '${profitPercentage.toStringAsFixed(1)}%',
                                Colors.purple,
                                Icons.percent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // الصف الثالث
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryCard(
                                'نقدي',
                                '${cashSales.toStringAsFixed(2)} ج',
                                Colors.green,
                                Icons.money,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'آجل',
                                '${creditSales.toStringAsFixed(2)} ج',
                                Colors.orange,
                                Icons.credit_card,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'مرتجع',
                                '${returns.toStringAsFixed(2)} ج',
                                Colors.red,
                                Icons.assignment_return,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // متوسط قيمة الفاتورة
                        _buildSummaryCard(
                          'متوسط قيمة الفاتورة',
                          '${avgInvoiceValue.toStringAsFixed(2)} ج',
                          Colors.blueGrey,
                          Icons.calculate,
                        ),
                      ],
                    ),
                  ),
                  // ✅ أفضل 5 عملاء
                  if (top5Customers.isNotEmpty) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.emoji_events, color: Colors.amber[700]),
                          const SizedBox(width: 8),
                          const Text(
                            'أفضل 5 عملاء',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...top5Customers.asMap().entries.map((entry) {
                      final index = entry.key;
                      final customerEntry = entry.value;
                      final customer = customersProvider.getCustomerById(customerEntry.key);
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: index == 0
                              ? Colors.amber
                              : index == 1
                                  ? Colors.grey[400]
                                  : index == 2
                                      ? Colors.brown[300]
                                      : Colors.blue[100],
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        title: Text(
                          customer?.name ?? 'عميل غير معروف',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: Text(
                          '${customerEntry.value.toStringAsFixed(2)} ج',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.green[700],
                          ),
                        ),
                      );
                    }),
                  ],

                  const Divider(),

                  // ✅ قائمة الفواتير
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.receipt_long, color: Colors.green[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'قائمة الفواتير',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (filteredInvoices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'لا توجد فواتير بيع في الفترة المحددة',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredInvoices.length,
                      itemBuilder: (ctx, i) {
                        final invoice = filteredInvoices[i];
                        final customer = customersProvider.getCustomerById(invoice.customerId);
                        
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: invoice.type == 'نقدي'
                                  ? Colors.green[700]
                                  : invoice.type == 'آجل'
                                      ? Colors.orange[700]
                                      : Colors.red[700],
                              child: Text(
                                '${invoice.invoiceNo}',
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                              ),
                            ),
                            title: Text(
                              invoice.customerName ?? 'عميل',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${invoice.date.day}/${invoice.date.month}/${invoice.date.year} - ${invoice.type}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${invoice.total.toStringAsFixed(2)} ج',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: invoice.type == 'مرتجع' ? Colors.red : Colors.green[700],
                                  ),
                                ),
                                if (customer != null)
                                  Text(
                                    'رصيد: ${(-customer.balance).toStringAsFixed(2)}',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                              ],
                            ),
                            onTap: () => _showInvoiceDetails(invoice, invoicesProvider),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      // ✅ الإجمالي في الأسفل (Fixed)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green[50],
          border: Border(top: BorderSide(color: Colors.green[200]!)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'عدد الفواتير: ${filteredInvoices.length}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  'الربح: ${profitMargin.toStringAsFixed(2)} ج (${profitPercentage.toStringAsFixed(1)}%)',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
            Text(
              'الإجمالي: ${netSales.toStringAsFixed(2)} ج',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInvoiceDetails(Invoice invoice, InvoicesProvider provider) {
    final items = provider.getInvoiceItems(invoice.id);
    
    // حساب التكلفة والربح
    double totalCost = items.fold<double>(0, (sum, item) => sum + (item.costPrice * item.quantity));
    double profit = invoice.total - totalCost;
    double profitPercent = invoice.total > 0 ? (profit / invoice.total) * 100 : 0;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة بيع رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('العميل: ${invoice.customerName}'),
                Text('التاريخ: ${invoice.date.day}/${invoice.date.month}/${invoice.date.year}'),
                Text('النوع: ${invoice.type}'),
                if (invoice.notes != null) Text('ملاحظات: ${invoice.notes}'),
                const Divider(),
                const Text('البنود:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${item.productName} - ${item.quantity} × ${item.price.toStringAsFixed(2)} = ${item.amount.toStringAsFixed(2)} ج',
                    style: const TextStyle(fontSize: 13),
                  ),
                )),
                const Divider(),
                Text(
                  'الإجمالي: ${invoice.total.toStringAsFixed(2)} ج',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('التكلفة: ${totalCost.toStringAsFixed(2)} ج'),
                      Text(
                        'الربح: ${profit.toStringAsFixed(2)} ج (${profitPercent.toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}
