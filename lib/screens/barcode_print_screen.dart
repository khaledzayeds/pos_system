import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/receipt_printer_service.dart';

const kBgColor = Color(0xFFF3F8FB);
const kSurfaceColor = Color(0xFFFFFFFF);
const kBorderColor = Color(0xFFDCE6EC);
const kText1Color = Color(0xFF37474F);
const kText2Color = Color(0xFF78909C);
const kBlueColor = Color(0xFF1E88E5);

enum BarcodePrintMode { continuous, separateCut }
enum PaperSize { mm80, a4 }
enum LabelLayout { horizontalSingle, verticalTriple }

class BarcodePrintScreen extends StatefulWidget {
  const BarcodePrintScreen({super.key});

  @override
  State<BarcodePrintScreen> createState() => _BarcodePrintScreenState();
}

class _BarcodePrintScreenState extends State<BarcodePrintScreen> {
  String searchQuery = '';
  String selectedFilter = 'الكل';
  bool qtyMode = false;
  
  BarcodePrintMode printMode = BarcodePrintMode.continuous;
  PaperSize selectedPaperSize = PaperSize.mm80;
  LabelLayout selectedLayout = LabelLayout.horizontalSingle;
  bool showPrice = true;

  final Map<String, int> printQuantities = {};
  bool isPrinting = false;

  final List<String> filters = ['الكل', 'MEZ', 'باركود آخر', 'آخر فاتورة مشتريات'];

  int _getPrintQty(Product p) {
    if (printQuantities.containsKey(p.id)) {
      return printQuantities[p.id]!;
    }
    return qtyMode ? p.quantity : 1;
  }

  void _updateQty(String productId, int newQty) {
    if (newQty < 0) newQty = 0;
    setState(() {
      printQuantities[productId] = newQty;
    });
  }

