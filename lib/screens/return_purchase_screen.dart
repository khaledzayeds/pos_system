import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/suppliers_provider.dart';
import '../../models/invoice.dart';
import '../../models/invoice_item.dart';
import '../providers/ledger_provider.dart';

class ReturnPurchaseScreen extends StatefulWidget {
  final Invoice originalInvoice;
  
  const ReturnPurchaseScreen({super.key, required this.originalInvoice});

  @override
  State<ReturnPurchaseScreen> createState() => _ReturnPurchaseScreenState();
}

class _ReturnPurchaseScreenState extends State<ReturnPurchaseScreen> {
  late List<Map<String, dynamic>> returnItems;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final invoicesProvider = context.read<InvoicesProvider>();
    final originalItems = invoicesProvider.getInvoiceItems(widget.originalInvoice.id);
    
    // ✅ حساب الكمية المرتجعة سابقاً
    returnItems = originalItems.map((item) {
      final relatedReturns = invoicesProvider.invoices
          .where((inv) => 
              inv.type == 'شراء-مرتجع' && 
              inv.notes != null &&
              inv.notes!.contains('فاتورة رقم ${widget.originalInvoice.invoiceNo}'))
          .toList();
      
      int totalReturnedQty = 0;
      for (var returnInvoice in relatedReturns) {
        final returnInvoiceItems = invoicesProvider.getInvoiceItems(returnInvoice.id);
        final matchingItem = returnInvoiceItems.firstWhere(
          (returnItem) => returnItem.productId == item.productId,
          orElse: () => InvoiceItem(
            id: '',
            invoiceId: '',
            productId: '',
            productName: '',
            quantity: 0,
            price: 0,
            amount: 0,
            costPrice: 0,
          ),
        );
        totalReturnedQty += matchingItem.quantity;
      }
      
      final remainingQty = item.quantity - totalReturnedQty;
      
      return {
        'item': item,
        'returnQtyController': TextEditingController(text: '0'),
        'maxQty': remainingQty,
        'originalQty': item.quantity,
        'returnedQty': totalReturnedQty,
      };
    }).where((item) => (item['maxQty'] as int) > 0).toList();
  }

  @override
  void dispose() {
    for (var item in returnItems) {
      (item['returnQtyController'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  double get total {
    return returnItems.fold(0.0, (sum, item) {
      int returnQty = int.tryParse(item['returnQtyController'].text) ?? 0;
      InvoiceItem originalItem = item['item'];
      return sum + (returnQty * originalItem.price);
    });
  }

 Future<void> _saveReturn({required bool isFullReturn}) async {
    if (_isSaving) return;

    final invoicesP = context.read<InvoicesProvider>();
    final productsP = context.read<ProductsProvider>();
    final ledgerP   = context.read<LedgerProvider>();

    final List<InvoiceItem> validItems = [];
    
    // 🔴 المتغيرات الجديدة لفصل البضاعة عن الخدمات
    double returnInventoryTotal = 0.0;
    double returnServiceTotal = 0.0;
    
    final String newInvoiceId = const Uuid().v4();

    for (var item in returnItems) {
      final originalItem = item['item'] as InvoiceItem;
      int returnQty = isFullReturn ? (item['maxQty'] as int) : (int.tryParse(item['returnQtyController'].text) ?? 0);
      
      if (returnQty <= 0) continue;

      if (!isFullReturn && returnQty > (item['maxQty'] as int)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('الكمية المرتجعة لـ "${originalItem.productName}" أكبر من المتاحة (${item['maxQty']})'),
          backgroundColor: Colors.red,
        ));
        return;
      }

      final amount = returnQty * originalItem.price;
      final product = productsP.getProductById(originalItem.productId);

      // 🔴 التفرقة بين المنتج والخدمة
      if (product != null && product.type == 'service') {
        returnServiceTotal += amount;
      } else {
        returnInventoryTotal += amount;
      }

      validItems.add(InvoiceItem(
        id: const Uuid().v4(), invoiceId: newInvoiceId, productId: originalItem.productId,
        productName: originalItem.productName, quantity: returnQty, price: originalItem.price,
        amount: amount, costPrice: originalItem.costPrice,
      ));
    }

    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد كميات للمرتجع'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isSaving = true);
    final double returnTotal = returnInventoryTotal + returnServiceTotal;
    final newInvoiceNo = DateTime.now().millisecondsSinceEpoch % 100000;
    final newInvoice = Invoice(
      id: newInvoiceId, invoiceNo: newInvoiceNo, date: DateTime.now(),
      customerId: widget.originalInvoice.customerId, customerName: widget.originalInvoice.customerName ?? '',
      type: 'شراء-مرتجع', subtotal: returnTotal, total: returnTotal,
      notes: 'مرتجع من فاتورة رقم ${widget.originalInvoice.invoiceNo}',
    );

    try {
      final result = await invoicesP.addInvoice(newInvoice, validItems);

      if (result['success'] == true) {
        // ✅ خصم المنتجات المرتجعة من المخزون (للبضاعة فقط)
        for (var item in validItems) {
          final product = productsP.getProductById(item.productId);
          if (product != null && product.type == 'inventory') { // <-- الشرط السحري
            await productsP.updateQuantity(product.id, product.quantity - item.quantity);
          }
        }

        // ✅ ترحيل قيد المرتجع المحاسبي
        bool isCash = widget.originalInvoice.type.contains('نقدي');
        await ledgerP.postPurchaseReturn(
          invoiceId: newInvoice.id,
          invoiceNo: newInvoice.invoiceNo.toString(),
          totalInventoryPurchasesReturn: returnInventoryTotal,
          totalServicePurchasesReturn: returnServiceTotal,
          supplierId: widget.originalInvoice.customerId,
          isCash: isCash,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('✓ تم حفظ المرتجع وتوجيه القيود بنجاح'), backgroundColor: Colors.green,
          ));
          Navigator.pop(context);
        }
      } else {
        throw Exception(result['message']);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    if (returnItems.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text('مرتجع فاتورة ${widget.originalInvoice.invoiceNo}'),
          backgroundColor: Colors.orange[700],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, size: 80, color: Colors.green[300]),
              const SizedBox(height: 16),
              const Text(
                'تم إرجاع كل المنتجات من هذه الفاتورة',
                style: TextStyle(fontSize: 18, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('رجوع'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('مرتجع فاتورة شراء ${widget.originalInvoice.invoiceNo}'),
        backgroundColor: Colors.orange[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_long, color: Colors.orange[700]),
                        const SizedBox(width: 8),
                        Text(
                          'الفاتورة الأصلية: ${widget.originalInvoice.invoiceNo}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Text('المورد: ${widget.originalInvoice.customerName}'),
                    Text('التاريخ: ${widget.originalInvoice.date.day}/${widget.originalInvoice.date.month}/${widget.originalInvoice.date.year}'),
                    Text('الإجمالي الأصلي: ${widget.originalInvoice.total.toStringAsFixed(2)} ج'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.list_alt, color: Colors.orange[700]),
                const SizedBox(width: 8),
                const Text(
                  'حدد الكميات المرتجعة:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: returnItems.length,
                itemBuilder: (context, index) {
                  final item = returnItems[index];
                  final InvoiceItem originalItem = item['item'];
                  final int originalQty = item['originalQty'];
                  final int returnedQty = item['returnedQty'];
                  final int maxQty = item['maxQty'];
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 2,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange[100],
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(color: Colors.orange[700]),
                        ),
                      ),
                      title: Text(
                        originalItem.productName ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الكمية الأصلية: $originalQty'),
                          if (returnedQty > 0)
                            Text(
                              'مرتجع سابقاً: $returnedQty',
                              style: const TextStyle(color: Colors.red, fontSize: 11),
                            ),
                          Text(
                            'المتاح للمرتجع: $maxQty',
                            style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      trailing: SizedBox(
                        width: 100,
                        child: TextField(
                          controller: item['returnQtyController'],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            labelText: 'الكمية',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            hintText: '0',
                            suffixText: '/ $maxQty',
                            suffixStyle: const TextStyle(fontSize: 11),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
            ),
            const Divider(thickness: 2),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange[700]!, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجمالي المرتجع:',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${total.toStringAsFixed(2)} ج',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[700],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : () => _saveReturn(isFullReturn: true),
                    icon: const Icon(Icons.assignment_return),
                    label: const Text('مرتجع كلي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[700],
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : () => _saveReturn(isFullReturn: false),
                    icon: const Icon(Icons.done_all),
                    label: const Text('مرتجع جزئي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
