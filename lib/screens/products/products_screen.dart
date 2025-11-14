import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/products_provider.dart';
import '../../models/product.dart';
import 'ExcelImportExportScreen';
import 'add_product_screen.dart';
import 'bulk_add_products_screen.dart';


class ProductsScreen extends StatefulWidget {
  const ProductsScreen({Key? key}) : super(key: key);

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final List<String> tabs = ['الكل', 'متوفر', 'ناقص', 'نفذ', 'Excel']; // ✅ تبويب جديد

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.purple[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.purple[700],
            isScrollable: true, // ✅ عشان يظهر تبويب Excel
            tabs: tabs.map((e) => Tab(text: e)).toList(),
          ),
        ),
        
        // ✅ إخفاء البحث والأزرار في تبويب Excel
        if (_tabController.index != 4) ...[
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ابحث عن منتج...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AddProductScreen()),
                      );
                    },
                    icon: Icon(Icons.add, color: Colors.purple[700]),
                    label: Text('إضافة منتج', style: TextStyle(color: Colors.purple[700], fontWeight: FontWeight.bold, fontSize: 15)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.purple[700]!),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BulkAddProductsScreen()),
                      );
                    },
                    icon: const Icon(Icons.playlist_add, color: Colors.white),
                    label: const Text('إضافة متعددة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[700],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildProductsList('الكل'),
              _buildProductsList('متوفر'),
              _buildProductsList('ناقص'),
              _buildProductsList('نفذ'),
             const ExcelImportExportScreen() // ✅ شاشة استيراد وتصدير Excel
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductsList(String status) {
    final provider = context.watch<ProductsProvider>();
    
    var filteredProducts = provider.products.where((product) {
      if (_searchQuery.isNotEmpty) {
        if (!product.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
            !(product.barcode?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)) {
          return false;
        }
      }

      switch (status) {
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

    if (filteredProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text('لا توجد منتجات', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
            if (_searchQuery.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('جرب البحث بكلمة أخرى', style: TextStyle(fontSize: 14, color: Colors.grey[500])),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: filteredProducts.length,
      itemBuilder: (context, i) {
        final product = filteredProducts[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ExpansionTile(
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: product.quantity == 0 ? Colors.red : product.isLowStock ? Colors.orange : Colors.green,
              child: Text(
                product.name[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'القسم: ${product.category ?? "غير محدد"} | الباركود: ${product.barcode ?? "لا يوجد"}',
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${product.quantity}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: product.quantity == 0 ? Colors.red : product.isLowStock ? Colors.orange : Colors.green,
                  ),
                ),
                Text(product.stockStatus, style: const TextStyle(fontSize: 11)),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailRow('الكمية المتاحة', '${product.quantity}'),
                    const Divider(),
                    _buildDetailRow('الحد الأدنى', '${product.minStock}'),
                    const Divider(),
                    _buildDetailRow('سعر الشراء', '${product.purchasePrice.toStringAsFixed(2)} ج'),
                    const Divider(),
                    _buildDetailRow('سعر البيع', '${product.salePrice.toStringAsFixed(2)} ج'),
                    const Divider(),
                    _buildDetailRow('سعر الجملة', '${product.wholesalePrice.toStringAsFixed(2)} ج'),
                    const Divider(),
                    _buildDetailRow('الوحدة', product.unit ?? 'غير محدد'),
                    if (product.notes != null && product.notes!.isNotEmpty) ...[
                      const Divider(),
                      _buildDetailRow('ملاحظات', product.notes!),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AddProductScreen(product: product)),
                            );
                          },
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('تعديل'),
                          style: TextButton.styleFrom(foregroundColor: Colors.blue[700]),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => _confirmDelete(product),
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('حذف'),
                          style: TextButton.styleFrom(foregroundColor: Colors.red[600]),
                        ),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[700], fontWeight: FontWeight.w500)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red[700], size: 28),
            const SizedBox(width: 12),
            const Text('تأكيد الحذف'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('هل أنت متأكد من حذف هذا المنتج؟'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (product.barcode != null) ...[
                    const SizedBox(height: 4),
                    Text('الباركود: ${product.barcode}', style: TextStyle(color: Colors.grey[700])),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('⚠️ لا يمكن التراجع عن هذا الإجراء', style: TextStyle(color: Colors.red[700], fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<ProductsProvider>();
              final success = await provider.deleteProduct(product.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(success ? Icons.check_circle : Icons.error, color: Colors.white),
                        const SizedBox(width: 12),
                        Text(success ? 'تم الحذف بنجاح' : 'فشل الحذف'),
                      ],
                    ),
                    backgroundColor: success ? Colors.green : Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }
}
