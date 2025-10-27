import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/products_provider.dart';
import '../models/product.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product; // للتعديل
  
  const AddProductScreen({Key? key, this.product}) : super(key: key);

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _buyingController = TextEditingController();
  final _sellingController = TextEditingController();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _qtyController = TextEditingController();
  final _minQtyController = TextEditingController();
  final _wholesaleController = TextEditingController();
  final _notesController = TextEditingController();
  
  double? profitPercent = 0;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _buyingController.addListener(_calculateProfit);
    _sellingController.addListener(_calculateProfit);
    
    // لو في منتج للتعديل
    if (widget.product != null) {
      _isEditing = true;
      _nameController.text = widget.product!.name;
      _categoryController.text = widget.product!.category ?? '';
      _barcodeController.text = widget.product!.barcode ?? '';
      _buyingController.text = widget.product!.purchasePrice.toString();
      _sellingController.text = widget.product!.salePrice.toString();
      _wholesaleController.text = widget.product!.wholesalePrice?.toString() ?? '';
      _qtyController.text = widget.product!.quantity.toString();
      _minQtyController.text = widget.product!.minQuantity?.toString() ?? '';
      _notesController.text = widget.product!.notes ?? '';
    }
  }

  void _calculateProfit() {
    double buy = double.tryParse(_buyingController.text) ?? 0;
    double sell = double.tryParse(_sellingController.text) ?? 0;
    setState(() {
      profitPercent = (sell > 0 && buy > 0) ? ((sell - buy) / buy * 100) : 0;
    });
  }

  @override
  void dispose() {
    _buyingController.dispose();
    _sellingController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _barcodeController.dispose();
    _qtyController.dispose();
    _minQtyController.dispose();
    _wholesaleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<ProductsProvider>();
    
    final product = Product(
      id: _isEditing ? widget.product!.id : provider.generateId(),
      name: _nameController.text,
      category: _categoryController.text.isEmpty ? null : _categoryController.text,
      barcode: _barcodeController.text.isEmpty ? null : _barcodeController.text,
      purchasePrice: double.parse(_buyingController.text),
      salePrice: double.parse(_sellingController.text),
      wholesalePrice: _wholesaleController.text.isEmpty ? null : double.parse(_wholesaleController.text),
      quantity: int.parse(_qtyController.text),
      minQuantity: _minQtyController.text.isEmpty ? null : int.parse(_minQtyController.text),
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    bool success;
    if (_isEditing) {
      success = await provider.updateProduct(product);
    } else {
      success = await provider.addProduct(product);
    }

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEditing ? 'تم التعديل بنجاح' : 'تم إضافة المنتج بنجاح')),
      );
      Navigator.pop(context);
    }
  }

  Widget formField({
    required String label,
    required Widget child,
    bool requiredField = false
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[800])),
              if (requiredField) const Text(' *', style: TextStyle(color: Colors.red)),
            ],
          ),
          const SizedBox(height: 3),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل منتج' : 'إضافة منتج جديد'),
        backgroundColor: Colors.green[700],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                formField(
                  label: 'اسم المنتج',
                  requiredField: true,
                  child: TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                    validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                  ),
                ),
                formField(
                  label: 'القسم',
                  child: TextFormField(
                    controller: _categoryController,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: formField(
                        label: 'سعر الشراء',
                        requiredField: true,
                        child: TextFormField(
                          controller: _buyingController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                          validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: formField(
                        label: 'سعر البيع',
                        requiredField: true,
                        child: TextFormField(
                          controller: _sellingController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                          validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: formField(
                        label: 'سعر الجملة',
                        child: TextFormField(
                          controller: _wholesaleController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: formField(
                        label: 'نسبة المكسب % (تلقائي)',
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            border: Border.all(color: Colors.grey[300]!, width: 1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${(profitPercent ?? 0).toStringAsFixed(1)} %',
                            style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                formField(
                  label: 'الباركود',
                  child: TextFormField(
                    controller: _barcodeController,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: formField(
                        label: 'الكمية',
                        requiredField: true,
                        child: TextFormField(
                          controller: _qtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                          validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: formField(
                        label: 'الحد الأدنى للتنبيه',
                        child: TextFormField(
                          controller: _minQtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                    ),
                  ],
                ),
                formField(
                  label: 'ملاحظات',
                  child: TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saveProduct,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.green[700],
                          side: BorderSide(color: Colors.green[700]!),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.white,
                        ),
                        child: Text(_isEditing ? 'حفظ التعديلات' : 'حفظ'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red[600],
                          side: BorderSide(color: Colors.red[600]!),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.white,
                        ),
                        child: const Text('إلغاء'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
