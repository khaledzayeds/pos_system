import 'package:flutter/material.dart';
import 'add_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({Key? key}) : super(key: key);

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // بيانات المنتجات الوهمية
  List<Map<String, String>> dummyProducts = [
    {
      'name': 'منتج 1',
      'category': 'أغذية',
      'price': '50',
      'cost': '35',
      'barcode': '12345678',
      'qty': '100',
    },
    {
      'name': 'منتج 2',
      'category': 'أدوات منزلية',
      'price': '120.5',
      'cost': '95.1',
      'barcode': '87654321',
      'qty': '20',
    },
    // أضف منتجات زيادة حسب الحاجة
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _comingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('قيد التطوير - Coming Soon')),
    );
  }

  void _goToAddProduct() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AddProductScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab Bar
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
    return Column(
      children: [
        Padding(
  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
  child: SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _goToAddProduct,
      icon: Icon(Icons.add_box, color: Colors.green[700]),
      label: Text(
        'إضافة منتج جديد',
        style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        side: BorderSide(color: Colors.green[700]!),
        backgroundColor: Colors.white,
      ),
    ),
  ),
),

        Expanded(
          child: dummyProducts.isEmpty
              ? const Center(
                  child: Text(
                    "لا يوجد منتجات بعد.\nاضغط إضافة منتج لبدء الإضافة.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: dummyProducts.length,
               itemBuilder: (context, i) {
  final prod = dummyProducts[i];
  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: ListTile(
      leading: CircleAvatar(child: Text(prod['name']![0])),
      title: Text(prod['name'] ?? ''),
      subtitle: Text('القسم: ${prod['category'] ?? ''}\nباركود: ${prod['barcode'] ?? ''}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text("سعر البيع: ${prod['price']}"),
          Text("الكمية: ${prod['qty']}"),
        ],
      ),
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('خيارات المنتج'),
            content: Text('اختر إجراء للمنتج: ${prod['name']}'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('قيد التطوير: تعديل المنتج!')),
                  );
                  // هنا سيتم إضافة الربط بصفحة التعديل لاحقًا
                },
                child: const Text('تعديل', style: TextStyle(color: Colors.blue)),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('قيد التطوير: حذف المنتج!')),
                  );
                  // هنا يتم ربط الحذف لاحقًا
                },
                child: const Text('حذف', style: TextStyle(color: Colors.red)),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                },
                child: const Text('إلغاء'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

        ),
        ),
      ],);
  }

  Widget _buildCategoriesTab() {
    // Placeholder للأقسام
    return const Center(
      child: Text('تبويب الأقسام - لاحقًا', style: TextStyle(fontSize: 18)),
    );
  }

  Widget _buildMoreTab() {
    // استيراد/تصدير Excel & Barcode في تبويب المزيد
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.file_upload, color: Colors.green[700]),
              title: const Text('استيراد منتجات من Excel'),
              onTap: _comingSoon,
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.file_download, color: Colors.green[700]),
              title: const Text('تصدير المنتجات إلى Excel'),
              onTap: _comingSoon,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.qr_code, color: Colors.orange),
              title: const Text('إنشاء باركود لمنتج'),
              onTap: _comingSoon,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.print, color: Colors.orange),
              title: const Text('طباعة باركود المنتجات'),
              onTap: _comingSoon,
            ),
          ),
        ],
      ),
    );
  }
}
