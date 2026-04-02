import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:provider/provider.dart';

import '../../helpers/barcode_scanner_helper.dart';
import '../../models/customer.dart';
import '../../models/product.dart';
import '../../providers/products_provider.dart';
import '../../widgets/searchable_party_picker.dart';
import 'add_sale_controller.dart';
import 'package:flutter/services.dart';

class MobileSaleLayout extends StatelessWidget {
  const MobileSaleLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AddSaleController>();
    final productsProvider = context.watch<ProductsProvider>();
    final selectedCustomer = ctrl.getSelectedCustomer();

    return Column(
      children: [
        // 1. الهيدر المبسط (العميل + قائمة الإعدادات)
        _buildCleanHeader(context, ctrl, selectedCustomer),
        
        // 2. شريط البحث السريع وكاميرا الباركود
        _buildSearchAndScan(context, ctrl, productsProvider),
        
        // 3. سلة المشتريات (كروت المنتجات)
        Expanded(
          child: _buildCartList(context, ctrl),
        ),
      ],
    );
  }

  // ── 1. الهيدر المبسط ──────────────────────────────────────────
 // ── 1. الهيدر المبسط ──────────────────────────────────────────
  Widget _buildCleanHeader(BuildContext context, AddSaleController ctrl, Customer? customer) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SearchablePartyPicker(
              partyType: PartyType.customer,
              selectedId: ctrl.selectedCustomerId,
              label: 'العميل (نقدي كافتراضي)',
              onSelected: (id, name, balance) => ctrl.selectCustomer(id, name),
            ),
          ),
          const SizedBox(width: 8),
          // قائمة الخيارات الإضافية (النسخة المصلحة)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Color(0xFF546874)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (value) {
              if (value == 'notes') {
                _openNotesSheet(context, ctrl);
              } else if (value == 'history') {
                _openHistorySheet(context, ctrl);
              } else if (value == 'add_customer') {
                ctrl.openAddCustomerDialog(context);
              } else if (value == 'toggle_invoice') {
                ctrl.setInvoiceType(ctrl.invoiceType == 'نقدي' ? 'آجل' : 'نقدي');
              } else if (value == 'toggle_price') {
                ctrl.setCustomerType(ctrl.customerType == 'قطاعي' ? 'تجاري' : 'قطاعي');
              }
            },
            itemBuilder: (ctx) => [
              _buildPopupOption('toggle_invoice', 'نوع البيع: ${ctrl.invoiceType}', Icons.swap_horiz),
              _buildPopupOption('toggle_price', 'نوع السعر: ${ctrl.customerType}', Icons.sell_outlined),
              const PopupMenuDivider(),
              _buildPopupOption('notes', 'ملاحظات الفاتورة', Icons.notes_outlined),
              if (ctrl.selectedCustomerId != null)
                _buildPopupOption('history', 'سجل العميل', Icons.history),
              _buildPopupOption('add_customer', 'إضافة عميل جديد', Icons.person_add_alt_1),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildPopupOption(String value, String text, IconData icon) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF7A9BAA)),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14, color: Color(0xFF546874))),
        ],
      ),
    );
  }

  // ── 2. شريط البحث والماسح ──────────────────────────────────────
  Widget _buildSearchAndScan(BuildContext context, AddSaleController ctrl, ProductsProvider productsProvider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TypeAheadField<Product>(
              textFieldConfiguration: TextFieldConfiguration(
                controller: ctrl.mobileProductController,
                focusNode: ctrl.mobileProductFocus,
                decoration: InputDecoration(
                  hintText: 'ابحث باسم المنتج أو الباركود...',
                  hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF8C9DA8)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDCE6EC))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDCE6EC))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF8C9DA8))),
                ),
                onSubmitted: ctrl.handleMobileDraftValue,
              ),
              suggestionsCallback: (pattern) {
                if (pattern.isEmpty) return [];
                return productsProvider.products
                    .where((p) => p.name.toLowerCase().contains(pattern.toLowerCase()) || (p.barcode != null && p.barcode!.contains(pattern)))
                    .take(8)
                    .toList();
              },
              itemBuilder: (_, Product p) => ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('${p.salePrice} ج.م | متاح: ${p.quantity}', style: const TextStyle(fontSize: 12)),
              ),
              onSuggestionSelected: (product) {
                // 🔴 هنا السحر: مجرد ما يختار، المنتج ينزل السلة فوراً
                ctrl.selectMobileDraftProduct(product);
              },
            ),
          ),
         if (BarcodeScannerHelper.hasCameraScanner) ...[
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF8C9DA8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                tooltip: 'مسح الباركود بالكاميرا',
                onPressed: () async {
                  FocusManager.instance.primaryFocus?.unfocus();
                  final code = await BarcodeScannerHelper.scan(context);
                  
                  if (code != null && context.mounted) {
                    await Future.delayed(const Duration(milliseconds: 400));
                    
                    if (context.mounted) {
                      // 1. اهتزاز الموبايل (النسخة الأقوى)
                      HapticFeedback.vibrate(); 
                      
                      // 2. تشغيل ملف الصوت بأمان تام
                      try {
                        final player = AudioPlayer();
                        await player.play(AssetSource('sounds/beep.mp3'));
                      } catch (e) {
                        debugPrint('خطأ في تشغيل الصوت: $e');
                      }
                      
                      // 3. إضافة المنتج للسلة
                      ctrl.handleMobileDraftValue(code);
                    }
                  }
                },
              ),
            ),
          ],
        ],
      ),  
    );
  }

  // ── 3. سلة المشتريات ───────────────────────────────────────────
  Widget _buildCartList(BuildContext context, AddSaleController ctrl) {
    final items = ctrl.confirmedItemsEntries;

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.blueGrey.shade100),
            const SizedBox(height: 16),
            const Text('السلة فارغة', style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('استخدم البحث أو الكاميرا لإضافة منتجات', style: TextStyle(color: Colors.grey, fontSize: 14)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final originalIndex = items[index].key;
        final item = items[index].value;
        final product = item['selectedProduct'] as Product?;
        if (product == null) return const SizedBox.shrink();

        final qtyCtrl = item['qtyController'] as TextEditingController;
        final priceCtrl = item['priceController'] as TextEditingController;
        
        final qty = double.tryParse(qtyCtrl.text) ?? 1;
        final price = double.tryParse(priceCtrl.text) ?? 0;
        final isDiscount = product.type == 'discount';

        // كارت السحب للمسح (Swipe to delete)
        return Dismissible(
          key: ValueKey(product.id + originalIndex.toString()),
          direction: DismissDirection.endToStart,
          onDismissed: (direction) => ctrl.removeLineItem(originalIndex),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.delete_outline, color: Colors.white, size: 30),
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE6EC)),
              boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: Row(
              children: [
                // صورة أو أيقونة
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(color: isDiscount ? Colors.red.shade50 : const Color(0xFFEAF3F7), borderRadius: BorderRadius.circular(12)),
                  child: Icon(isDiscount ? Icons.money_off : Icons.inventory_2_outlined, color: isDiscount ? Colors.red.shade300 : const Color(0xFF7A9BAA)),
                ),
                const SizedBox(width: 12),
                
                // التفاصيل
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF455A64))),
                      const SizedBox(height: 4),
                      Text(
                        '${isDiscount ? '-' : ''}$price ج.م',
                        style: TextStyle(fontWeight: FontWeight.bold, color: isDiscount ? Colors.red : const Color(0xFF8C9DA8)),
                      ),
                    ],
                  ),
                ),
                
                // أزرار التحكم في الكمية (بتختفي في حالة الخصم)
                if (!isDiscount)
                  Row(
                    children: [
                      _qtyBtn(Icons.remove, () => _updateQty(ctrl, qtyCtrl, -1, product.quantity, product.type == 'inventory')),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(qty.toStringAsFixed(qty % 1 == 0 ? 0 : 2), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                      _qtyBtn(Icons.add, () => _updateQty(ctrl, qtyCtrl, 1, product.quantity, product.type == 'inventory')),
                    ],
                  )
                else
                  Text('- ${price.toStringAsFixed(2)} ج', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F8FB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFDCE6EC)),
        ),
        child: Icon(icon, size: 18, color: const Color(0xFF546874)),
      ),
    );
  }

  // 🔴 حركة ذكية لتحديث الكمية والإجمالي بدون لمس الـ Controller
  void _updateQty(AddSaleController ctrl, TextEditingController qtyCtrl, double delta, int maxQty, bool isInventory) {
    double currentQty = double.tryParse(qtyCtrl.text) ?? 1;
    double newQty = currentQty + delta;

    if (newQty < 1) newQty = 1;
    if (isInventory && newQty > maxQty) {
      ctrl.showSnack('الكمية المتاحة في المخزن $maxQty فقط', Colors.red);
      return;
    }

    qtyCtrl.text = newQty.toStringAsFixed(newQty % 1 == 0 ? 0 : 2);
    // تريكة لتحديث الـ UI والإجمالي (لأن تغيير التيكست مش بيعمل ريفرش توتال لوحده)
    ctrl.setInvoiceType(ctrl.invoiceType); 
  }

  // ── Bottom Bar (مهم جداً للـ Screen الأب) ───────────
  static Widget buildBottomBar(BuildContext context, AddSaleController ctrl) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
          boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, -4))],
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('الإجمالي المطلوب', style: TextStyle(fontSize: 12, color: Colors.grey)),
                Text(
                  '${ctrl.total.toStringAsFixed(2)} ج',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF546874)),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: ctrl.isSaving ? null : () => ctrl.saveSale(isMobile: true),
                icon: ctrl.isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.point_of_sale),
                label: Text(ctrl.isSaving ? 'جاري...' : 'حفظ الفاتورة', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8C9DA8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Dialogs & Sheets (زي ما هما من النسخة القديمة) ──────────
  void _openHistorySheet(BuildContext context, AddSaleController ctrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SizedBox(height: MediaQuery.of(context).size.height * 0.72, child: _buildSidePanel(context, ctrl)),
    );
  }

 void _openNotesSheet(BuildContext context, AddSaleController ctrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        // 🔴 الـ ctx هنا بيسمع للـ Keyboard عشان يرفع الشاشة
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FBFD), 
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          // 🔴 الـ SingleChildScrollView هو اللي بيمنع الـ Error وبيخليها تسكرول
          child: SingleChildScrollView( 
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 48, height: 5, decoration: BoxDecoration(color: const Color(0xFFD0D9DE), borderRadius: BorderRadius.circular(20))),
                const SizedBox(height: 14),
                const Row(children: [
                  Icon(Icons.notes_outlined, color: Color(0xFF7A9BAA)),
                  SizedBox(width: 8),
                  Text('ملاحظات الفاتورة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF546874))),
                ]),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl.notesController,
                  maxLines: 5, minLines: 4, autofocus: true,
                  decoration: ctrl.inputDecoration('اكتب الملاحظات هنا', Icons.edit_note),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.check),
                    label: const Text('تم'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidePanel(BuildContext context, AddSaleController ctrl) {
    final transactions = ctrl.getCustomerTransactions();
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: Color(0xFFE8F0F4), borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
          child: const Text('سجل العميل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF5F7480))),
        ),
        const SizedBox(height: 8),
        if (ctrl.selectedCustomerId == null)
          const Expanded(child: Center(child: Text('اختر العميل لعرض السجل')))
        else if (transactions.isEmpty)
          const Expanded(child: Center(child: Text('لا توجد معاملات')))
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: transactions.length,
              itemBuilder: (_, index) {
                final t = transactions[index];
                final isInvoice = t['type'] == 'invoice';
                final amount = t['amount'] as double;
                final date = t['date'] as DateTime;
                final color = isInvoice ? const Color(0xFF91A5B2) : t['type'] == 'receipt' ? const Color(0xFF89A798) : const Color(0xFFB69CA5);

                return Card(
                  elevation: 0,
                  color: color.withOpacity(.10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: color.withOpacity(.15))),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: color.withOpacity(.18), child: Icon(isInvoice ? Icons.receipt_long : t['type'] == 'receipt' ? Icons.call_received : Icons.call_made, color: color, size: 18)),
                    title: Text(isInvoice ? 'فاتورة ${t['invoiceNo']}' : t['type'] == 'receipt' ? 'سند قبض' : 'سند صرف', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}', style: TextStyle(color: Colors.grey.shade600)),
                    trailing: Text(amount.toStringAsFixed(2), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}