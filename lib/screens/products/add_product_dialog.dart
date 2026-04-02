import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 🔴 للهزة
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:audioplayers/audioplayers.dart'; // 🔴 للصوت

import '../../helpers/barcode_scanner_helper.dart'; // 🔴 للاسكانر
import '../../models/accounting_models.dart';
import '../../providers/ledger_provider.dart';
import '../../providers/products_provider.dart';
import '../../models/product.dart';

class AddProductDialog extends StatefulWidget {
  final Product? product;
  final String initialName;
  final String initialBarcode;
  
  const AddProductDialog({
    super.key,
    this.product,
    this.initialName = '',
    this.initialBarcode = '',
  });

  @override
  State<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  final _categoryController = TextEditingController();
  final _quantityController = TextEditingController(text: '0');
  final _purchasePriceController = TextEditingController();
  final _salePriceController = TextEditingController();
  final _wholesalePriceController = TextEditingController();
  final _marginController = TextEditingController();
  final _unitController = TextEditingController();
  final _minStockController = TextEditingController(text: '5');
  final _notesController = TextEditingController();

  String _selectedType = 'inventory';
  String? _imagePath;
  String? _linkedAccountId;

  bool _isEditing = false;
  bool _isSaving = false;
  final FocusNode _marginFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _barcodeController = TextEditingController(text: widget.initialBarcode);

