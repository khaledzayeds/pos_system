// lib/screens/export_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import '../../providers/invoices_provider.dart';
import '../../providers/products_provider.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({Key? key}) : super(key: key);

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _isExporting = false;
  String? _exportMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تصدير التقارير'),
        backgroundColor: Colors.blueGrey,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'اختر التقرير المراد تصديره',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            if (_exportMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _exportMessage!.contains('بنجاح')
                      ? Colors.green.withOpacity(0.2)
                      : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _exportMessage!,
                  style: TextStyle(
                    color: _exportMessage!.contains('بنجاح')
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
              ),
            const SizedBox(height: 20),
            _buildExportButton(
              title: 'تقرير المبيعات',
              icon: Icons.point_of_sale,
              color: Colors.green,
              onPressed: _exportSalesReport,
            ),
            const SizedBox(height: 12),
            _buildExportButton(
              title: 'تقرير المشتريات',
              icon: Icons.shopping_cart,
              color: Colors.blue,
              onPressed: _exportPurchasesReport,
            ),
            const SizedBox(height: 12),
            _buildExportButton(
              title: 'تقرير المخزون',
              icon: Icons.inventory,
              color: Colors.orange,
              onPressed: _exportInventoryReport,
            ),
            const SizedBox(height: 12),
            _buildExportButton(
              title: 'الأرباح والخسائر',
              icon: Icons.trending_up,
              color: Colors.purple,
              onPressed: _exportProfitReport,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: _isExporting ? null : onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              colors: [color.withOpacity(0.8), color.withOpacity(0.5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تصدير إلى Excel',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isExporting)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                    strokeWidth: 2,
                  ),
                )
              else
                const Icon(Icons.download, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportSalesReport() async {
    setState(() {
      _isExporting = true;
      _exportMessage = null;
    });

    try {
      final invoicesProvider = context.read<InvoicesProvider>();
      final salesInvoices = invoicesProvider.invoices
          .where((inv) => !inv.type.startsWith('مشتريات'))
          .toList();

      final excel = Excel.createExcel();
      final sheet = excel['تقرير_المبيعات'];

      sheet.insertRowIterables([
        TextCellValue('رقم الفاتورة'),
        TextCellValue('العميل'),
        TextCellValue('التاريخ'),
        TextCellValue('النوع'),
        TextCellValue('الإجمالي'),
      ], 0);

      int rowIndex = 1;
      for (var invoice in salesInvoices) {
        sheet.insertRowIterables([
          TextCellValue(invoice.invoiceNo.toString()),
          TextCellValue(invoice.customerName ?? ''),
          TextCellValue(
              '${invoice.date.day}/${invoice.date.month}/${invoice.date.year}'),
          TextCellValue(invoice.type),
          DoubleCellValue(invoice.total),
        ], rowIndex);
        rowIndex++;
      }

      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'تقرير_المبيعات_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      setState(() {
        _exportMessage = 'تم التصدير بنجاح: $fileName';
      });
    } catch (e) {
      setState(() {
        _exportMessage = 'خطأ: $e';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<void> _exportPurchasesReport() async {
    setState(() {
      _isExporting = true;
      _exportMessage = null;
    });

    try {
      final invoicesProvider = context.read<InvoicesProvider>();
      final purchasesInvoices = invoicesProvider.invoices
          .where((inv) => inv.type.startsWith('مشتريات'))
          .toList();

      final excel = Excel.createExcel();
      final sheet = excel['تقرير_المشتريات'];

      sheet.insertRowIterables([
        TextCellValue('رقم الفاتورة'),
        TextCellValue('المورد'),
        TextCellValue('التاريخ'),
        TextCellValue('النوع'),
        TextCellValue('الإجمالي'),
      ], 0);

      int rowIndex = 1;
      for (var invoice in purchasesInvoices) {
        sheet.insertRowIterables([
          TextCellValue(invoice.invoiceNo.toString()),
          TextCellValue(invoice.customerName ?? ''),
          TextCellValue(
              '${invoice.date.day}/${invoice.date.month}/${invoice.date.year}'),
          TextCellValue(invoice.type),
          DoubleCellValue(invoice.total),
        ], rowIndex);
        rowIndex++;
      }

      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'تقرير_المشتريات_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      setState(() {
        _exportMessage = 'تم التصدير بنجاح: $fileName';
      });
    } catch (e) {
      setState(() {
        _exportMessage = 'خطأ: $e';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<void> _exportInventoryReport() async {
    setState(() {
      _isExporting = true;
      _exportMessage = null;
    });

    try {
      final productsProvider = context.read<ProductsProvider>();
      final products = productsProvider.products;

      final excel = Excel.createExcel();
      final sheet = excel['تقرير_المخزون'];

      sheet.insertRowIterables([
        TextCellValue('المنتج'),
        TextCellValue('الكمية'),
        TextCellValue('سعر الوحدة'),
        TextCellValue('القيمة الكلية'),
        TextCellValue('الحالة'),
      ], 0);

      int rowIndex = 1;
      for (var product in products) {
        final total = product.quantity * product.salePrice;
        sheet.insertRowIterables([
          TextCellValue(product.name),
          IntCellValue(product.quantity),
          DoubleCellValue(product.salePrice),
          DoubleCellValue(total),
          TextCellValue(product.isLowStock ? 'منخفض' : 'متوفر'),
        ], rowIndex);
        rowIndex++;
      }

      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'تقرير_المخزون_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      setState(() {
        _exportMessage = 'تم التصدير بنجاح: $fileName';
      });
    } catch (e) {
      setState(() {
        _exportMessage = 'خطأ: $e';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<void> _exportProfitReport() async {
    setState(() {
      _isExporting = true;
      _exportMessage = null;
    });

    try {
      final invoicesProvider = context.read<InvoicesProvider>();
      final salesInvoices = invoicesProvider.invoices
          .where((inv) => !inv.type.startsWith('مشتريات'))
          .toList();
      final purchasesInvoices = invoicesProvider.invoices
          .where((inv) => inv.type.startsWith('مشتريات'))
          .toList();

      final totalSales =
          salesInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
      final totalPurchases =
          purchasesInvoices.fold<double>(0, (sum, inv) => sum + inv.total);
      final netProfit = totalSales - totalPurchases;

      final excel = Excel.createExcel();
      final sheet = excel['الأرباح_والخسائر'];

      sheet.insertRowIterables([
        TextCellValue('الأرباح والخسائر'),
      ], 0);

      sheet.insertRowIterables([
        TextCellValue(''),
      ], 1);

      sheet.insertRowIterables([
        TextCellValue('إجمالي المبيعات'),
        DoubleCellValue(totalSales),
      ], 2);

      sheet.insertRowIterables([
        TextCellValue('إجمالي المشتريات'),
        DoubleCellValue(totalPurchases),
      ], 3);

      sheet.insertRowIterables([
        TextCellValue('صافي الربح'),
        DoubleCellValue(netProfit),
      ], 4);

      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'تقرير_الأرباح_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(excel.encode()!);

      setState(() {
        _exportMessage = 'تم التصدير بنجاح: $fileName';
      });
    } catch (e) {
      setState(() {
        _exportMessage = 'خطأ: $e';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }
}
