import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:provider/provider.dart';

import '../../models/supplier.dart';
import '../../models/product.dart';
import '../../providers/products_provider.dart';
import '../../widgets/searchable_party_picker.dart';
import 'add_purchase_controller.dart';

class DesktopPurchaseLayout extends StatelessWidget {
  const DesktopPurchaseLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AddPurchaseController>();
    final productsProvider = context.watch<ProductsProvider>();
    final selectedSupplier = ctrl.getSelectedSupplier();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.f2) {
            if (!ctrl.isSaving) ctrl.savePurchase(isMobile: false);
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.f5) {
            ctrl.editLastItem();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 300, child: _buildSidePanel(context, ctrl)),
          Expanded(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _buildHeader(context, ctrl, selectedSupplier),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildDesktopComposer(context, ctrl, productsProvider),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildGridItemsSection(context, ctrl),
                  ),
                ),
                _buildBottomBar(context, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AddPurchaseController ctrl, Supplier? selectedSupplier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6EC)),
      ),
      child: Row(
        children: [
          // استبدل الـ SearchablePartyPicker في الهيدر بهذا الكود
Expanded(
  flex: 2,
  child: Row(
    children: [
      Expanded(
        child: SearchablePartyPicker(
          partyType: PartyType.supplier,
          selectedId: ctrl.selectedSupplierId,
          label: 'المورد',
          onSelected: (id, name, balance) => ctrl.selectSupplier(id, name),
        ),
      ),
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'إضافة مورد جديد',
        icon: const Icon(Icons.person_add_alt_1, color: Color(0xFF7E97A4)),
        onPressed: () => ctrl.openAddSupplierDialog(context),
      ),
    ],
  ),
),
          const SizedBox(width: 12),
          if (selectedSupplier != null) _buildSupplierBalanceCard(selectedSupplier),
          if (selectedSupplier != null) const SizedBox(width: 12),
          Expanded(
            flex: 1,
            child: TextField(
              controller: ctrl.referenceNoController,
              decoration: ctrl.inputDecoration('رقم فاتورة المورد (اختياري)', Icons.receipt_long),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<String>(
              value: ctrl.invoiceType,
              decoration: ctrl.inputDecoration('طريقة الدفع', Icons.payments_outlined),
              items: ctrl.invoiceTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) {
                if (v != null) ctrl.setInvoiceType(v);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupplierBalanceCard(Supplier supplier) {
    final balanceColor = supplier.balance.abs() < 0.01
        ? Colors.grey
        : supplier.balance > 0 ? Colors.red.shade400 : Colors.green.shade600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: supplier.balance.abs() < 0.01 ? Colors.grey.shade100 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDDE5EA)),
      ),
      child: Column(
        children: [
          const Text('رصيد المورد', style: TextStyle(fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            supplier.balance.abs() < 0.01 ? '0.00' : supplier.balance.toStringAsFixed(2),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: balanceColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldColumn(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 6, bottom: 6),
          child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
        ),
        child,
      ],
    );
  }

  Widget _buildDesktopComposer(BuildContext context, AddPurchaseController ctrl, ProductsProvider productsProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6EC)),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: _buildFieldColumn(
                  'اسم المنتج أو الباركود',
                  Row(
                    children: [
                      Expanded(
                        child: TypeAheadField<Product>(
                          textFieldConfiguration: TextFieldConfiguration(
                            controller: ctrl.mobileProductController,
                            focusNode: ctrl.mobileProductFocus,
                            decoration: ctrl.inputDecoration('ابحث، امسح الباركود، أو أضف جديد', Icons.search, isHint: true),
                            onSubmitted: ctrl.handleMobileDraftValue,
                          ),
                          suggestionsCallback: (pattern) {
                            if (pattern.isEmpty) return [];
                            return productsProvider.products
                                .where((p) =>
                                    p.name.toLowerCase().contains(pattern.toLowerCase()) ||
                                    (p.barcode != null && p.barcode!.contains(pattern)))
                                .take(8)
                                .toList();
                          },
                          itemBuilder: (_, Product p) => ListTile(
                            title: Text(p.name),
                            subtitle: Text('شراء: ${p.purchasePrice} | متوفر: ${p.quantity}'),
                          ),
                          onSuggestionSelected: ctrl.selectMobileDraftProduct,
                          noItemsFoundBuilder: (_) => ListTile(
                            leading: const Icon(Icons.add_circle_outline, color: Color(0xFF7F98A6)),
                            title: const Text('غير موجود - اضغط لإضافته كمنتج جديد'),
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              // 🔴 التعديل هنا لتمرير الكلمة للدالة الذكية
                              ctrl.handleMobileDraftValue(ctrl.mobileProductController.text);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'إضافة منتج جديد يدوياً',
                        onPressed: () => ctrl.openQuickAddProductDialog(),
                        icon: const Icon(Icons.add_box, color: Color(0xFF8C9DA8), size: 32),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _buildFieldColumn(
                  'الوصف (اختياري)',
                  TextField(
                    controller: ctrl.mobileDescController,
                    textInputAction: TextInputAction.next,
                    decoration: ctrl.inputDecoration('ملاحظة...', Icons.edit_note, isHint: true),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 90,
                child: _buildFieldColumn(
                  'الكمية',
                  TextField(
                    controller: ctrl.mobileQtyController,
                    focusNode: ctrl.mobileQtyFocus,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: ctrl.inputDecoration('1', Icons.numbers, isHint: true).copyWith(prefixIcon: null),
                    onSubmitted: (_) => FocusScope.of(context).requestFocus(ctrl.mobilePriceFocus),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 100,
                child: _buildFieldColumn(
                  'سعر الشراء',
                  TextField(
                    controller: ctrl.mobilePriceController,
                    focusNode: ctrl.mobilePriceFocus,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: ctrl.inputDecoration('0.0', Icons.price_change_outlined, isHint: true).copyWith(prefixIcon: null),
                    onSubmitted: (_) => ctrl.commitMobileDraft(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (ctrl.hasPendingMobileDraft) ...[
                IconButton(
                  onPressed: () => ctrl.clearMobileDraft(),
                  icon: const Icon(Icons.close, color: Colors.redAccent),
                  tooltip: 'مسح',
                ),
                const SizedBox(width: 6),
              ],
              ElevatedButton.icon(
                onPressed: ctrl.commitMobileDraft,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('إضافة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8C9DA8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F6),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFDCE6EC)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.keyboard, size: 14, color: Color(0xFF7A909B)),
                SizedBox(width: 6),
                Text(
                  'لتعديل كمية أو سعر آخر منتج تمت إضافته، اضغط على [F5]',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF7A909B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridItemsSection(BuildContext context, AddPurchaseController ctrl) {
    final items = ctrl.confirmedItemsEntries;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined, color: Color(0xFF7A909B)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('المنتجات المضافة للفاتورة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF546874))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFEAF3F7), borderRadius: BorderRadius.circular(20)),
                child: Text('${items.length} منتج', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF607985))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? Center(child: Text('لم يتم إضافة منتجات بعد.', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)))
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 400,
                      mainAxisExtent: 130,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final number = index + 1;
                      final originalIndex = items[index].key;
                      final item = items[index].value;
                      return _buildDesktopItemCard(ctrl, originalIndex, item, number);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopItemCard(AddPurchaseController ctrl, int originalIndex, Map<String, dynamic> item, int number) {
    final product = item['selectedProduct'] as Product?;
    if (product == null) return const SizedBox.shrink();

    final qty = double.tryParse((item['qtyController'] as TextEditingController).text) ?? 0;
    final price = double.tryParse((item['priceController'] as TextEditingController).text) ?? 0;
    final desc = (item['descController'] as TextEditingController).text.trim();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE6EC)),
        boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: const Color(0xFFEAF3F7),
                child: Text('$number', style: const TextStyle(fontSize: 11, color: Color(0xFF607985))),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF455A64))),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => ctrl.editMobileItem(originalIndex),
                icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF6F8792)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => ctrl.removeLineItem(originalIndex),
                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
          ] else ...[
            const SizedBox(height: 14),
          ],
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _infoChip('الكمية', qty.toStringAsFixed(qty % 1 == 0 ? 0 : 2)),
              _infoChip('سعر الشراء', price.toStringAsFixed(2)),
              _infoChip('الإجمالي', (qty * price).toStringAsFixed(2), isTotal: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(String label, String value, {bool isTotal = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isTotal ? const Color(0xFFEFF5F8) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
          Text(value, style: TextStyle(fontWeight: isTotal ? FontWeight.bold : FontWeight.w600, color: isTotal ? const Color(0xFF4F6B78) : const Color(0xFF607985))),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, AddPurchaseController ctrl) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE6EC)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl.notesController,
              maxLines: 2,
              decoration: ctrl.inputDecoration('ملاحظات الفاتورة', Icons.notes_outlined),
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF5F8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD7E1E8)),
            ),
            child: Column(
              children: [
                const Text('الإجمالي النهائي', style: TextStyle(color: Color(0xFF607985))),
                const SizedBox(height: 4),
                Text(ctrl.total.toStringAsFixed(2), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF607985))),
              ],
            ),
          ),
          const SizedBox(width: 16),
          OutlinedButton.icon(
            onPressed: ctrl.isSaving ? null : ctrl.confirmCancel,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('إلغاء [Esc]'),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18)),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: ctrl.isSaving ? null : () => ctrl.savePurchase(isMobile: false),
            icon: ctrl.isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
            label: Text(ctrl.isSaving ? 'جاري الحفظ...' : 'حفظ الفاتورة [F2]'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8C9DA8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidePanel(BuildContext context, AddPurchaseController ctrl) {
    final history = ctrl.getSupplierTransactions();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: Color(0xFFDCE6EC))),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Color(0xFFE8F0F4)),
            child: const Row(
              children: [
                Icon(Icons.history, color: Color(0xFF5F7480)),
                SizedBox(width: 8),
                Text('سجل المورد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF5F7480))),
              ],
            ),
          ),
          Expanded(
            child: ctrl.selectedSupplierId == null
                ? Center(child: Text('اختر المورد أولاً', style: TextStyle(color: Colors.grey.shade500)))
                : history.isEmpty
                    ? Center(child: Text('لا توجد حركات سابقة', style: TextStyle(color: Colors.grey.shade500)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: history.length,
                        itemBuilder: (_, index) {
                          final t = history[index];
                          final isInvoice = t['type'] == 'invoice';
                          final amount = t['amount'] as double;
                          final color = isInvoice ? Colors.blueGrey : const Color(0xFF89A798);

                          return Card(
                            elevation: 0,
                            color: color.withOpacity(.08),
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: color.withOpacity(.2))),
                            child: ListTile(
                              dense: true,
                              title: Text(isInvoice ? 'فاتورة #${t['invoiceNo']}' : 'سند دفع', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              trailing: Text(amount.toStringAsFixed(2), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}