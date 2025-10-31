import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/products_provider.dart';
import '../models/product.dart';
import 'add_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({Key? key}) : super(key: key);

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  final List<String> tabs = ['الكل', 'متوفر', 'ناقص', 'نفذ'];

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
            tabs: tabs.map((e) => Tab(text: e)).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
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
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddProductScreen()),
                );
              },
              icon: Icon(Icons.add, color: Colors.purple[700]),
              label: Text(
                'إضافة منتج جديد',
                style: TextStyle(
                  color: Colors.purple[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 16
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.purple[700]!),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildProductsList('الكل'),
              _buildProductsList('متوفر'),
              _buildProductsList('ناقص'),
              _buildProductsList('نفذ'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductsList(String status) {
    final provider = context.watch<ProductsProvider>();
    
    var filteredProducts = provider.products.where((product) {
      // فلترة حسب البحث
      if (_searchQuery.isNotEmpty) {
        if (!product.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
            !(product.barcode?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)) {
          return false;
        }
      }

      // فلترة حسب الحالة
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
      return const Center(
        child: Text('لا توجد منتجات', style: TextStyle(fontSize: 18, color: Colors.grey)),
      );
    }

    return ListView.builder(
      itemCount: filteredProducts.length,
      itemBuilder: (context, i) {
        final product = filteredProducts[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
              'القسم: ${product.category ?? "غير محدد"} | الباركود: ${product.barcode ?? "لا يوجد"}',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${product.quantity}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: product.quantity == 0
                        ? Colors.red
                        : product.isLowStock
                            ? Colors.orange
                            : Colors.green,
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
                    if (product.notes != null) ...[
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
                              MaterialPageRoute(
                                builder: (_) => AddProductScreen(product: product),
                              ),
                            );
                          },
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('تعديل'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.blue[700],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => _confirmDelete(product),
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('حذف'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red[600],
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
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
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
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف المنتج "${product.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = context.read<ProductsProvider>();
              final success = await provider.deleteProduct(product.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? 'تم الحذف بنجاح' : 'فشل الحذف'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('نعم', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