  void _toggleQtyMode() {
    setState(() {
      qtyMode = !qtyMode;
      printQuantities.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 🔴 تحديد نوع الشاشة
    final isMobile = MediaQuery.of(context).size.width < 800;

    final productsProv = context.watch<ProductsProvider>();
    final invoicesProv = context.watch<InvoicesProvider>();

    List<String> lastPurchaseProductIds = [];
    if (selectedFilter == 'آخر فاتورة مشتريات') {
      final purchases = invoicesProv.invoices.where((i) => i.type == 'purchase').toList()..sort((a, b) => b.date.compareTo(a.date));
      if (purchases.isNotEmpty) {
        lastPurchaseProductIds = invoicesProv.invoiceItems.where((item) => item.invoiceId == purchases.first.id).map((item) => item.productId).toList();
      }
    }

    final filteredProducts = productsProv.products.where((p) {
      if (searchQuery.isNotEmpty) {
        final matchName = p.name.toLowerCase().contains(searchQuery.toLowerCase());
        final matchBarcode = p.barcode?.toLowerCase().contains(searchQuery.toLowerCase()) ?? false;
        if (!matchName && !matchBarcode) return false;
      }
      if (selectedFilter == 'MEZ') return p.barcode != null && p.barcode!.startsWith('MEZ');
      if (selectedFilter == 'باركود آخر') return p.barcode != null && !p.barcode!.startsWith('MEZ') && p.barcode!.isNotEmpty;
      if (selectedFilter == 'آخر فاتورة مشتريات') return lastPurchaseProductIds.contains(p.id);
      return true;
    }).toList();

    int totalLabelsToPrint = 0;
    for (final p in filteredProducts) {
      totalLabelsToPrint += _getPrintQty(p);
    }

    return Scaffold(
      backgroundColor: kBgColor,
      appBar: AppBar(
        title: const Text('طباعة الباركود', style: TextStyle(color: kText1Color, fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.white,
        foregroundColor: kText1Color,
        elevation: 0,
        actions: [
          // 🔴 زرار إعدادات الطباعة للموبايل بس
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: kBlueColor),
              tooltip: 'إعدادات الطباعة',
              onPressed: () => _showMobileSettingsSheet(context),
            ),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── القسم الأساسي (المنتجات) ──
          Expanded(
            flex: isMobile ? 1 : 3, // في الموبايل بياخد الشاشة كلها
            child: Column(
              children: [
                _buildSearchAndFilters(),
                Expanded(child: _buildProductsList(filteredProducts)),
                // 🔴 شريط الطباعة السفلي للموبايل بس
                if (isMobile) _buildMobileBottomBar(totalLabelsToPrint, filteredProducts),
              ],
            ),
          ),
          
          // ── اللوحة الجانبية (للديسكتوب فقط) ──
          if (!isMobile) ...[
            Container(width: 1, color: kBorderColor),
            SizedBox(
              width: 320, // عرض ثابت بدل نسبة عشان ميعملش Overflow في الشاشات المتوسطة
              child: _buildSettingsPanel(totalLabelsToPrint, filteredProducts, isDesktop: true),
            ),
          ],
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // مكونات الواجهة الأساسية
  // ══════════════════════════════════════════════════════════

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'ابحث باسم المنتج أو الباركود...',
              prefixIcon: const Icon(Icons.search, color: kText2Color),
              filled: true,
              fillColor: kBgColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: (v) => setState(() => searchQuery = v),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Icon(Icons.filter_list, size: 18, color: kText2Color),
                const SizedBox(width: 8),
                ...filters.map((filter) {
                  final isSelected = selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      onSelected: (val) { if (val) setState(() => selectedFilter = filter); },
                      selectedColor: kBlueColor.withOpacity(0.15),
                      labelStyle: TextStyle(color: isSelected ? kBlueColor : kText1Color, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: isSelected ? kBlueColor : kBorderColor)),
                      showCheckmark: false,
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: kBlueColor.withOpacity(0.05), borderRadius: BorderRadius.circular(8), border: Border.all(color: kBlueColor.withOpacity(0.2))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('الكمية الافتراضية للطباعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: kBlueColor)),
                TextButton.icon(
                  onPressed: _toggleQtyMode,
                  icon: Icon(qtyMode ? Icons.looks_one : Icons.inventory, size: 16),
                  label: Text(qtyMode ? 'رصيد المخزن' : '1 ملصق', style: const TextStyle(fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(foregroundColor: kBlueColor, padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsList(List<Product> filteredProducts) {
    if (filteredProducts.isEmpty) {
      return Center(child: Text('لا توجد منتجات مطابقة', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: filteredProducts.length,
      itemBuilder: (context, i) {
        final p = filteredProducts[i];
        final qty = _getPrintQty(p);
        final isAuto = p.barcode != null && p.barcode!.startsWith('MEZ');
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kBorderColor)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: isAuto ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.qr_code_scanner, color: isAuto ? Colors.orange : Colors.green, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kText1Color), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text('${p.barcode ?? "لا يوجد"} | المخزون: ${p.quantity}', style: const TextStyle(fontSize: 11, color: kText2Color)),
                    ],
                  ),
                ),
                // 🔴 زرار الموبايل بياخد مساحة أقل عشان الـ Overflow
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent), onPressed: () => _updateQty(p.id, qty - 1), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32)),
                    SizedBox(width: 26, child: Text('$qty', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.green), onPressed: () => _updateQty(p.id, qty + 1), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════
  // لوحة الإعدادات (تستخدم في الديسكتوب والموبايل)
  // ══════════════════════════════════════════════════════════

  Widget _buildSettingsPanel(int totalLabelsToPrint, List<Product> filteredProducts, {required bool isDesktop}) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isDesktop) ...[
                    const Text('إعدادات الطباعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kText1Color)),
                    const SizedBox(height: 16),
                  ],

                  _buildSectionTitle('نوع الورق'),
                  _buildRadioTile(
                    title: 'بكرة كاشير حراري (80 مللي)', value: PaperSize.mm80, groupValue: selectedPaperSize,
                    onChanged: (v) => setState(() { selectedPaperSize = v; selectedLayout = LabelLayout.horizontalSingle; }),
                  ),
                  _buildRadioTile(
                    title: 'ورق لاصق (A4)', value: PaperSize.a4, groupValue: selectedPaperSize,
                    onChanged: (v) => setState(() { selectedPaperSize = v; selectedLayout = LabelLayout.horizontalSingle; printMode = BarcodePrintMode.continuous; }),
                  ),

                  const Divider(height: 24, color: kBorderColor),

                  if (selectedPaperSize == PaperSize.mm80) ...[
                    _buildSectionTitle('شكل التصميم'),
                    _buildRadioTile(title: 'ملصق أفقي كبير (1 في السطر)', value: LabelLayout.horizontalSingle, groupValue: selectedLayout, onChanged: (v) => setState(() => selectedLayout = v)),
                    _buildRadioTile(title: 'ملصقات رأسية صغيرة (3 في السطر)', value: LabelLayout.verticalTriple, groupValue: selectedLayout, onChanged: (v) => setState(() => selectedLayout = v)),
                    const Divider(height: 24, color: kBorderColor),

                    _buildSectionTitle('طريقة القص'),
                    _buildRadioTile(title: 'رول متصل (قص يدوي)', value: BarcodePrintMode.continuous, groupValue: printMode, onChanged: (v) => setState(() => printMode = v)),
                    _buildRadioTile(title: 'قص منفصل (بعد كل سطر)', value: BarcodePrintMode.separateCut, groupValue: printMode, onChanged: (v) => setState(() => printMode = v)),
                    const Divider(height: 24, color: kBorderColor),
                  ],

                  _buildSectionTitle('خيارات إضافية'),
                  CheckboxListTile(
                    title: const Text('طباعة السعر على الملصق', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    value: showPrice, activeColor: kBlueColor, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (val) => setState(() => showPrice = val ?? true),
                  ),
                ],
              ),
            ),
          ),
          
          if (isDesktop) _buildPrintButtonArea(totalLabelsToPrint, filteredProducts),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // أزرار الطباعة والـ Bottom Sheet للموبايل
  // ══════════════════════════════════════════════════════════

  void _showMobileSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            // لازم نربط الـ State بتاع الشيت بـ State الشاشة عشان تتحدث
            return Container(
              height: MediaQuery.of(context).size.height * 0.6,
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                  const SizedBox(height: 12),
                  const Text('إعدادات الطباعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Divider(),
                  Expanded(
                    child: _buildSettingsPanel(0, [], isDesktop: false),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: kBlueColor, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('تم', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) => setState((){})); // عشان نحدث الشاشة الرئيسية لما نقفل الشيت
  }

  Widget _buildMobileBottomBar(int totalLabelsToPrint, List<Product> filteredProducts) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200)), boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, -4))]),
      child: _buildPrintButtonArea(totalLabelsToPrint, filteredProducts),
    );
  }

