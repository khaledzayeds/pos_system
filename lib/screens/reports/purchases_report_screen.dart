import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../models/invoice.dart';

class PurchasesReportScreen extends StatefulWidget {
  const PurchasesReportScreen({Key? key}) : super(key: key);

  @override
  State<PurchasesReportScreen> createState() => _PurchasesReportScreenState();
}

class _PurchasesReportScreenState extends State<PurchasesReportScreen> {
  DateTimeRange? _selectedDateRange;
  String _selectedType = 'الكل';
  String? _selectedSupplierId;
  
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
            colorScheme: ColorScheme.light(primary: Colors.blue[700]!),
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
    final suppliersProvider = context.watch<SuppliersProvider>();

    // فلترة فواتير الشراء
    var filteredInvoices = invoicesProvider.invoices.where((inv) {
      // فقط فواتير الشراء
      if (!inv.type.startsWith('شراء')) return false;

      // فلترة حسب التاريخ
      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }

      // فلترة حسب النوع
      if (_selectedType != 'الكل') {
        final typeToCheck = 'شراء-$_selectedType';
        if (inv.type != typeToCheck) return false;
      }

      // فلترة حسب المورد
      if (_selectedSupplierId != null && inv.customerId != _selectedSupplierId) {
        return false;
      }

      return true;
    }).toList();

    // ترتيب حسب التاريخ (الأحدث أولاً)
    filteredInvoices.sort((a, b) => b.date.compareTo(a.date));

    // حسابات إحصائية
    final totalPurchases = filteredInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
    final cashPurchases = filteredInvoices.where((inv) => inv.type == 'شراء-نقدي').fold<double>(0, (sum, inv) => sum + inv.total);
    final creditPurchases = filteredInvoices.where((inv) => inv.type == 'شراء-آجل').fold<double>(0, (sum, inv) => sum + inv.total);
    final returns = filteredInvoices.where((inv) => inv.type == 'شراء-مرتجع').fold<double>(0, (sum, inv) => sum + inv.total);
    final netPurchases = totalPurchases - returns;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المشتريات'),
        backgroundColor: Colors.blue[700],
      ),
      body: Column(
        children: [
          // الفلاتر
          Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDateRange,
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text(
                          _selectedDateRange == null
                              ? 'اختر الفترة'
                              : '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month}/${_selectedDateRange!.start.year} - ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}/${_selectedDateRange!.end.year}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue[700],
                          side: BorderSide(color: Colors.blue[700]!),
                        ),
                      ),
                    ),
                  ],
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
                          labelStyle: TextStyle(color: Colors.blue[700]),
                        ),
                        initialValue: _selectedType,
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
                          labelText: 'المورد',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          labelStyle: TextStyle(color: Colors.blue[700]),
                        ),
                        initialValue: _selectedSupplierId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('الكل')),
                          ...suppliersProvider.suppliers.map((s) {
                            return DropdownMenuItem(value: s.id, child: Text(s.name));
                          }),
                        ],
                        onChanged: (val) => setState(() => _selectedSupplierId = val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // الإحصائيات
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'إجمالي المشتريات',
                        '${totalPurchases.toStringAsFixed(2)} ج',
                        Colors.blue,
                        Icons.shopping_cart,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        'صافي المشتريات',
                        '${netPurchases.toStringAsFixed(2)} ج',
                        Colors.indigo,
                        Icons.shopping_bag,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'نقدي',
                        '${cashPurchases.toStringAsFixed(2)} ج',
                        Colors.green,
                        Icons.money,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        'آجل',
                        '${creditPurchases.toStringAsFixed(2)} ج',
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
              ],
            ),
          ),

          const Divider(height: 1),

          // قائمة الفواتير
          Expanded(
            child: filteredInvoices.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد فواتير شراء في الفترة المحددة',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredInvoices.length,
                    itemBuilder: (ctx, i) {
                      final invoice = filteredInvoices[i];
                      final supplier = suppliersProvider.getSupplierById(invoice.customerId);
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: invoice.type == 'شراء-نقدي'
                                ? Colors.green[700]
                                : invoice.type == 'شراء-آجل'
                                    ? Colors.orange[700]
                                    : Colors.red[700],
                            child: Text(
                              '${invoice.invoiceNo}',
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ),
                          title: Text(
                            invoice.customerName ?? 'مورد',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${invoice.date.day}/${invoice.date.month}/${invoice.date.year} - ${invoice.type.replaceAll('شراء-', '')}',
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
                                  color: invoice.type == 'شراء-مرتجع' ? Colors.red : Colors.blue[700],
                                ),
                              ),
                              if (supplier != null)
                                Text(
                                  'رصيد: ${supplier.balance.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                            ],
                          ),
                          onTap: () => _showInvoiceDetails(invoice, invoicesProvider),
                        ),
                      );
                    },
                  ),
          ),

          // الإجمالي في الأسفل
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              border: Border(top: BorderSide(color: Colors.blue[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عدد الفواتير: ${filteredInvoices.length}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'الإجمالي: ${netPurchases.toStringAsFixed(2)} ج',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
          ),
        ],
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
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('فاتورة شراء رقم ${invoice.invoiceNo}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المورد: ${invoice.customerName}'),
              Text('التاريخ: ${invoice.date.day}/${invoice.date.month}/${invoice.date.year}'),
              Text('النوع: ${invoice.type.replaceAll('شراء-', '')}'),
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
            ],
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
