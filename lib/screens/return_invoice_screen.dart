
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invoices_provider.dart';
import '../providers/products_provider.dart';
import '../providers/customers_provider.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';

class ReturnInvoiceScreen extends StatefulWidget {
  final Invoice originalInvoice;
  
  const ReturnInvoiceScreen({Key? key, required this.originalInvoice}) : super(key: key);

  @override
  State<ReturnInvoiceScreen> createState() => _ReturnInvoiceScreenState();
}

class _ReturnInvoiceScreenState extends State<ReturnInvoiceScreen> {
  late List<Map<String, dynamic>> returnItems;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final invoicesProvider = context.read<InvoicesProvider>();
    final originalItems = invoicesProvider.getInvoiceItems(widget.originalInvoice.id);
    
    returnItems = originalItems.map((item) {
      return {
        'item': item,
        'returnQtyController': TextEditingController(text: '0'),
        'maxQty': item.quantity,
      };
    }).toList();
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

  final invoicesProvider = context.read<InvoicesProvider>();
  final productsProvider = context.read<ProductsProvider>();
  final customersProvider = context.read<CustomersProvider>();

  List<Map<String, dynamic>> validItems = [];

  if (isFullReturn) {
    for (var item in returnItems) {
      InvoiceItem originalItem = item['item'];
      validItems.add({
        'productId': originalItem.productId,
        'productName': originalItem.productName,
        //'description': originalItem.description,
        'quantity': originalItem.quantity,
        'price': originalItem.price,
        'amount': originalItem.amount,
        'costPrice': originalItem.costPrice, // إضافة سعر التكلفة
      });
    }
  } else {
    for (var item in returnItems) {
      int returnQty = int.tryParse(item['returnQtyController'].text) ?? 0;
      if (returnQty > 0) {
        InvoiceItem originalItem = item['item'];
        
        if (returnQty > item['maxQty']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('الكمية المرتجعة لـ "${originalItem.productName}" أكبر من المتاحة'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        validItems.add({
          'productId': originalItem.productId,
          'productName': originalItem.productName,
         // 'description': originalItem.description,
          'quantity': returnQty,
          'price': originalItem.price,
          'amount': returnQty * originalItem.price,
          'costPrice': originalItem.costPrice, // إضافة سعر التكلفة
        });
      }
    }
  }

  if (validItems.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('يجب تحديد كمية واحدة على الأقل'), backgroundColor: Colors.red),
    );
    return;
  }

  setState(() => _isSaving = true);

  final result = await invoicesProvider.saveInvoice(
    customerId: widget.originalInvoice.customerId,
    customerName: widget.originalInvoice.customerName ?? '',
    type: 'مرتجع',
    items: validItems,
    notes: 'مرتجع من فاتورة رقم ${widget.originalInvoice.invoiceNo}',
  );

  if (result['success']) {
    for (var item in validItems) {
      final product = productsProvider.getProductById(item['productId']);
      if (product != null) {
        await productsProvider.updateQuantity(
          product.id,
          product.quantity + (item['quantity'] as int),
        );
      }
    }

    final customer = customersProvider.getCustomerById(widget.originalInvoice.customerId);
    if (customer != null) {
      customer.balance += total;
      await customersProvider.updateCustomer(customer);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حفظ المرتجع رقم ${result['invoiceNo']} بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  } else {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message']), backgroundColor: Colors.red),
      );
    }
  }

  setState(() => _isSaving = false);
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('مرتجع فاتورة ${widget.originalInvoice.invoiceNo}'),
        backgroundColor: Colors.orange[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الفاتورة الأصلية: ${widget.originalInvoice.invoiceNo}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text('العميل: ${widget.originalInvoice.customerName}'),
                    Text('الإجمالي الأصلي: ${widget.originalInvoice.total.toStringAsFixed(2)} ج'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'حدد الكميات المرتجعة:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: returnItems.length,
                itemBuilder: (context, index) {
                  final item = returnItems[index];
                  final InvoiceItem originalItem = item['item'];
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(originalItem.productName ?? 'منتج'),
                      subtitle: Text(
                        'الكمية الأصلية: ${originalItem.quantity} × ${originalItem.price.toStringAsFixed(2)} ج',
                      ),
                      trailing: SizedBox(
                        width: 80,
                        child: TextField(
                          controller: item['returnQtyController'],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: 'الكمية',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            hintText: '0',
                            suffixText: '/ ${item['maxQty']}',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'إجمالي المرتجع: ${total.toStringAsFixed(2)} ج',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : () => _saveReturn(isFullReturn: true),
                    icon: const Icon(Icons.assignment_return),
                    label: const Text('مرتجع كلي'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange[700],
                      side: BorderSide(color: Colors.orange[700]!),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : () => _saveReturn(isFullReturn: false),
                    icon: const Icon(Icons.done),
                    label: const Text('مرتجع جزئي'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green[700],
                      side: BorderSide(color: Colors.green[700]!),
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
