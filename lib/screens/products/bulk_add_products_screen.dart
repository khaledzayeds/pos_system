import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:audioplayers/audioplayers.dart'; 

import '../../helpers/barcode_scanner_helper.dart';
import '../../models/product.dart';
import '../../providers/ledger_provider.dart';
import '../../providers/products_provider.dart';

class BulkAddProductsScreen extends StatefulWidget {
  const BulkAddProductsScreen({super.key});

  @override
  State<BulkAddProductsScreen> createState() => _BulkAddProductsScreenState();
}

class _BulkAddProductsScreenState extends State<BulkAddProductsScreen> {
  final List<Map<String, dynamic>> _rows = [];
  final _scrollController = ScrollController();
  final _headerScrollController = ScrollController();
  final _dataScrollController = ScrollController();
  final _rowCountController = TextEditingController(text: '1');
  bool _isSaving = false;

  // أعمدة الجدول للديسكتوب
  static const double colWidth1 = 50.0;   // #
  static const double colWidth2 = 140.0;  // الباركود
  static const double colWidth3 = 180.0;  // الاسم
  static const double colWidth4 = 130.0;  // القسم
  static const double colWidth5 = 100.0;  // الكمية
  static const double colWidth6 = 120.0;  // سعر الشراء
  static const double colWidth7 = 120.0;  // سعر البيع
  static const double colWidth8 = 120.0;  // سعر الجملة
  static const double colWidth9 = 100.0;  // حاسبة سعر القطعة
  static const double colWidth10 = 100.0; // الحد الأدنى
  static const double colWidth11 = 60.0;  // حذف

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      _addRow();
    }

    _dataScrollController.addListener(() {
      if (_headerScrollController.hasClients && _dataScrollController.hasClients) {
        if (_headerScrollController.offset != _dataScrollController.offset) {
          _headerScrollController.jumpTo(_dataScrollController.offset);
        }
      }
    });
  }

  void _addRow() {
    _rows.add({
      'barcode': TextEditingController(),
      'name': TextEditingController(),
      'category': TextEditingController(),
      'quantity': TextEditingController(text: '0'),
      'purchasePrice': TextEditingController(text: '0'),
      'salePrice': TextEditingController(text: '0'),
      'wholesalePrice': TextEditingController(text: '0'),
      'minStock': TextEditingController(text: '5'),
      'focusNodes': {
        'barcode': FocusNode(),
        'name': FocusNode(),
        'category': FocusNode(),
        'quantity': FocusNode(),
        'purchasePrice': FocusNode(),
        'salePrice': FocusNode(),
        'wholesalePrice': FocusNode(),
        'minStock': FocusNode(),
      },
    });
  }

  void _addMultipleRows() {
    final count = int.tryParse(_rowCountController.text) ?? 1;
    if (count > 0 && count <= 100) {
      setState(() {
        for (int i = 0; i < count; i++) _addRow();
      });
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } else {
      _showSnackBar('الرجاء إدخال رقم من 1 إلى 100', Colors.orange);
    }
  }

  void _removeRow(int index) {
    if (_rows.length > 1) {
      setState(() {
        for (var key in ['barcode', 'name', 'category', 'quantity', 'purchasePrice', 'salePrice', 'wholesalePrice', 'minStock']) {
          (_rows[index][key] as TextEditingController).dispose();
          (_rows[index]['focusNodes'][key] as FocusNode).dispose();
        }
        _rows.removeAt(index);
      });
    } else {
      _showSnackBar('لا يمكن حذف آخر صف', Colors.orange);
    }
  }

  @override
  void dispose() {
    for (var row in _rows) {
      for (var key in ['barcode', 'name', 'category', 'quantity', 'purchasePrice', 'salePrice', 'wholesalePrice', 'minStock']) {
        (row[key] as TextEditingController).dispose();
        (row['focusNodes'][key] as FocusNode).dispose();
      }
    }
    _scrollController.dispose();
    _headerScrollController.dispose();
    _dataScrollController.dispose();
    _rowCountController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(color == Colors.green ? Icons.check_circle : Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // 🔴 حاسبة سعر القطعة في الكرتونة (ترمي الناتج في سعر الشراء)
  void _showCartonCalculator(BuildContext context, TextEditingController purchasePriceCtrl) {
    final totalCtrl = TextEditingController();
    final countCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.calculate_outlined, color: Color(0xFF7A9BAA)),
            SizedBox(width: 8),
            Text('حساب تكلفة القطعة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: totalCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'سعر الكرتونة الإجمالي (ج.م)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'عدد القطع داخل الكرتونة', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              final total = double.tryParse(totalCtrl.text) ?? 0;
              final count = int.tryParse(countCtrl.text) ?? 0;
              if (total > 0 && count > 0) {
                final piecePrice = total / count;
                purchasePriceCtrl.text = piecePrice.toStringAsFixed(2); // ترمي الناتج في الشراء
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white),
            child: const Text('حساب وإضافة'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAll() async {
    final provider = context.read<ProductsProvider>();
    final ledgerProvider = context.read<LedgerProvider>();

    final validRows = _rows.where((row) {
      return (row['name'] as TextEditingController).text.trim().isNotEmpty;
    }).toList();

    if (validRows.isEmpty) {
      _showSnackBar('لا توجد منتجات للحفظ (حقل الاسم مطلوب)', Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    List<String> errors = [];
    int successCount = 0;

    for (int i = 0; i < validRows.length; i++) {
      final row = validRows[i];
      String barcode = (row['barcode'] as TextEditingController).text.trim();
      
      if (barcode.isEmpty) {
        barcode = 'MEZ${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}$i';
      }
      final name = (row['name'] as TextEditingController).text.trim();

      final existingByBarcode = barcode.isNotEmpty ? provider.products.where((p) => p.barcode == barcode).toList() : [];
      final existingByName = provider.products.where((p) => p.name == name).toList();

      if (existingByBarcode.isNotEmpty) {
        errors.add('المنتج "${name}": الباركود "$barcode" موجود بالفعل');
        continue;
      }
      if (existingByName.isNotEmpty) {
        errors.add('المنتج "$name" موجود بالفعل');
        continue;
      }

      try {
        final product = Product(
          id: const Uuid().v4(),
          name: name,
          barcode: barcode.isEmpty ? null : barcode,
          category: (row['category'] as TextEditingController).text.trim().isEmpty ? null : (row['category'] as TextEditingController).text.trim(),
          quantity: int.tryParse((row['quantity'] as TextEditingController).text) ?? 0,
          purchasePrice: double.tryParse((row['purchasePrice'] as TextEditingController).text) ?? 0,
          salePrice: double.tryParse((row['salePrice'] as TextEditingController).text) ?? 0,
          wholesalePrice: double.tryParse((row['wholesalePrice'] as TextEditingController).text) ?? 0,
          unit: null, 
          minStock: int.tryParse((row['minStock'] as TextEditingController).text) ?? 5,
        );
        
        await provider.addProduct(product);
        
        if (product.quantity > 0 && product.purchasePrice > 0 && product.type == 'inventory') {
          await ledgerProvider.postOpeningBalance(
            referenceId: product.id, accountId: '1020', 
            amount: product.quantity * product.purchasePrice,
            note: 'رصيد افتتاحي (إضافة مجمعة): ${product.name}',
          );
        }
        successCount++;
      } catch (e) {
        errors.add('خطأ في "$name": $e');
      }
    }

    setState(() => _isSaving = false);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(successCount > 0 ? Icons.check_circle : Icons.error_outline, color: successCount > 0 ? Colors.green : Colors.red, size: 28),
              const SizedBox(width: 12),
              const Text('نتيجة الحفظ', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (successCount > 0)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.shade200)),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text('تم حفظ $successCount منتج بنجاح', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade900)),
                      ],
                    ),
                  ),
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.shade200)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                            const SizedBox(width: 8),
                            Text('الأخطاء (${errors.length}):', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade900)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...errors.take(5).map((e) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $e', style: const TextStyle(fontSize: 12)))),
                        if (errors.length > 5) Text('... و ${errors.length - 5} خطأ آخر', style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (errors.isNotEmpty && successCount == 0)
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تعديل البيانات', style: TextStyle(color: Color(0xFF546874)))),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                if (successCount > 0) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: Text(successCount > 0 ? 'إغلاق ومتابعة' : 'حسناً'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      appBar: AppBar(
        title: const Text('إضافة منتجات متعددة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF546874),
        elevation: 0,
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(left: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF8C9DA8).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('${_rows.length} منتجات', style: const TextStyle(color: Color(0xFF546874), fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!isMobile) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Colors.white,
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF7A9BAA), size: 20),
                  SizedBox(width: 8),
                  Expanded(child: Text('املأ البيانات مباشرة كأنك تستخدم شيت إكسيل. اضغط Tab للتنقل السريع.', style: TextStyle(fontSize: 13, color: Color(0xFF546874)))),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFDCE6EC)),
            _buildDesktopHeaderRow(),
          ],

          Expanded(
            child: _isSaving 
                ? _buildLoadingIndicator() 
                : isMobile ? _buildMobileCards() : _buildDesktopDataRows(),
          ),

          _buildBottomBar(isMobile),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8C9DA8)), strokeWidth: 3),
          const SizedBox(height: 16),
          const Text('جاري حفظ المنتجات...', style: TextStyle(fontSize: 16, color: Color(0xFF546874), fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // Layout الخاص بالموبايل (كروت متتالية مع حل مشكلة العرض)
  // ══════════════════════════════════════════════════════════════
  Widget _buildMobileCards() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: _rows.length,
      itemBuilder: (context, index) {
        final row = _rows[index];
        final isLastRow = index == _rows.length - 1;

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFDCE6EC))),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFEAF3F7), borderRadius: BorderRadius.circular(8)),
                      child: Text('منتج #${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF546874))),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () => _removeRow(index),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Expanded(
                      child: _buildMobileField(row, 'barcode', 'الباركود (اختياري)', Icons.qr_code),
                    ),
                    if (BarcodeScannerHelper.hasCameraScanner) ...[
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(color: const Color(0xFF8C9DA8), borderRadius: BorderRadius.circular(12)),
                        child: IconButton(
                          icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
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
                                (row['barcode'] as TextEditingController).text = code;
                                (row['focusNodes']['name'] as FocusNode).requestFocus();
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _buildMobileField(row, 'name', 'اسم المنتج *', Icons.inventory_2_outlined, required: true),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(child: _buildMobileField(row, 'category', 'القسم', Icons.category_outlined)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMobileField(row, 'quantity', 'الكمية الافتتاحية', Icons.numbers, isNumber: true)),
                  ],
                ),
                const SizedBox(height: 12),

                // 🔴 الأسعار (تحت بعض عشان الكلام يظهر كامل)
                _buildMobileField(row, 'purchasePrice', 'سعر الشراء (التكلفة)', Icons.attach_money, isNumber: true),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildMobileField(row, 'salePrice', 'سعر البيع', Icons.sell_outlined, isNumber: true)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMobileField(row, 'wholesalePrice', 'سعر الجملة', Icons.local_offer_outlined, isNumber: true)),
                  ],
                ),
                const SizedBox(height: 12),

                // 🔴 حاسبة الكرتونة والحد الأدنى
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showCartonCalculator(context, row['purchasePrice'] as TextEditingController),
                        icon: const Icon(Icons.calculate_outlined, size: 18),
                        label: const Text('حاسبة الكرتونة', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7A9BAA),
                          side: const BorderSide(color: Color(0xFFDCE6EC)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMobileField(row, 'minStock', 'حد النواقص', Icons.warning_amber_rounded, isNumber: true, isLast: isLastRow, index: index)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMobileField(Map<String, dynamic> row, String field, String label, IconData icon, {bool required = false, bool isNumber = false, bool isLast = false, int index = 0}) {
    final controller = row[field] as TextEditingController;
    final focusNode = row['focusNodes'][field] as FocusNode;

    return TextField(
      controller: controller, focusNode: focusNode, keyboardType: isNumber ? TextInputType.number : TextInputType.text, textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (isLast && field == 'minStock') {
          setState(() => _addRow());
          Future.delayed(const Duration(milliseconds: 100), () {
            final newRow = _rows[index + 1];
            (newRow['focusNodes']['barcode'] as FocusNode).requestFocus();
            if (_scrollController.hasClients) {
              _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
            }
          });
        }
      },
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon, size: 18, color: const Color(0xFF8C9DA8)), isDense: true, filled: true,
        fillColor: required ? const Color(0xFFFFF9F9) : const Color(0xFFF8FBFD),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: required ? Colors.red.shade200 : const Color(0xFFDCE6EC))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: required ? Colors.red.shade200 : const Color(0xFFDCE6EC))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF8C9DA8))),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // Layout الخاص بالديسكتوب (جدول الإكسيل)
  // ══════════════════════════════════════════════════════════════
  Widget _buildDesktopHeaderRow() {
    return Container(
      height: 50,
      decoration: const BoxDecoration(color: Color(0xFFEFF5F8), border: Border(bottom: BorderSide(color: Color(0xFFDCE6EC)))),
      child: Row(
        children: [
          Container(width: colWidth1, alignment: Alignment.center, decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFDCE6EC)))), child: const Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF546874)))),
          Expanded(
            child: SingleChildScrollView(
              controller: _headerScrollController, scrollDirection: Axis.horizontal, physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  _styledHeaderCell('الباركود', colWidth2), _styledHeaderCell('اسم المنتج *', colWidth3), _styledHeaderCell('القسم', colWidth4),
                  _styledHeaderCell('الكمية', colWidth5), _styledHeaderCell('سعر الشراء', colWidth6), _styledHeaderCell('سعر البيع', colWidth7),
                  _styledHeaderCell('سعر الجملة', colWidth8), 
                  _styledHeaderCell('حاسبة القطعة', colWidth9), // 🔴 تعديل العنوان للديسكتوب
                  _styledHeaderCell('الحد الأدنى', colWidth10), _styledHeaderCell('إجراء', colWidth11),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _styledHeaderCell(String text, double width) {
    return Container(width: width, alignment: Alignment.center, decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFDCE6EC)))), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF546874))));
  }

  Widget _buildDesktopDataRows() {
    return ListView.builder(
      controller: _scrollController,
      itemCount: _rows.length,
      itemBuilder: (context, index) {
        final row = _rows[index];
        final isLastRow = index == _rows.length - 1;
        final bgColor = index.isEven ? Colors.white : const Color(0xFFF8FBFD);

        return Container(
          height: 52,
          decoration: BoxDecoration(color: bgColor, border: const Border(bottom: BorderSide(color: Color(0xFFEAF3F7)))),
          child: Row(
            children: [
              Container(width: colWidth1, alignment: Alignment.center, decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFEAF3F7)))), child: Text('${index + 1}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey.shade400))),
              Expanded(
                child: SingleChildScrollView(
                  controller: _dataScrollController, scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _dataCell(_desktopTextField(row, 'barcode', index, false), colWidth2),
                      _dataCell(_desktopTextField(row, 'name', index, false, required: true), colWidth3),
                      _dataCell(_desktopTextField(row, 'category', index, false), colWidth4),
                      _dataCell(_desktopTextField(row, 'quantity', index, true), colWidth5),
                      _dataCell(_desktopTextField(row, 'purchasePrice', index, true), colWidth6),
                      _dataCell(_desktopTextField(row, 'salePrice', index, true), colWidth7),
                      _dataCell(_desktopTextField(row, 'wholesalePrice', index, true), colWidth8),
                      // 🔴 زرار حاسبة القطعة في الديسكتوب
                      _dataCell(
                        IconButton(
                          tooltip: 'حساب تكلفة القطعة من الكرتونة',
                          icon: const Icon(Icons.calculate_outlined, color: Color(0xFF7A9BAA)),
                          onPressed: () => _showCartonCalculator(context, row['purchasePrice'] as TextEditingController),
                        ),
                        colWidth9,
                      ),
                      _dataCell(_desktopTextField(row, 'minStock', index, true, isLast: isLastRow), colWidth10),
                      _dataCell(IconButton(icon: Icon(Icons.delete_outline, size: 18, color: Colors.red.shade300), onPressed: () => _removeRow(index), tooltip: 'حذف الصف'), colWidth11),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dataCell(Widget child, double width) {
    return Container(width: width, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6), child: child);
  }

  Widget _desktopTextField(Map<String, dynamic> row, String field, int rowIndex, bool isNumber, {bool required = false, bool isLast = false}) {
    final controller = row[field] as TextEditingController;
    final focusNode = row['focusNodes'][field] as FocusNode;

    return TextField(
      controller: controller, focusNode: focusNode, keyboardType: isNumber ? TextInputType.number : TextInputType.text, style: const TextStyle(fontSize: 13), textAlign: isNumber ? TextAlign.center : TextAlign.start, textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (isLast && field == 'minStock') {
          setState(() => _addRow());
          Future.delayed(const Duration(milliseconds: 100), () {
            final newRow = _rows[rowIndex + 1];
            (newRow['focusNodes']['barcode'] as FocusNode).requestFocus();
            if (_scrollController.hasClients) {
              _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
            }
          });
        }
      },
      decoration: InputDecoration(
        isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: required ? Colors.red.shade100 : Colors.transparent)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFF8C9DA8), width: 1.5)),
        filled: true, fillColor: required ? const Color(0xFFFFF9F9) : Colors.white,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // شريط الحفظ السفلي
  // ══════════════════════════════════════════════════════════════
  Widget _buildBottomBar(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
      child: isMobile 
      ? Row( 
          children: [
            OutlinedButton(
              onPressed: _addMultipleRows,
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Icon(Icons.add, color: Color(0xFF546874)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save_rounded, size: 20),
                label: const Text('حفظ الكل', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                onPressed: _isSaving ? null : _saveAll,
              ),
            ),
          ],
        )
      : Row( 
          children: [
            SizedBox(
              width: 70,
              child: TextField(
                controller: _rowCountController, keyboardType: TextInputType.number, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold),
                decoration: InputDecoration(isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDCE6EC))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDCE6EC))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF8C9DA8)))),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.add, size: 18), label: const Text('إضافة صفوف'),
              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF546874), side: const BorderSide(color: Color(0xFFDCE6EC)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              onPressed: _addMultipleRows,
            ),
            const Spacer(),
            ElevatedButton.icon(
              icon: const Icon(Icons.save_rounded, size: 20), label: const Text('حفظ الكل', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8C9DA8), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), elevation: 0),
              onPressed: _isSaving ? null : _saveAll,
            ),
          ],
        ),
    );
  }
}