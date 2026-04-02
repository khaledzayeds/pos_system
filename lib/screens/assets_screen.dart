import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/assets_provider.dart';
import '../../models/asset.dart';
import 'finance/add_asset_screen.dart';

class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AssetsProvider>().init();
    });
  }

  void _confirmDelete(BuildContext context, Asset asset) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف "${asset.name}"؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لا')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AssetsProvider>().deleteAsset(asset.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('تم حذف الأصل'),
                  backgroundColor: Colors.red,
                ));
              }
            },
            child: const Text('نعم',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAssetDetails(BuildContext context, Asset asset) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.teal[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.business_center,
                color: Colors.teal[700], size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(asset.name,
                style: const TextStyle(fontSize: 16)),
          ),
        ]),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(),
              _detailRow('الفئة',
                  asset.category ?? '-', Icons.category),
              _detailRow('التكلفة الأصلية',
                  '${asset.cost.toStringAsFixed(2)} ج',
                  Icons.attach_money),
              _detailRow('العمر الافتراضي',
                  '${asset.usefulLifeMonths} شهر',
                  Icons.hourglass_bottom),
              _detailRow('تاريخ الشراء',
                  DateFormat('yyyy-MM-dd').format(asset.purchaseDate),
                  Icons.calendar_today),
              const Divider(),
              _detailRow('الإهلاك الشهري',
                  '${asset.monthlyDepreciation.toStringAsFixed(2)} ج',
                  Icons.trending_down,
                  color: Colors.teal),
              _detailRow('الإهلاك المتراكم',
                  '${asset.accumulatedDepreciation.toStringAsFixed(2)} ج',
                  Icons.show_chart,
                  color: Colors.orange),
              _detailRow('القيمة الدفترية الآن',
                  '${asset.bookValue.toStringAsFixed(2)} ج',
                  Icons.account_balance,
                  color: asset.isFullyDepreciated
                      ? Colors.red : Colors.green),
              if (asset.notes != null && asset.notes!.isNotEmpty) ...[
                const Divider(),
                _detailRow('ملاحظات',
                    asset.notes!, Icons.notes),
              ],
              const Divider(),

              // ─── شريط التقدم ───
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('نسبة الإهلاك',
                          style: TextStyle(fontSize: 12,
                              color: Colors.black54)),
                      Text(
                        '${((asset.accumulatedDepreciation / asset.cost) * 100).clamp(0, 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal[700]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (asset.accumulatedDepreciation /
                              asset.cost)
                          .clamp(0.0, 1.0),
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        asset.isFullyDepreciated
                            ? Colors.red : Colors.teal,
                      ),
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon,
      {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? Colors.grey[600]),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 13, color: Colors.black54)),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color ?? Colors.black87),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأصول الثابتة'),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const AddAssetScreen()),
        ),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة أصل'),
      ),
      body: Consumer<AssetsProvider>(
        builder: (context, provider, _) {
          final assets = provider.assets;

          return Column(
            children: [

              // ─── شريط الملخص ───
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal[700]!, Colors.teal[500]!],
                  ),
                ),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceAround,
                  children: [
                    _summaryItem('إجمالي التكلفة',
                        '${provider.totalCost.toStringAsFixed(2)} ج',
                        Icons.attach_money),
                    _summaryItem('القيمة الدفترية',
                        '${provider.totalBookValue.toStringAsFixed(2)} ج',
                        Icons.account_balance),
                    _summaryItem('إهلاك شهري',
                        '${provider.totalMonthlyDepreciation.toStringAsFixed(2)} ج',
                        Icons.trending_down),
                  ],
                ),
              ),

              // ─── قائمة الأصول ───
              Expanded(
                child: assets.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.business_center,
                                size: 80, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            const Text('لا توجد أصول مضافة',
                                style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey)),
                            const SizedBox(height: 8),
                            const Text(
                                'اضغط + لإضافة أصل ثابت جديد',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: assets.length,
                        itemBuilder: (ctx, i) {
                          final asset = assets[i];
                          final progress =
                              (asset.accumulatedDepreciation /
                                      asset.cost)
                                  .clamp(0.0, 1.0);

                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12)),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(12),
                              onTap: () =>
                                  _showAssetDetails(context, asset),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      CircleAvatar(
                                        backgroundColor:
                                            Colors.teal[50],
                                        radius: 22,
                                        child: Icon(
                                            Icons.business_center,
                                            color: Colors.teal[700],
                                            size: 22),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment
                                                  .start,
                                          children: [
                                            Text(asset.name,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold,
                                                    fontSize: 15)),
                                            Text(
                                              '${asset.category ?? 'بدون فئة'} • ${DateFormat('yyyy-MM-dd').format(asset.purchaseDate)}',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors
                                                      .grey[600]),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${asset.bookValue.toStringAsFixed(2)} ج',
                                            style: TextStyle(
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 15,
                                              color: asset
                                                      .isFullyDepreciated
                                                  ? Colors.red
                                                  : Colors.teal[700],
                                            ),
                                          ),
                                          Text('القيمة الدفترية',
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      Colors.grey[500])),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red,
                                            size: 20),
                                        onPressed: () =>
                                            _confirmDelete(
                                                context, asset),
                                      ),
                                    ]),
                                    const SizedBox(height: 10),

                                    // ─── شريط التقدم ───
                                    Row(children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child:
                                              LinearProgressIndicator(
                                            value: progress,
                                            backgroundColor:
                                                Colors.grey[200],
                                            valueColor:
                                                AlwaysStoppedAnimation<
                                                    Color>(
                                              asset.isFullyDepreciated
                                                  ? Colors.red
                                                  : Colors.teal,
                                            ),
                                            minHeight: 6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${(progress * 100).toStringAsFixed(0)}%',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey[600]),
                                      ),
                                    ]),
                                    const SizedBox(height: 6),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment
                                              .spaceBetween,
                                      children: [
                                        Text(
                                          'إهلاك شهري: ${asset.monthlyDepreciation.toStringAsFixed(2)} ج',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.teal[700],
                                              fontWeight:
                                                  FontWeight.bold),
                                        ),
                                        Text(
                                          asset.isFullyDepreciated
                                              ? '✅ مكتمل الإهلاك'
                                              : 'متبقي: ${asset.usefulLifeMonths - ((DateTime.now().year - asset.purchaseDate.year) * 12 + (DateTime.now().month - asset.purchaseDate.month)).clamp(0, asset.usefulLifeMonths)} شهر',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: asset
                                                      .isFullyDepreciated
                                                  ? Colors.red
                                                  : Colors.grey[600]),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
        Text(label,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}
