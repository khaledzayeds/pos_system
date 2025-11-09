import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/products_provider.dart';

class InventoryMovementReportScreen extends StatefulWidget {
  const InventoryMovementReportScreen({Key? key}) : super(key: key);

  @override
  State<InventoryMovementReportScreen> createState() => _InventoryMovementReportScreenState();
}

class _InventoryMovementReportScreenState extends State<InventoryMovementReportScreen> {
  DateTimeRange? _selectedDateRange;
  String? _selectedProductId;
  String _movementType = 'الكل'; // الكل، مبيعات، مشتريات، مرتجعات

  final List<String> _movementTypes = ['الكل', 'مبيعات', 'مشتريات', 'مرتجعات'];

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
            colorScheme: ColorScheme.light(primary: Colors.brown[700]!),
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
    final productsProvider = context.watch<ProductsProvider>();

    // فلترة الفواتير حسب الفترة
    var filteredInvoices = invoicesProvider.invoices.where((inv) {
      if (_selectedDateRange != null) {
        if (!inv.date.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) ||
            !inv.date.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)))) {
          return false;
        }
      }
      return true;
    }).toList();

    // جمع حركات المخزون
    List<Map<String, dynamic>> movements = [];

    for (var invoice in filteredInvoices) {
      final items = invoicesProvider.getInvoiceItems(invoice.id);
      
      for (var item in items) {
        // فلترة حسب المنتج
        if (_selectedProductId != null && item.productId != _selectedProductId) {
          continue;
        }

        String movementType;
        String sign;
        
        if (invoice.type.startsWith('شراء')) {
          if (invoice.type.contains('مرتجع')) {
            movementType = 'مرتجع شراء';
            sign = '-';
          } else {
            movementType = 'شراء';
            sign = '+';
          }
        } else {
          if (invoice.type == 'مرتجع') {
            movementType = 'مرتجع بيع';
            sign = '+';
          } else {
            movementType = 'بيع';
            sign = '-';
          }
        }

        // فلترة حسب نوع الحركة
        if (_movementType != 'الكل') {
          if (_movementType == 'مبيعات' && movementType != 'بيع') continue;
          if (_movementType == 'مشتريات' && movementType != 'شراء') continue;
          if (_movementType == 'مرتجعات' && !movementType.contains('مرتجع')) continue;
        }

        movements.add({
          'date': invoice.date,
          'invoiceNo': invoice.invoiceNo,
          'productId': item.productId,
          'productName': item.productName,
          'type': movementType,
          'sign': sign,
          'quantity': item.quantity,
          'price': item.price,
          'amount': item.amount,
        });
      }
    }

    // ترتيب حسب التاريخ (الأحدث أولاً)
    movements.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    // حسابات إحصائية
    final totalIn = movements
        .where((m) => m['sign'] == '+')
        .fold<int>(0, (sum, m) => sum + (m['quantity'] as int));
    
    final totalOut = movements
        .where((m) => m['sign'] == '-')
        .fold<int>(0, (sum, m) => sum + (m['quantity'] as int));

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير حركة المخزون'),
        backgroundColor: Colors.brown[700],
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
                          foregroundColor: Colors.brown[700],
                          side: BorderSide(color: Colors.brown[700]!),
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
                          labelText: 'نوع الحركة',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          labelStyle: TextStyle(color: Colors.brown[700]),
                        ),
                        initialValue: _movementType,
                        items: _movementTypes.map((type) {
                          return DropdownMenuItem(value: type, child: Text(type));
                        }).toList(),
                        onChanged: (val) => setState(() => _movementType = val!),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        decoration: InputDecoration(
                          labelText: 'المنتج',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          labelStyle: TextStyle(color: Colors.brown[700]),
                        ),
                        initialValue: _selectedProductId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('الكل')),
                          ...productsProvider.products.map((p) {
                            return DropdownMenuItem(value: p.id, child: Text(p.name));
                          }),
                        ],
                        onChanged: (val) => setState(() => _selectedProductId = val),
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
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'إجمالي الوارد',
                    '$totalIn',
                    Colors.green,
                    Icons.arrow_downward,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'إجمالي الصادر',
                    '$totalOut',
                    Colors.red,
                    Icons.arrow_upward,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'الصافي',
                    '${totalIn - totalOut}',
                    Colors.blue,
                    Icons.balance,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // قائمة الحركات
          Expanded(
            child: movements.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد حركات في الفترة المحددة',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: movements.length,
                    itemBuilder: (ctx, i) {
                      final movement = movements[i];
                      final date = movement['date'] as DateTime;
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: movement['sign'] == '+'
                                ? Colors.green[700]
                                : Colors.red[700],
                            child: Icon(
                              movement['sign'] == '+' ? Icons.add : Icons.remove,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            movement['productName'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${date.day}/${date.month}/${date.year} - ${movement['type']} - فاتورة #${movement['invoiceNo']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${movement['sign']}${movement['quantity']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: movement['sign'] == '+' ? Colors.green : Colors.red,
                                ),
                              ),
                              Text(
                                '${(movement['amount'] as double).toStringAsFixed(2)} ج',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // الإجمالي في الأسفل
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.brown[50],
              border: Border(top: BorderSide(color: Colors.brown[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'عدد الحركات: ${movements.length}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'الصافي: ${totalIn - totalOut}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown[700],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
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
}
