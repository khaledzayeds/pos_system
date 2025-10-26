import 'package:flutter/material.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({Key? key}) : super(key: key);

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _buyingController = TextEditingController();
  final _sellingController = TextEditingController();
  double? profitPercent = 0;

  @override
  void initState() {
    super.initState();
    _buyingController.addListener(_calculateProfit);
    _sellingController.addListener(_calculateProfit);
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
    super.dispose();
  }

  Widget formField(
      {required String label,
      required Widget child,
      String? note,
      bool requiredField = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 13, color: Colors.grey[800]),
              ),
              if (requiredField)
                const Text(' *', style: TextStyle(color: Colors.red)),
              if (note != null)
                Text(
                  '  $note',
                  style: const TextStyle(fontSize: 12, color: Colors.blue),
                ),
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
        title: const Text('إضافة منتج جديد'),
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
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'مطلوب' : null,
                  ),
                ),
                formField(
                  label: 'القسم',
                  child: TextFormField(
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: formField(
                        label: 'سعر الشراء',
                        child: TextFormField(
                          controller: _buyingController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: formField(
                        label: 'سعر البيع',
                        child: TextFormField(
                          controller: _sellingController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              border: OutlineInputBorder(), isDense: true),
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
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: formField(
                        label: 'نسبة المكسب %(تلقائي)',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            border:
                                Border.all(color: Colors.grey[300]!, width: 1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${(profitPercent ?? 0).toStringAsFixed(1)} %',
                            style: const TextStyle(
                                color: Colors.teal,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                formField(
                  label: 'الباركود',
                  child: TextFormField(
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                formField(
                  label: 'الكمية',
                  child: TextFormField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                formField(
                  label: 'الحد الأدنى للتنبيه',
                  child: TextFormField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                formField(
                  label: 'ملاحظات',
                  child: TextFormField(
                    maxLines: 2,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('قيد التطوير: تم الحفظ')),
                            );
                            Navigator.pop(context);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.green[700],
                          side: BorderSide(color: Colors.green[700]!),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.white,
                        ),
                        child: const Text('حفظ'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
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
