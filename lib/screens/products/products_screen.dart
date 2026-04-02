import 'dart:async'; // 🔴 ضفنا المكتبة دي عشان الـ Debounce
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/products_provider.dart';
import '../../models/product.dart';
import '../barcode_print_screen.dart' as barcode_screen;
import 'ExcelImportExportScreen';
import 'add_product_screen.dart';
import 'bulk_add_products_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _searchQuery = '';
  String _selectedStatusFilter = 'الكل'; 
  String _selectedCategoryFilter = 'الكل'; 
  
  final List<String> _statusFilters = ['الكل', 'متوفر', 'ناقص', 'نفذ'];

  List<String> _cachedCategories = ['الكل'];
  int _lastProductCount = -1;
  
  // 🔴 مؤقت البحث (Debounce) عشان نمنع التهنيج مع كل حرف بيتكتب
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel(); // لازم نقفله لما الشاشة تقفل
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    
    final provider = context.watch<ProductsProvider>();
    final allProducts = provider.products; 

    // تحديث الأقسام بذكاء
    if (allProducts.length != _lastProductCount) {
      final Set<String> categoriesSet = {'الكل'};
      for (var p in allProducts) {
        if (p.category != null && p.category!.trim().isNotEmpty) {
          categoriesSet.add(p.category!.trim());
        }
      }
      _cachedCategories = categoriesSet.toList()..sort();
      _lastProductCount = allProducts.length;
      
      // حماية: لو القسم المتحدد اتمسح، نرجعه لـ "الكل"
      if (!_cachedCategories.contains(_selectedCategoryFilter)) {
        _selectedCategoryFilter = 'الكل';
      }
    }

    // الفلترة
    final filteredProducts = allProducts.where((product) {
      if (_searchQuery.isNotEmpty) {
        if (!product.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
            !(product.barcode?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)) {
          return false;
        }
      }
      if (_selectedCategoryFilter != 'الكل') {
        final prodCat = product.category?.trim() ?? '';
        if (prodCat != _selectedCategoryFilter) return false;
      }
      switch (_selectedStatusFilter) {
        case 'متوفر': return product.quantity > product.minStock;
        case 'ناقص': return product.quantity > 0 && product.quantity <= product.minStock;
        case 'نفذ': return product.quantity == 0;
        default: return true;
      }
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      body: Column(
        children: [
          // ── الهيدر ──
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الصف الأول: الأزرار والبحث
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AddProductScreen()),
                      ),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('إضافة منتج', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8C9DA8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'ابحث عن منتج أو باركود...',
                          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF8C9DA8)),
                          filled: true,
                          fillColor: const Color(0xFFF8FBFD),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF8C9DA8))),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        // 🔴 السحر هنا: هنستنى 300 ملي ثانية قبل ما نبحث عشان نمنع التهنيج
                        onChanged: (value) {
                          if (_debounce?.isActive ?? false) _debounce!.cancel();
                          _debounce = Timer(const Duration(milliseconds: 300), () {
                            setState(() => _searchQuery = value);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    if (isDesktop) ...[
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const barcode_screen.BarcodePrintScreen())),
                        icon: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF546874)),
                        label: const Text('طباعة الباركود'),
                        style: _actionButtonStyle(),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BulkAddProductsScreen())),
                        icon: const Icon(Icons.playlist_add),
                        label: const Text('إضافة متعددة'),
                        style: _actionButtonStyle(),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExcelImportExportScreen())),
                        icon: const Icon(Icons.file_download_outlined),
                        label: const Text('إكسيل'),
                        style: _actionButtonStyle(),
                      ),
                    ],
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // 🔴 الصف الثاني: فلاتر الحالة (دي خفيفة عشان هما 4 بس)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Icon(Icons.filter_alt_outlined, size: 18, color: Color(0xFF7A9BAA)),
                      const SizedBox(width: 8),
                      const Text('الحالة:', style: TextStyle(color: Color(0xFF546874), fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 8),
                      ..._statusFilters.map((filter) {
                        final isSelected = _selectedStatusFilter == filter;
                        Color chipColor = const Color(0xFF8C9DA8);
                        if (filter == 'متوفر') chipColor = Colors.green.shade600;
                        if (filter == 'ناقص') chipColor = Colors.orange.shade600;
                        if (filter == 'نفذ') chipColor = Colors.red.shade500;
                        if (filter == 'الكل') chipColor = const Color(0xFF546874);

                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(filter, style: const TextStyle(fontSize: 12)),
                            labelStyle: TextStyle(color: isSelected ? Colors.white : chipColor, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                            selected: isSelected,
                            onSelected: (selected) { if (selected) setState(() => _selectedStatusFilter = filter); },
                            selectedColor: chipColor,
                            backgroundColor: isSelected ? chipColor : chipColor.withOpacity(0.1),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.transparent : chipColor.withOpacity(0.3))),
                            showCheckmark: false,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 🔴 الصف الثالث: فلتر الأقسام (Dropdown ذكي جداً وخفيف) وزراير الموبايل
                Row(
                  children: [
                    const Icon(Icons.category_outlined, size: 18, color: Color(0xFF7A9BAA)),
                    const SizedBox(width: 8),
                    const Text('القسم:', style: TextStyle(color: Color(0xFF546874), fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FBFD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDCE6EC)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _selectedCategoryFilter,
                            icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF7A9BAA)),
                            items: _cachedCategories.map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value, style: const TextStyle(fontSize: 13, color: Color(0xFF546874))),
                              );
                            }).toList(),
                            onChanged: (newValue) {
                              if (newValue != null) {
                                setState(() => _selectedCategoryFilter = newValue);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    
                    // أزرار الموبايل جنب الأقسام عشان نوفر مساحة
                    if (!isDesktop) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'طباعة الباركود',
                        icon: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF8C9DA8)),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const barcode_screen.BarcodePrintScreen())),
                      ),
                      IconButton(
                        tooltip: 'إضافة متعددة',
                        icon: const Icon(Icons.playlist_add, color: Color(0xFF8C9DA8)),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BulkAddProductsScreen())),
                      ),
                      IconButton(
                        tooltip: 'إكسيل',
                        icon: const Icon(Icons.file_download_outlined, color: Color(0xFF8C9DA8)),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExcelImportExportScreen())),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          
          // ── المحتوى ──
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildContent(isDesktop, filteredProducts), 
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _actionButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF546874),
      side: const BorderSide(color: Color(0xFFDCE6EC)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildContent(bool isDesktop, List<Product> filteredProducts) {
    if (filteredProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 80, color: Colors.blueGrey.shade200),
            const SizedBox(height: 16),
            Text('لا توجد منتجات', style: TextStyle(fontSize: 18, color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold)),
            if (_searchQuery.isNotEmpty || _selectedCategoryFilter != 'الكل' || _selectedStatusFilter != 'الكل') ...[
              const SizedBox(height: 8),
              Text('قم بتغيير الفلاتر أو جرب البحث بكلمة أخرى', style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade300)),
            ],
          ],
        ),
      );
    }

    if (isDesktop) {
      return _buildDesktopTable(filteredProducts);
    } else {
      return _buildMobileList(filteredProducts);
    }
  }

  Widget _buildDesktopTable(List<Product> products) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFDCE6EC))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(const Color(0xFFEFF5F8)),
              dataRowMinHeight: 56, dataRowMaxHeight: 56, horizontalMargin: 24, columnSpacing: 32, dividerThickness: 0.5,
              columns: const [
                DataColumn(label: Text('المنتج', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('الباركود', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('القسم', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('سعر الشراء', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('سعر البيع', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
                DataColumn(label: Text('إجراءات', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874)))),
              ],
              rows: products.map((product) {
                Color stockColor = Colors.green;
                IconData stockIcon = Icons.check_circle_outline;
                if (product.quantity == 0) { stockColor = Colors.red; stockIcon = Icons.cancel_outlined; } 
                else if (product.isLowStock) { stockColor = Colors.orange; stockIcon = Icons.warning_amber_rounded; }

                return DataRow(
                  cells: [
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 36, height: 36, decoration: BoxDecoration(color: stockColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.inventory_2_outlined, color: stockColor, size: 18)), const SizedBox(width: 12), Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600))])),
                    DataCell(Text(product.barcode ?? '-', style: const TextStyle(color: Colors.black54))),
                    DataCell(Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF3F8FB), borderRadius: BorderRadius.circular(6)), child: Text(product.category ?? 'عام', style: const TextStyle(fontSize: 12, color: Color(0xFF546874))))),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [Icon(stockIcon, size: 16, color: stockColor), const SizedBox(width: 6), Text('${product.quantity}', style: TextStyle(fontWeight: FontWeight.bold, color: stockColor, fontSize: 15))])),
                    DataCell(Text(product.purchasePrice.toStringAsFixed(2))),
                    DataCell(Text(product.salePrice.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [IconButton(tooltip: 'تعديل', icon: const Icon(Icons.edit_outlined, color: Color(0xFF7A9BAA), size: 20), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(product: product)))), IconButton(tooltip: 'حذف', icon: Icon(Icons.delete_outline, color: Colors.red.shade300, size: 20), onPressed: () => _confirmDelete(product))])),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(List<Product> products) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, i) {
        final product = products[i];
        Color stockColor = Colors.green;
        if (product.quantity == 0) stockColor = Colors.red;
        else if (product.isLowStock) stockColor = Colors.orange;

        return Card(
          margin: const EdgeInsets.only(bottom: 12), elevation: 0, color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFDCE6EC))),
          child: ExpansionTile(
            shape: const Border(), collapsedShape: const Border(), tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(width: 48, height: 48, decoration: BoxDecoration(color: stockColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Center(child: Text('${product.quantity}', style: TextStyle(color: stockColor, fontWeight: FontWeight.bold, fontSize: 16)))),
            title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(product.barcode ?? "لا يوجد باركود", style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade400))),
            children: [
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF8FBFD), borderRadius:  BorderRadius.circular(16), border: Border(top: BorderSide(color: Colors.grey.shade100))),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildMobileDetailRow('سعر الشراء', '${product.purchasePrice} ج', Icons.shopping_cart_outlined), const Divider(height: 16, color: Color(0xFFDCE6EC)),
                    _buildMobileDetailRow('سعر البيع', '${product.salePrice} ج', Icons.sell_outlined, isBold: true), const Divider(height: 16, color: Color(0xFFDCE6EC)),
                    _buildMobileDetailRow('سعر الجملة', '${product.wholesalePrice} ج', Icons.local_offer_outlined), const Divider(height: 16, color: Color(0xFFDCE6EC)),
                    _buildMobileDetailRow('القسم', product.category ?? 'عام', Icons.category_outlined),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: OutlinedButton.icon(onPressed: () => _confirmDelete(product), icon: const Icon(Icons.delete_outline, size: 18), label: const Text('حذف'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade400, side: BorderSide(color: Colors.red.shade200), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
                        const SizedBox(width: 12),
                        Expanded(child: ElevatedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(product: product))), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('تعديل'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileDetailRow(String label, String value, IconData icon, {bool isBold = false}) {
    return Row(children: [Icon(icon, size: 16, color: const Color(0xFF7A9BAA)), const SizedBox(width: 8), Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF546874))), const Spacer(), Text(value, style: TextStyle(fontSize: 14, fontWeight: isBold ? FontWeight.bold : FontWeight.w600, color: isBold ? const Color(0xFF2C3E50) : const Color(0xFF546874)))]);
  }

  void _confirmDelete(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)), child: Icon(Icons.delete_outline, color: Colors.red.shade400)), const SizedBox(width: 12), const Text('حذف المنتج', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
        content: Text('هل أنت متأكد من حذف المنتج "${product.name}" بشكل نهائي؟', style: const TextStyle(fontSize: 15)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<ProductsProvider>();
              final success = await provider.deleteProduct(product.id);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? 'تم الحذف بنجاح' : 'فشل الحذف'), backgroundColor: success ? Colors.green : Colors.red, behavior: SnackBarBehavior.floating));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, foregroundColor: Colors.white, elevation: 0),
            child: const Text('تأكيد الحذف'),
          ),
        ],
      ),
    );
  }
}