    if (widget.product != null) {
      _isEditing = true;
      _nameController.text = widget.product!.name;
      _barcodeController.text = widget.product!.barcode ?? '';
      _categoryController.text = widget.product!.category ?? '';
      _quantityController.text = widget.product!.quantity.toString();
      _purchasePriceController.text = widget.product!.purchasePrice.toString();
      _salePriceController.text = widget.product!.salePrice.toString();
      _wholesalePriceController.text = widget.product!.wholesalePrice.toString();
      _unitController.text = widget.product!.unit ?? '';
      _minStockController.text = widget.product!.minStock.toString();
      _notesController.text = widget.product!.notes ?? '';
      _selectedType = widget.product!.type;
      _imagePath = widget.product!.imagePath;
      _linkedAccountId = widget.product!.linkedAccountId;
      _calculateMargin();
    }
    _purchasePriceController.addListener(_calculateMargin);
    _salePriceController.addListener(_calculateMargin);
  }

  @override
  void dispose() {
    _purchasePriceController.removeListener(_calculateMargin);
    _salePriceController.removeListener(_calculateMargin);
    _nameController.dispose();
    _barcodeController.dispose();
    _categoryController.dispose();
    _quantityController.dispose();
    _purchasePriceController.dispose();
    _salePriceController.dispose();
    _wholesalePriceController.dispose();
    _marginController.dispose();
    _unitController.dispose();
    _minStockController.dispose();
    _notesController.dispose();
    _marginFocusNode.dispose();
    super.dispose();
  }

  void _calculateMargin() {
    if (_purchasePriceController.text.isEmpty || _salePriceController.text.isEmpty) return;
    final cost = double.tryParse(_purchasePriceController.text) ?? 0;
    final price = double.tryParse(_salePriceController.text) ?? 0;
    if (cost > 0) {
      final margin = ((price - cost) / cost) * 100;
      if (!_marginFocusNode.hasFocus) {
        _marginController.text = margin.toStringAsFixed(1);
      }
    }
  }

  void _calculatePriceFromMargin(String marginVal) {
    if (_purchasePriceController.text.isEmpty || marginVal.isEmpty) return;
    final cost = double.tryParse(_purchasePriceController.text) ?? 0;
    final margin = double.tryParse(marginVal) ?? 0;
    if (cost > 0) {
      final price = cost + (cost * margin / 100);
      _salePriceController.removeListener(_calculateMargin);
      _salePriceController.text = price.toStringAsFixed(2);
      _salePriceController.addListener(_calculateMargin);
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imagePath = image.path);
    }
  }

  void _showCartonCalculator() {
    final totalCtrl = TextEditingController();
    final countCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حاسبة سعر الكرتونة', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: totalCtrl, decoration: const InputDecoration(labelText: 'سعر الكرتونة', suffixText: 'ج.م'), keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            TextField(controller: countCtrl, decoration: const InputDecoration(labelText: 'عدد القطع'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final total = double.tryParse(totalCtrl.text) ?? 0;
              final count = int.tryParse(countCtrl.text) ?? 0;
              if (total > 0 && count > 0) {
                final piecePrice = total / count;
                _purchasePriceController.text = piecePrice.toStringAsFixed(2);
                Navigator.pop(ctx);
              }
            },
            child: const Text('حساب وإضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    
    try {
      if (_barcodeController.text.trim().isEmpty) {
        _barcodeController.text = 'MEZ${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
      }

      final isInventory = _selectedType == 'inventory';
      final isDiscount = _selectedType == 'discount';

      final qty = isInventory ? int.parse(_quantityController.text.isEmpty ? '0' : _quantityController.text) : 0;
      final minStock = isInventory ? int.parse(_minStockController.text.isEmpty ? '5' : _minStockController.text) : 0;
      final purchasePrice = isDiscount ? 0.0 : double.parse(_purchasePriceController.text.isEmpty ? '0' : _purchasePriceController.text);
      final wholesalePrice = isDiscount ? 0.0 : double.parse(_wholesalePriceController.text.isEmpty ? '0' : _wholesalePriceController.text);
      final salePrice = double.parse(_salePriceController.text.isEmpty ? '0' : _salePriceController.text);

      final provider = context.read<ProductsProvider>();

      if (_isEditing) {
        widget.product!.name = _nameController.text;
        widget.product!.barcode = _barcodeController.text.isEmpty ? null : _barcodeController.text;
        widget.product!.category = _categoryController.text.isEmpty ? null : _categoryController.text;
        widget.product!.quantity = qty;
        widget.product!.purchasePrice = purchasePrice;
        widget.product!.salePrice = salePrice;
        widget.product!.wholesalePrice = wholesalePrice;
        widget.product!.unit = _unitController.text.isEmpty ? null : _unitController.text;
        widget.product!.minStock = minStock;
        widget.product!.notes = _notesController.text.isEmpty ? null : _notesController.text;
        widget.product!.type = _selectedType;
        widget.product!.linkedAccountId = _linkedAccountId;
        if (_imagePath != null) widget.product!.imagePath = _imagePath;
        
        await provider.updateProduct(widget.product!);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تعديل العنصر'), backgroundColor: Colors.green));
          Navigator.pop(context, widget.product);
        }
      } else {
        final newProduct = Product(
          id: const Uuid().v4(),
          name: _nameController.text,
          barcode: _barcodeController.text.isEmpty ? null : _barcodeController.text,
          category: _categoryController.text.isEmpty ? null : _categoryController.text,
          quantity: qty,
          purchasePrice: purchasePrice,
          salePrice: salePrice,
          wholesalePrice: wholesalePrice,
          unit: _unitController.text.isEmpty ? null : _unitController.text,
          minStock: minStock,
          notes: _notesController.text.isEmpty ? null : _notesController.text,
          type: _selectedType,
          linkedAccountId: _linkedAccountId,
          imagePath: _imagePath,
        );
        
        await provider.addProduct(newProduct);
        
        if (qty > 0 && purchasePrice > 0 && _selectedType == 'inventory') {
          await context.read<LedgerProvider>().postOpeningBalance(
            referenceId: newProduct.id,
            accountId: '1020',
            amount: qty * purchasePrice,
            note: 'رصيد افتتاحي للمخزون: ${newProduct.name}',
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الإضافة بنجاح'), backgroundColor: Colors.green));
          Navigator.pop(context, newProduct);
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _inputDec(String label, IconData icon, {String? hint, String? suffix, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      suffixIcon: suffixIcon,
      prefixIcon: Icon(icon, color: const Color(0xFF8C9DA8), size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD7E1E8))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD7E1E8))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF8C9DA8), width: 1.5)),
    );
  }

  Widget _buildLinkedAccountDropdown() {
    if (_selectedType != 'service') return const SizedBox.shrink();

    final ledger = context.watch<LedgerProvider>();
    final safeAccounts = ledger.accounts.where((a) => 
      a.type == AccountType.asset && !['1020', '1030', '1040'].contains(a.id)
    ).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DropdownButtonFormField<String>(
        value: _linkedAccountId,
        decoration: _inputDec('ربط بمحفظة/خزنة (ضروري لخدمات فوري)', Icons.account_balance_wallet_outlined),
        items: [
          const DropdownMenuItem(value: null, child: Text('بدون ربط (إيراد خدمات مباشر)')),
          ...safeAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))),
        ],
        onChanged: (val) => setState(() => _linkedAccountId = val),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isInventory = _selectedType == 'inventory';
    final bool isService = _selectedType == 'service';
    final bool isDiscount = _selectedType == 'discount';

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMobile = constraints.maxWidth < 600;
        
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: EdgeInsets.all(isMobile ? 8 : 16),
          backgroundColor: const Color(0xFFF3F8FB),
          child: Container(
            constraints: BoxConstraints(maxWidth: 850, maxHeight: MediaQuery.of(context).size.height * 0.9),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAF3F7),
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_isEditing ? 'تعديل بيانات' : 'إضافة عنصر سريع', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF546874))),
                      IconButton(icon: const Icon(Icons.close), color: Colors.redAccent, onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                ),
                
                // Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Image and Basic Info
                          isMobile
                              ? Column(
                                  children: [
                                    if (!isDiscount) _buildImagePicker(),
                                    if (!isDiscount) const SizedBox(height: 20),
                                    _buildTypeDropdown(),
                                    const SizedBox(height: 12),
                                    _buildNameField(isDiscount),
                                  ],
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!isDiscount) _buildImagePicker(),
                                    if (!isDiscount) const SizedBox(width: 20),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildTypeDropdown(),
                                          const SizedBox(height: 12),
                                          _buildNameField(isDiscount),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                          
                          const SizedBox(height: 24),
                          isMobile
                              ? Column(
                                  children: [
                                    _buildBarcodeField(),
                                    if (!isDiscount) const SizedBox(height: 16),
                                    if (!isDiscount) _buildCategoryField(),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(flex: 2, child: _buildBarcodeField()),
                                    if (!isDiscount) const SizedBox(width: 16),
                                    if (!isDiscount) Expanded(flex: 1, child: _buildCategoryField()),
                                  ],
                                ),

                          const SizedBox(height: 24),
                          const Divider(color: Color(0xFFDCE6EC)),
                          const SizedBox(height: 24),
                          
                          Text(isDiscount ? 'قيمة الخصم' : 'معلومات التسعير', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
                          const SizedBox(height: 16),
                          
                          if (isDiscount) ...[
                            _buildSalePriceField(label: 'قيمة الخصم (ج.م)'),
                          ] else if (isService) ...[
                            if (isMobile) Column(
                              children: [
                                _buildPurchasePriceField(label: 'تكلفة الخدمة الافتراضية (إن وجدت)'),
                                const SizedBox(height: 16),
                                _buildSalePriceField(label: 'سعر الخدمة (اتركه 0 للسعر المتغير)'),
                              ],
                            ) else Row(
                              children: [
                                Expanded(child: _buildPurchasePriceField(label: 'تكلفة الخدمة الافتراضية (إن وجدت)')),
                                const SizedBox(width: 12),
                                Expanded(child: _buildSalePriceField(label: 'سعر الخدمة (اتركه 0 للسعر المتغير)')),
                              ],
                            ),
                            _buildLinkedAccountDropdown(),
                            
                          ] else ...[
                            isMobile
                                ? Column(
                                    children: [
                                      _buildPurchasePriceField(),
                                      const SizedBox(height: 16),
                                      _buildSalePriceField(),
                                      const SizedBox(height: 16),
                                      _buildMarginField(),
                                      const SizedBox(height: 16),
                                      _buildWholesalePriceField(),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(child: _buildPurchasePriceField()),
                                          const SizedBox(width: 12),
                                          Expanded(child: _buildSalePriceField()),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(child: _buildMarginField()),
                                          const SizedBox(width: 12),
                                          Expanded(child: _buildWholesalePriceField()),
                                        ],
                                      ),
                                    ],
                                  ),
                          ],

                          if (isInventory) ...[
                            const SizedBox(height: 24),
                            const Divider(color: Color(0xFFDCE6EC)),
                            const SizedBox(height: 24),
                            const Text('معلومات المخزون', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF546874))),
                            const SizedBox(height: 16),
                            
                            isMobile
                                ? Column(
                                    children: [
                                      _buildQuantityField(),
                                      const SizedBox(height: 16),
                                      _buildMinStockField(),
                                      const SizedBox(height: 16),
                                      _buildUnitField(),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      Expanded(child: _buildQuantityField()),
                                      const SizedBox(width: 12),
                                      Expanded(child: _buildMinStockField()),
                                      const SizedBox(width: 12),
                                      Expanded(child: _buildUnitField()),
                                    ],
                                  ),
                          ],
                          
                          const SizedBox(height: 24),
                          const Divider(color: Color(0xFFDCE6EC)),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _notesController,
                            decoration: _inputDec('ملاحظات إضافية', Icons.notes_outlined),
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // Footer Buttons
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSaving ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade400,
                          side: BorderSide(color: Colors.red.shade200),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('إلغاء'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveProduct,
                        icon: _isSaving
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ البيانات'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8C9DA8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }

  // 🔴 إضافة الاسكانر لخانة الباركود
  Widget _buildBarcodeField() => Row(
    children: [
      Expanded(
        child: TextFormField(
          controller: _barcodeController,
          decoration: _inputDec('الباركود', Icons.qr_code, hint: 'اتركه فارغاً للتوليد التلقائي'),
          keyboardType: TextInputType.number,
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
                  HapticFeedback.vibrate();
                  try {
                    final player = AudioPlayer();
                    await player.play(AssetSource('sounds/beep.mp3'));
                  } catch (_) {}
                  _barcodeController.text = code;
                }
              }
            },
          ),
        ),
      ],
    ],
  );

  Widget _buildImagePicker() => GestureDetector(
    onTap: _pickImage,
    child: Container(
      width: 80, height: 80,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF5F8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD7E1E8)),
        image: _imagePath != null ? DecorationImage(image: FileImage(File(_imagePath!)), fit: BoxFit.cover) : null,
      ),
      child: _imagePath == null ? const Icon(Icons.add_a_photo_outlined, color: Color(0xFF7A9BAA), size: 30) : null,
    ),
  );

  Widget _buildTypeDropdown() => DropdownButtonFormField<String>(
    value: _selectedType,
    decoration: _inputDec('نوع العنصر (Type)', Icons.merge_type),
    items: const [
      DropdownMenuItem(value: 'inventory', child: Text('منتج مخزني (يتم جرده)')),
      DropdownMenuItem(value: 'service', child: Text('خدمة (مثل: شحن فوري، تغليف)')),
      DropdownMenuItem(value: 'discount', child: Text('كوبون / خصم')),
    ],
    onChanged: (val) {
      if (val != null) setState(() => _selectedType = val);
    },
  );

  Widget _buildNameField(bool isDiscount) => TextFormField(
    controller: _nameController,
    decoration: _inputDec(isDiscount ? 'اسم الخصم (مثال: خصم خاص)' : 'اسم المنتج / الخدمة', isDiscount ? Icons.local_offer : Icons.inventory_2_outlined),
    validator: (v) => v == null || v.trim().isEmpty ? 'مطلوب' : null,
  );

  Widget _buildCategoryField() => TextFormField(
    controller: _categoryController,
    decoration: _inputDec('التصنيف (اختياري)', Icons.category_outlined),
  );

  Widget _buildPurchasePriceField({String label = 'سعر التكلفة'}) => TextFormField(
    controller: _purchasePriceController,
    decoration: _inputDec(label, Icons.shopping_cart_outlined, 
      suffixIcon: _selectedType == 'inventory' ? IconButton(icon: const Icon(Icons.calculate_outlined, color: Colors.blue), tooltip: 'حاسبة الكرتونة', onPressed: _showCartonCalculator) : null
    ),
    keyboardType: TextInputType.number,
    validator: (v) => v == null || double.tryParse(v) == null ? 'أدخل رقماً' : null,
  );

  Widget _buildSalePriceField({String label = 'سعر البيع (مستهلك)'}) => TextFormField(
    controller: _salePriceController,
    decoration: _inputDec(label, Icons.sell_outlined, suffix: 'ج.م'),
    keyboardType: TextInputType.number,
    validator: (v) => v == null || double.tryParse(v) == null ? 'أدخل رقماً' : null,
  );

  Widget _buildMarginField() => TextFormField(
    controller: _marginController,
    focusNode: _marginFocusNode,
    decoration: _inputDec('نسبة الربح', Icons.percent),
    keyboardType: TextInputType.number,
    onChanged: _calculatePriceFromMargin,
  );

  Widget _buildWholesalePriceField() => TextFormField(
    controller: _wholesalePriceController,
    decoration: _inputDec('سعر الجملة (اختياري)', Icons.local_offer_outlined, suffix: 'ج.م'),
    keyboardType: TextInputType.number,
  );

  Widget _buildQuantityField() => TextFormField(
    controller: _quantityController,
    decoration: _inputDec('الكمية الافتتاحية', Icons.format_list_numbered_rtl),
    keyboardType: TextInputType.number,
    validator: (v) => v == null || int.tryParse(v) == null ? 'أدخل رقماً' : null,
  );

  Widget _buildMinStockField() => TextFormField(
    controller: _minStockController,
    decoration: _inputDec('حد النواقص', Icons.warning_amber_rounded),
    keyboardType: TextInputType.number,
  );

  Widget _buildUnitField() => TextFormField(
    controller: _unitController,
    decoration: _inputDec('الوحدة', Icons.scale_outlined, hint: 'كجم، قطعة، لتر...'),
  );
}