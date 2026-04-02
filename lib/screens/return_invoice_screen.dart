import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/invoices_provider.dart';
import '../providers/ledger_provider.dart';
import '../providers/products_provider.dart';
import '../providers/customers_provider.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';

// ── ألوان الثيم الثلجي البرتقالي ─────────────────────
const _kBg       = Color(0xFFF3F8FB);
const _kCardBg   = Color(0xFFF8FBFD);
const _kBorder   = Color(0xFFDCE6EC);
const _kAccent   = Color(0xFFD4722A);
const _kMuted    = Color(0xFF607985);

class ReturnInvoiceScreen extends StatefulWidget {
  final Invoice originalInvoice;

  const ReturnInvoiceScreen({
    super.key,
    required this.originalInvoice,
  });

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
    final originalItems =
        invoicesProvider.getInvoiceItems(widget.originalInvoice.id);

    returnItems = originalItems.map((item) {
      final relatedReturns = invoicesProvider.invoices
          .where((inv) =>
              inv.type == 'مرتجع' &&
              inv.notes != null &&
              inv.notes!.contains(
                  'فاتورة رقم ${widget.originalInvoice.invoiceNo}'))
          .toList();

      int totalReturnedQty = 0;
      for (var returnInvoice in relatedReturns) {
        final returnInvoiceItems =
            invoicesProvider.getInvoiceItems(returnInvoice.id);
        final matchingItem = returnInvoiceItems.firstWhere(
          (ri) => ri.productId == item.productId,
          orElse: () => InvoiceItem(
            id: '', invoiceId: '', productId: '', productName: '',
            quantity: 0, price: 0, amount: 0, costPrice: 0,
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

  double get total => returnItems.fold(0.0, (sum, item) {
        final qty =
            int.tryParse(item['returnQtyController'].text) ?? 0;
        final originalItem = item['item'] as InvoiceItem;
        return sum + (qty * originalItem.price);
      });

  double get _fullTotal => returnItems.fold(0.0, (sum, item) {
        final maxQty = item['maxQty'] as int;
        final originalItem = item['item'] as InvoiceItem;
        return sum + (maxQty * originalItem.price);
      });

  // ── هل الفاتورة الأصلية آجل ──────────────────────────
  bool get _isOriginalDeferred =>
      widget.originalInvoice.type == 'آجل' ||
      widget.originalInvoice.type == 'شراء-آجل';

 Future<void> _saveReturn({required bool isFullReturn}) async {
    if (_isSaving) return;

    final invoicesP  = context.read<InvoicesProvider>();
    final productsP  = context.read<ProductsProvider>();
    final ledgerP    = context.read<LedgerProvider>();

    final List<InvoiceItem> validItems = [];
    
    // 🔴 المتغيرات الجديدة لفصل البضاعة عن الخدمات
    double returnInventoryTotal = 0.0;
    double returnServiceTotal = 0.0;
    double returnTotalCost = 0.0;
    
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
        returnTotalCost += returnQty * originalItem.costPrice;
      }

      validItems.add(InvoiceItem(
        id: const Uuid().v4(), invoiceId: newInvoiceId, productId: originalItem.productId,
        productName: originalItem.productName, quantity: returnQty, price: originalItem.price,
        amount: amount, costPrice: originalItem.costPrice,
      ));
    }

    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم تحدد كمية للمرتجع'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isSaving = true);
    final double returnTotal = returnInventoryTotal + returnServiceTotal;
    final newInvoiceNo = DateTime.now().millisecondsSinceEpoch % 100000;
    final newInvoice = Invoice(
      id: newInvoiceId, invoiceNo: newInvoiceNo, date: DateTime.now(),
      customerId: widget.originalInvoice.customerId, customerName: widget.originalInvoice.customerName ?? '',
      type: 'مرتجع', subtotal: returnTotal, total: returnTotal,
      notes: 'مرتجع من فاتورة رقم ${widget.originalInvoice.invoiceNo}',
    );

    try {
      final result = await invoicesP.addInvoice(newInvoice, validItems);

      if (result['success'] == true) {
        // ✅ إرجاع الكميات للمخزون (للبضاعة فقط)
        for (var item in validItems) {
          final product = productsP.getProductById(item.productId);
          if (product != null && product.type == 'inventory') { // <-- الشرط السحري
            await productsP.updateQuantity(product.id, product.quantity + item.quantity);
          }
        }

        // ✅ ترحيل القيد المحاسبي بالمتغيرات الجديدة
        await ledgerP.postSaleReturn(
          invoiceId: newInvoice.id,
          invoiceNo: newInvoice.invoiceNo.toString(),
          totalInventorySalesReturn: returnInventoryTotal,
          totalServiceSalesReturn: returnServiceTotal,
          totalCost: returnTotalCost,
          customerId: widget.originalInvoice.customerId,
          isCash: !_isOriginalDeferred,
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

  // ═══════════════════ BUILD ════════════════════════════
  @override
  Widget build(BuildContext context) {
    if (returnItems.isEmpty) {
      return Scaffold(
        backgroundColor: _kBg,
        appBar: _buildAppBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_circle_outline,
                    size: 72, color: Colors.green.shade400),
              ),
              const SizedBox(height: 20),
              const Text(
                'تم إرجاع كل المنتجات',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'لا توجد كميات متبقية في هذه الفاتورة',
                style: TextStyle(color: _kMuted, fontSize: 14),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                label: const Text('رجوع',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kAccent,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _kBg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // ── بطاقة الفاتورة الأصلية ───────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: _OriginalInvoiceCard(
                invoice: widget.originalInvoice),
          ),
          const SizedBox(height: 12),
          // ── عنوان القائمة ─────────────────────────────
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.list_alt_outlined, color: _kAccent, size: 20),
                SizedBox(width: 8),
                Text('حدد الكميات المرتجعة',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // ── قائمة المنتجات ────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
              itemCount: returnItems.length,
              itemBuilder: (_, i) {
                final item = returnItems[i];
                final originalItem = item['item'] as InvoiceItem;
                return _ReturnItemCard(
                  index: i,
                  item: originalItem,
                  originalQty: item['originalQty'] as int,
                  returnedQty: item['returnedQty'] as int,
                  maxQty: item['maxQty'] as int,
                  controller:
                      item['returnQtyController'] as TextEditingController,
                  onChanged: () => setState(() {}),
                );
              },
            ),
          ),
          // ── الإجمالي والأزرار ─────────────────────────
          _buildBottomBar(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: _kAccent,
      elevation: 0,
      title: Text(
        'مرتجع فاتورة رقم ${widget.originalInvoice.invoiceNo}',
        style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _kBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // إجمالي المرتجع
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _kAccent.withOpacity(.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kAccent.withOpacity(.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('إجمالي المرتجع:',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  '${total.toStringAsFixed(2)} ج',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _kAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // الأزرار
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'مرتجع كلي',
                  subtitle: '${_fullTotal.toStringAsFixed(2)} ج',
                  icon: Icons.assignment_return_outlined,
                  color: _kAccent,
                  isLoading: _isSaving,
                  onPressed: () => _showConfirmDialog(isFullReturn: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  label: 'مرتجع جزئي',
                  subtitle: '${total.toStringAsFixed(2)} ج',
                  icon: Icons.done_all_outlined,
                  color: const Color(0xFF4E8C6B),
                  isLoading: _isSaving,
                  onPressed: () => _showConfirmDialog(isFullReturn: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showConfirmDialog({required bool isFullReturn}) {
    final amount =
        isFullReturn ? _fullTotal : total;
    if (!isFullReturn && total == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('حدد كمية أولاً'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        backgroundColor: _kCardBg,
        title: Text(isFullReturn ? 'تأكيد المرتجع الكلي' : 'تأكيد المرتجع الجزئي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('المبلغ: ${amount.toStringAsFixed(2)} ج',
                style: const TextStyle(fontWeight: FontWeight.bold,
                    fontSize: 16)),
            const SizedBox(height: 6),
            // تنبيه لو الفاتورة الأصلية نقدي
            if (!_isOriginalDeferred)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.amber.shade700, size: 16),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'الفاتورة الأصلية نقدي — لن يتأثر رصيد العميل',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            if (_isOriginalDeferred)
              const Text(
                'سيتم خصم المبلغ من رصيد العميل',
                style: TextStyle(color: _kMuted, fontSize: 13),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _saveReturn(isFullReturn: isFullReturn);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('تأكيد',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════
//                      WIDGETS
// ═════════════════════════════════════════════════════════

class _OriginalInvoiceCard extends StatelessWidget {
  const _OriginalInvoiceCard({required this.invoice});
  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _kAccent.withOpacity(.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.receipt_long_outlined,
                color: _kAccent, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('فاتورة رقم ${invoice.invoiceNo}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: _kAccent.withOpacity(.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _kAccent.withOpacity(.25)),
                      ),
                      child: Text(invoice.type,
                          style: const TextStyle(
                              fontSize: 11,
                              color: _kAccent,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(invoice.customerName ?? '—',
                    style: const TextStyle(color: _kMuted, fontSize: 13)),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${invoice.date.day}/${invoice.date.month}/${invoice.date.year}',
                      style: TextStyle(
                          color: Colors.blueGrey.shade400,
                          fontSize: 12),
                    ),
                    Text(
                      '${invoice.total.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                          color: _kAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReturnItemCard extends StatelessWidget {
  const _ReturnItemCard({
    required this.index,
    required this.item,
    required this.originalQty,
    required this.returnedQty,
    required this.maxQty,
    required this.controller,
    required this.onChanged,
  });

  final int index, originalQty, returnedQty, maxQty;
  final InvoiceItem item;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final currentQty = int.tryParse(controller.text) ?? 0;
    final isValid = currentQty <= maxQty;
    final progress = maxQty > 0 ? (currentQty / maxQty).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isValid ? _kBorder : Colors.red.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // رقم + اسم المنتج
              CircleAvatar(
                backgroundColor: _kAccent.withOpacity(.10),
                radius: 18,
                child: Text('${index + 1}',
                    style: const TextStyle(
                        color: _kAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.productName ?? '',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    Text(
                      '${item.price.toStringAsFixed(2)} ج / قطعة',
                      style: const TextStyle(
                          color: _kMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              // حقل الكمية
              SizedBox(
                width: 90,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  onChanged: (_) => onChanged(),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: isValid ? _kAccent : Colors.red),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 8),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                            color: isValid
                                ? _kBorder
                                : Colors.red)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                            color: isValid
                                ? _kBorder
                                : Colors.red.shade300)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                            color: isValid ? _kAccent : Colors.red,
                            width: 1.5)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // شريط الكميات
          Row(
            children: [
              _QtyBadge(
                label: 'الأصلي',
                value: originalQty,
                color: Colors.blueGrey,
              ),
              if (returnedQty > 0) ...[
                const SizedBox(width: 6),
                _QtyBadge(
                  label: 'مرتجع سابقاً',
                  value: returnedQty,
                  color: Colors.red.shade400,
                ),
              ],
              const SizedBox(width: 6),
              _QtyBadge(
                label: 'المتاح',
                value: maxQty,
                color: Colors.green.shade600,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // شريط التقدم
          if (currentQty > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.blueGrey.shade100,
                valueColor: AlwaysStoppedAnimation<Color>(
                    isValid ? _kAccent : Colors.red),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${(progress * 100).toInt()}٪ من المتاح',
                style: TextStyle(
                    color: isValid ? _kAccent : Colors.red,
                    fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(.2)),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 11, color: color),
          children: [
            TextSpan(text: label),
            TextSpan(
              text: ' $value',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isLoading,
    required this.onPressed,
  });

  final String label, subtitle;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(height: 2),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                Text(subtitle,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 11)),
              ],
            ),
    );
  }
}