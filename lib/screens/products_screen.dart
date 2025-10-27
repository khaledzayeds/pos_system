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
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _goToAddProduct() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddProductScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.green[700],
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green[700],
            tabs: const [
              Tab(text: 'المنتجات'),
              Tab(text: 'الأقسام'),
              Tab(text: 'المزيد'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildProductsTab(),
              _buildCategoriesTab(),
              _buildMoreTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductsTab() {
    // نقل Consumer هنا بس مش في كل setState
    return Consumer<ProductsProvider>(
      builder: (context, provider, child) {
        // استخراج الأقسام مرة واحدة
        final categories = provider.products
            .map((p) => p.category ?? 'غير محدد')
            .toSet()
            .toList();

        // فلترة المنتجات
        final displayProducts = _selectedCategory == null
            ? provider.products
            : provider.products
                .where((p) => (p.category ?? 'غير محدد') == _selectedCategory)
                .toList();

        return Column(
          children: [
            // زر إضافة منتج
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _goToAddProduct,
                  icon: Icon(Icons.add_box, color: Colors.green[700]),
                  label: Text(
                    'إضافة منتج جديد',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.green[700]!),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),

            // شريط البحث
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'بحث بالاسم أو الباركود...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            provider.clearSearch();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  isDense: true,
                ),
                onChanged: (value) {
                  provider.searchProducts(value);
                },
              ),
            ),

            const SizedBox(height: 8),

            // شريط الأقسام
            if (categories.isNotEmpty)
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: const Text('الكل'),
                        selected: _selectedCategory == null,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = null;
                          });
                        },
                        selectedColor: Colors.green[700],
                        labelStyle: TextStyle(
                          color: _selectedCategory == null
                              ? Colors.white
                              : Colors.grey[800],
                        ),
                      ),
                    ),
                    ...categories.map((category) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FilterChip(
                          label: Text(category),
                          selected: _selectedCategory == category,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = selected ? category : null;
                            });
                          },
                          selectedColor: Colors.green[700],
                          labelStyle: TextStyle(
                            color: _selectedCategory == category
                                ? Colors.white
                                : Colors.grey[800],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

            const SizedBox(height: 12),

            // القائمة
            Expanded(
              child: displayProducts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          const Text(
                            'لا توجد منتجات',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: displayProducts.length,
                      itemBuilder: (context, i) {
                        final prod = displayProducts[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  prod.quantity <= (prod.minQuantity ?? 0)
                                      ? Colors.orange
                                      : Colors.green[700],
                              child: Text(
                                prod.name[0].toUpperCase(),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(prod.name),
                            subtitle: Text(
                              'القسم: ${prod.category ?? 'غير محدد'}\n'
                              'الكمية: ${prod.quantity} | السعر: ${prod.salePrice} ج',
                            ),
                            trailing: Text(
                              prod.stockStatus,
                              style: TextStyle(
                                color: prod.quantity == 0
                                    ? Colors.red
                                    : prod.isLowStock
                                        ? Colors.orange
                                        : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () => _showProductOptions(context, prod),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoriesTab() {
    return Consumer<ProductsProvider>(
      builder: (context, provider, child) {
        final Map<String, Map<String, dynamic>> categoriesStats = {};

        for (var product in provider.products) {
          final category = product.category ?? 'غير محدد';
          if (!categoriesStats.containsKey(category)) {
            categoriesStats[category] = {'count': 0, 'totalValue': 0.0};
          }
          categoriesStats[category]!['count']++;
          categoriesStats[category]!['totalValue'] +=
              product.salePrice * product.quantity;
        }

        if (categoriesStats.isEmpty) {
          return const Center(
            child: Text('لا توجد أقسام بعد',
                style: TextStyle(fontSize: 18, color: Colors.grey)),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: categoriesStats.length,
          itemBuilder: (context, index) {
            final category = categoriesStats.keys.elementAt(index);
            final stats = categoriesStats[category]!;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green[700],
                  child: const Icon(Icons.category, color: Colors.white),
                ),
                title: Text(category,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'عدد المنتجات: ${stats['count']}\n'
                  'القيمة: ${stats['totalValue'].toStringAsFixed(2)} ج',
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  setState(() {
                    _selectedCategory = category;
                    _tabController.animateTo(0);
                  });
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showProductOptions(BuildContext context, Product product) {
    final provider = context.read<ProductsProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خيارات المنتج'),
        content: Text('${product.name}'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddProductScreen(product: product),
                ),
              );
            },
            child: const Text('تعديل'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await provider.deleteProduct(product.id);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم الحذف بنجاح')),
                );
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreTab() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.file_upload, color: Colors.green[700]),
              title: const Text('استيراد منتجات من Excel'),
              onTap: () {},
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.file_download, color: Colors.green[700]),
              title: const Text('تصدير المنتجات إلى Excel'),
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }
}
