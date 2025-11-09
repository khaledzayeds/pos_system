import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/products_provider.dart';
import '../../models/product.dart';

class InventoryReportScreen extends StatefulWidget {
  const InventoryReportScreen({Key? key}) : super(key: key);

  @override
  State<InventoryReportScreen> createState() => _InventoryReportScreenState();
}

class _InventoryReportScreenState extends State<InventoryReportScreen> {
  String _selectedFilter = 'الكل';
  String? _selectedCategory;
  String _searchQuery = '';
  String _sortBy = 'الاسم';

  final List<String> _filters = ['الكل', 'متوفر', 'ناقص', 'نفذ'];
  final List<String> _sortOptions = ['الاسم', 'الكمية', 'القيمة'];

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    
    // الحصول على الأقسام الفريدة
    final categories = productsProvider.products
        .map((p) => p.category ?? 'غير مصنف')
        .toSet()
        .toList()..sort();

    // فلترة المنتجات
    var filteredProducts = productsProvider.products.where((product) {
      // فلترة حسب البحث
      if (_searchQuery.isNotEmpty) {
        if (!product.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
          return false;
        }
      }

      // فلترة حسب القسم
      if (_selectedCategory != null) {
        if ((product.category ?? 'غير مصنف') != _selectedCategory) {
          return false;
        }
      }

      // فلترة حسب الحالة
      switch (_selectedFilter) {
        case 'متوفر':
          return product.quantity > product.minStock;
        case 'ناقص':
          return product.quantity > 0 && product.quantity <= product.minStock;
        case 'نفذ':
          return product.quantity == 0;
        default:
          return true;
      }
    }).toList();

    // الترتيب
    switch (_sortBy) {
      case 'الاسم':
        filteredProducts.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'الكمية':
        filteredProducts.sort((a, b) => b.quantity.compareTo(a.quantity));
        break;
      case 'القيمة':
        filteredProducts.sort((a, b) => 
          (b.quantity * b.salePrice).compareTo(a.quantity * a.salePrice));
        break;
    }

    // حسابات إحصائية
    final totalProducts = filteredProducts.length;
    final totalQuantity = filteredProducts.fold<int>(0, (sum, p) => sum + p.quantity);
    final totalValue = filteredProducts.fold<double>(0, (sum, p) => sum + (p.quantity * p.salePrice));
    final totalCost = filteredProducts.fold<double>(0, (sum, p) => sum + (p.quantity * p.purchasePrice));
    final outOfStock = filteredProducts.where((p) => p.quantity == 0).length;
    final lowStock = filteredProducts.where((p) => p.isLowStock && p.quantity > 0).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير جرد المخزون'),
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
                // شريط البحث
                TextField(
                  decoration: InputDecoration(
                    hintText: 'ابحث عن منتج...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'الحالة',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          labelStyle: TextStyle(color: Colors.brown[700]),
                        ),
                        initialValue: _selectedFilter,
                        items: _filters.map((filter) {
                          return DropdownMenuItem(value: filter, child: Text(filter));
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedFilter = val!),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        decoration: InputDecoration(
                          labelText: 'القسم',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          labelStyle: TextStyle(color: Colors.brown[700]),
                        ),
                        initialValue: _selectedCategory,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('الكل')),
                          ...categories.map((cat) {
                            return DropdownMenuItem(value: cat, child: Text(cat));
                          }),
                        ],
                        onChanged: (val) => setState(() => _selectedCategory = val),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'ترتيب',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.white,
                          labelStyle: TextStyle(color: Colors.brown[700]),
                        ),
                        initialValue: _sortBy,
                        items: _sortOptions.map((sort) {
                          return DropdownMenuItem(value: sort, child: Text(sort));
                        }).toList(),
                        onChanged: (val) => setState(() => _sortBy = val!),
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
                      child: _buildStatCard(
                        'عدد المنتجات',
                        '$totalProducts',
                        Colors.purple,
                        Icons.inventory_2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'إجمالي الكميات',
                        '$totalQuantity',
                        Colors.blue,
                        Icons.format_list_numbered,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'قيمة المخزون',
                        '${totalValue.toStringAsFixed(2)} ج',
                        Colors.green,
                        Icons.attach_money,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'تكلفة المخزون',
                        '${totalCost.toStringAsFixed(2)} ج',
                        Colors.teal,
                        Icons.shopping_basket,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'منتجات نفذت',
                        '$outOfStock',
                        Colors.red,
                        Icons.error,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        'منتجات ناقصة',
                        '$lowStock',
                        Colors.orange,
                        Icons.warning,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // قائمة المنتجات
          Expanded(
            child: filteredProducts.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد منتجات',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (ctx, i) {
                      final product = filteredProducts[i];
                      final productValue = product.quantity * product.salePrice;
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: product.quantity == 0
                                ? Colors.red
                                : product.isLowStock
                                    ? Colors.orange
                                    : Colors.green,
                            child: Text(
                              product.name[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(
                            product.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'القسم: ${product.category ?? 'غير مصنف'}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${product.quantity}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: product.quantity == 0
                                      ? Colors.red
                                      : product.isLowStock
                                          ? Colors.orange
                                          : Colors.green,
                                ),
                              ),
                              Text(
                                product.stockStatus,
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _buildDetailRow('الباركود', product.barcode ?? '-'),
                                  const Divider(),
                                  _buildDetailRow('الكمية المتاحة', '${product.quantity}'),
                                  const Divider(),
                                  _buildDetailRow('الحد الأدنى', '${product.minStock}'),
                                  const Divider(),
                                  _buildDetailRow('سعر الشراء', '${product.purchasePrice.toStringAsFixed(2)} ج'),
                                  const Divider(),
                                  _buildDetailRow('سعر البيع', '${product.salePrice.toStringAsFixed(2)} ج'),
                                  const Divider(),
                                  _buildDetailRow('قيمة المخزون', '${productValue.toStringAsFixed(2)} ج', isBold: true),
                                ],
                              ),
                            ),
                          ],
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'عدد المنتجات: $totalProducts',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'إجمالي الكميات: $totalQuantity',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'قيمة المخزون',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    Text(
                      '${totalValue.toStringAsFixed(2)} ج',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.brown[700],
                      ),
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

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
