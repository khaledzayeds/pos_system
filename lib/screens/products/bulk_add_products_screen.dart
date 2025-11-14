import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/products_provider.dart';
import '../../models/product.dart';
import 'package:uuid/uuid.dart';

class BulkAddProductsScreen extends StatefulWidget {
  const BulkAddProductsScreen({Key? key}) : super(key: key);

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

  // ✅ أعرض الأعمدة ثابتة
  static const double colWidth1 = 50.0;   // #
  static const double colWidth2 = 120.0;  // الباركود
  static const double colWidth3 = 150.0;  // الاسم
  static const double colWidth4 = 120.0;  // القسم
  static const double colWidth5 = 90.0;   // الكمية
  static const double colWidth6 = 110.0;  // سعر الشراء
  static const double colWidth7 = 110.0;  // سعر البيع
  static const double colWidth8 = 110.0;  // سعر الجملة
  static const double colWidth9 = 90.0;   // الوحدة
  static const double colWidth10 = 100.0; // الحد الأدنى
  static const double colWidth11 = 60.0;  // حذف

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 10; i++) {
      _addRow();
    }

    // ✅ ربط السكرول الأفقي
    _dataScrollController.addListener(() {
      if (_headerScrollController.offset != _dataScrollController.offset) {
        _headerScrollController.jumpTo(_dataScrollController.offset);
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
      'unit': TextEditingController(),
      'minStock': TextEditingController(text: '5'),
      'focusNodes': {
        'barcode': FocusNode(),
        'name': FocusNode(),
        'category': FocusNode(),
        'quantity': FocusNode(),
        'purchasePrice': FocusNode(),
        'salePrice': FocusNode(),
        'wholesalePrice': FocusNode(),
        'unit': FocusNode(),
        'minStock': FocusNode(),
      },
    });
  }

  void _addMultipleRows() {
    final count = int.tryParse(_rowCountController.text) ?? 1;
    if (count > 0 && count <= 100) {
      setState(() {
        for (int i = 0; i < count; i++) {
          _addRow();
        }
      });
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    } else {
      _showSnackBar('الرجاء إدخال رقم من 1 إلى 100', Colors.orange);
    }
  }

  void _removeRow(int index) {
    if (_rows.length > 1) {
      setState(() {
        for (var key in ['barcode', 'name', 'category', 'quantity', 'purchasePrice', 'salePrice', 'wholesalePrice', 'unit', 'minStock']) {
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
      for (var key in ['barcode', 'name', 'category', 'quantity', 'purchasePrice', 'salePrice', 'wholesalePrice', 'unit', 'minStock']) {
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

  // ✅ دالة مساعدة للـ SnackBar
  void _showSnackBar(String message, Color color, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              color == Colors.green ? Icons.check_circle : Icons.info_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
        action: action,
      ),
    );
  }

  Future<void> _saveAll() async {
    final provider = context.read<ProductsProvider>();

    final validRows = _rows.where((row) {
      return (row['name'] as TextEditingController).text.trim().isNotEmpty;
    }).toList();

    if (validRows.isEmpty) {
      _showSnackBar('لا توجد منتجات للحفظ', Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    List<String> errors = [];
    int successCount = 0;

    for (int i = 0; i < validRows.length; i++) {
      final row = validRows[i];
      final barcode = (row['barcode'] as TextEditingController).text.trim();
      final name = (row['name'] as TextEditingController).text.trim();

      final existingByBarcode = barcode.isNotEmpty
          ? provider.products.where((p) => p.barcode == barcode).toList()
          : [];
      final existingByName = provider.products.where((p) => p.name == name).toList();

      if (existingByBarcode.isNotEmpty) {
        errors.add('الصف ${i + 1}: الباركود "$barcode" موجود بالفعل');
        continue;
      }
      if (existingByName.isNotEmpty) {
        errors.add('الصف ${i + 1}: المنتج "$name" موجود بالفعل');
        continue;
      }

      try {
        final product = Product(
          id: const Uuid().v4(),
          name: name,
          barcode: barcode.isEmpty ? null : barcode,
          category: (row['category'] as TextEditingController).text.trim().isEmpty
              ? null
              : (row['category'] as TextEditingController).text.trim(),
          quantity: int.tryParse((row['quantity'] as TextEditingController).text) ?? 0,
          purchasePrice: double.tryParse((row['purchasePrice'] as TextEditingController).text) ?? 0,
          salePrice: double.tryParse((row['salePrice'] as TextEditingController).text) ?? 0,
          wholesalePrice: double.tryParse((row['wholesalePrice'] as TextEditingController).text) ?? 0,
          unit: (row['unit'] as TextEditingController).text.trim().isEmpty
              ? null
              : (row['unit'] as TextEditingController).text.trim(),
          minStock: int.tryParse((row['minStock'] as TextEditingController).text) ?? 5,
        );
        await provider.addProduct(product);
        successCount++;
      } catch (e) {
        errors.add('الصف ${i + 1}: خطأ - $e');
      }
    }

    setState(() => _isSaving = false);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                successCount > 0 ? Icons.check_circle : Icons.error_outline,
                color: successCount > 0 ? Colors.green : Colors.red,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Text('نتيجة الحفظ'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'تم حفظ $successCount منتج بنجاح',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[900],
                        ),
                      ),
                    ],
                  ),
                ),
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red[700], size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'الأخطاء (${errors.length}):',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red[900],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...errors.take(5).map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $e', style: const TextStyle(fontSize: 12)),
                            )),
                        if (errors.length > 5)
                          Text(
                            '... و ${errors.length - 5} خطأ آخر',
                            style: TextStyle(fontSize: 12, color: Colors.red[700]),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (errors.isNotEmpty && successCount == 0)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('تعديل'),
              ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                if (successCount > 0) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[700],
                foregroundColor: Colors.white,
              ),
              child: Text(successCount > 0 ? 'إغلاق' : 'حسناً'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدخال منتجات متعددة'),
        backgroundColor: Colors.purple[700],
        elevation: 2,
        actions: [
          // ✅ عداد الصفوف
          Center(
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_rows.length} صف',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          if (!_isSaving)
            IconButton(
              icon: const Icon(Icons.save_alt),
              onPressed: _saveAll,
              tooltip: 'حفظ الكل',
            ),
        ],
      ),
      body: Column(
        children: [
          // 🟣 شريط التعليمات
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.purple.withOpacity(0.1), Colors.purple.withOpacity(0.05)],
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.purple[700], size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'املأ البيانات، الاسم فقط إلزامي. اضغط Tab في آخر خانة لإضافة صف جديد.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // 🌟 رأس الجدول الثابت
          _buildHeaderRow(),

          // 🌟 صفوف البيانات
          Expanded(
            child: _isSaving ? _buildLoadingIndicator() : _buildDataRows(),
          ),

          // 🟢 شريط الأزرار السفلي
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ✅ Loading محسّن
  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.purple[700]!),
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'جاري حفظ المنتجات...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.purple[700],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'الرجاء الانتظار',
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  // ✅ صفوف البيانات
  Widget _buildDataRows() {
    return ListView.builder(
      controller: _scrollController,
      itemCount: _rows.length,
      itemBuilder: (context, index) => _buildRow(index),
    );
  }

  // ✅ رأس الجدول
  Widget _buildHeaderRow() {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.purple.withOpacity(0.12),
            Colors.purple.withOpacity(0.05),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          bottom: BorderSide(color: Colors.purple.withOpacity(0.2), width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // العمود الأول الثابت
          Container(
            width: colWidth1,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              border: Border(right: BorderSide(color: Colors.purple.withOpacity(0.2))),
            ),
            child: const Text(
              '#',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.purple,
              ),
            ),
          ),
          // الأعمدة المتحركة
          Expanded(
            child: SingleChildScrollView(
              controller: _headerScrollController,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  _styledHeaderCell('الباركود', colWidth2),
                  _styledHeaderCell('الاسم *', colWidth3),
                  _styledHeaderCell('القسم', colWidth4),
                  _styledHeaderCell('الكمية', colWidth5),
                  _styledHeaderCell('سعر الشراء', colWidth6),
                  _styledHeaderCell('سعر البيع', colWidth7),
                  _styledHeaderCell('سعر الجملة', colWidth8),
                  _styledHeaderCell('الوحدة', colWidth9),
                  _styledHeaderCell('الحد الأدنى', colWidth10),
                  _styledHeaderCell('حذف', colWidth11),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _styledHeaderCell(String text, double width) {
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        border: Border(right: BorderSide(color: Colors.purple.withOpacity(0.1))),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: Color(0xFF4A148C),
        ),
      ),
    );
  }

  // ✅ صف البيانات (بدون AnimatedContainer لتحسين الأداء)
  Widget _buildRow(int index) {
    final row = _rows[index];
    final isLastRow = index == _rows.length - 1;
    final bgColor = index.isEven
        ? Colors.white
        : Colors.purple.withOpacity(0.03);

    return Container(
      height: 50,
      color: bgColor,
      child: Row(
        children: [
          // العمود الأول الثابت
          Container(
            width: colWidth1,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(right: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          // الأعمدة المتحركة
          Expanded(
            child: SingleChildScrollView(
              controller: _dataScrollController,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _dataCell(_textField(row, 'barcode', index, false), colWidth2),
                  _dataCell(_textField(row, 'name', index, false, required: true), colWidth3),
                  _dataCell(_textField(row, 'category', index, false), colWidth4),
                  _dataCell(_textField(row, 'quantity', index, true), colWidth5),
                  _dataCell(_textField(row, 'purchasePrice', index, true), colWidth6),
                  _dataCell(_textField(row, 'salePrice', index, true), colWidth7),
                  _dataCell(_textField(row, 'wholesalePrice', index, true), colWidth8),
                  _dataCell(_textField(row, 'unit', index, false), colWidth9),
                  _dataCell(_textField(row, 'minStock', index, true, isLast: isLastRow), colWidth10),
                  _dataCell(
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      onPressed: () => _removeRow(index),
                      padding: EdgeInsets.zero,
                      tooltip: 'حذف الصف',
                    ),
                    colWidth11,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dataCell(Widget child, double width) {
    return Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: child,
    );
  }

  Widget _textField(
    Map<String, dynamic> row,
    String field,
    int rowIndex,
    bool isNumber, {
    bool required = false,
    bool isLast = false,
  }) {
    final controller = row[field] as TextEditingController;
    final focusNode = row['focusNodes'][field] as FocusNode;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(fontSize: 13),
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (isLast && field == 'minStock') {
          setState(() => _addRow());
          Future.delayed(const Duration(milliseconds: 100), () {
            final newRow = _rows[rowIndex + 1];
            (newRow['focusNodes']['barcode'] as FocusNode).requestFocus();
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          });
        }
      },
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Colors.purple[700]!, width: 2),
        ),
        filled: true,
        fillColor: required ? Colors.purple[50] : Colors.white,
        // ✅ علامة النجمة للحقول المطلوبة
        suffixIcon: required
            ? Icon(Icons.star, size: 10, color: Colors.red[300])
            : null,
      ),
    );
  }

  // ✅ شريط الأزرار السفلي
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          )
        ],
      ),
      child: Row(
        children: [
          // حقل العدد
          SizedBox(
            width: 70,
            child: TextField(
              controller: _rowCountController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.purple[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.purple[700]!, width: 2),
                ),
                hintText: 'عدد',
                hintStyle: TextStyle(color: Colors.grey[400]),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // زر إضافة صفوف
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('إضافة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple[700],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: _addMultipleRows,
          ),
          const Spacer(),
          // زر حفظ الكل
          ElevatedButton.icon(
            icon: const Icon(Icons.save_rounded, size: 20),
            label: const Text('حفظ الكل'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[700],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
            ),
            onPressed: _isSaving ? null : _saveAll,
          ),
        ],
      ),
    );
  }
}