  Widget _buildPrintButtonArea(int totalLabelsToPrint, List<Product> filteredProducts) {
    final settingsProv = context.read<SettingsProvider>();
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('إجمالي الملصقات:', style: TextStyle(fontSize: 12, color: kText2Color, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: kBlueColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('$totalLabelsToPrint', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kBlueColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (totalLabelsToPrint == 0 || isPrinting) ? null : () async {
                setState(() => isPrinting = true);
                final itemsToPrint = <Map<String, dynamic>>[];
                for (final p in filteredProducts) {
                  final q = _getPrintQty(p);
                  if (q > 0 && p.barcode != null && p.barcode!.isNotEmpty) {
                    itemsToPrint.add({ 'name': p.name, 'price': p.salePrice, 'barcode': p.barcode!, 'quantity': q });
                  }
                }
                if (itemsToPrint.isNotEmpty) {
                  try {
                    await ReceiptPrinterService.printBarcodeLabels(
                      printerName: settingsProv.printerName, storeName: settingsProv.companyName,
                      itemsToPrint: itemsToPrint, separateCut: printMode == BarcodePrintMode.separateCut,
                      showPrice: showPrice, paperSize: selectedPaperSize == PaperSize.a4 ? 'a4' : '80mm',
                      layout: selectedLayout == LabelLayout.verticalTriple ? 'triple' : 'single',
                    );
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال أمر الطباعة بنجاح'), backgroundColor: Colors.green));
                  } catch (e) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
                  }
                }
                if (mounted) setState(() => isPrinting = false);
              },
              icon: isPrinting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.print),
              label: Text(isPrinting ? 'جاري الطباعة...' : 'طباعة الآن'),
              style: ElevatedButton.styleFrom(backgroundColor: kBlueColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
        ],
      ),
    );
  }

  // دوال مساعدة لرسم خيارات اللوحة الجانبية
  Widget _buildSectionTitle(String title) {
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: kBlueColor, fontSize: 13)));
  }

  Widget _buildRadioTile<T>({required String title, required T value, required T groupValue, required ValueChanged<T> onChanged}) {
    return RadioListTile<T>(
      contentPadding: EdgeInsets.zero, dense: true, visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
      title: Text(title, style: const TextStyle(fontSize: 13, color: kText1Color, fontWeight: FontWeight.w500)),
      value: value, groupValue: groupValue, activeColor: kBlueColor,
      onChanged: (v) { if (v != null) onChanged(v); },
    );
  }
}