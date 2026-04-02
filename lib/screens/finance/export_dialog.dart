// lib/screens/finance/export_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../../providers/payments_provider.dart';
import '../../models/payment.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  DateTime? _from;
  DateTime? _to;
  String? _method;
  String? _type;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final payments = context.watch<PaymentsProvider>();
    final filtered = payments.filter(
      from: _from,
      to: _to,
      method: _method,
      type: _type,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('تصدير البيانات المالية'),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // === الفلاتر ===
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.filter_alt, color: Colors.teal.shade700),
                        const SizedBox(width: 8),
                        const Text(
                          'حدد الفترة والفلاتر',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // تواريخ
                    Row(
                      children: [
                        Expanded(
                          child: _buildDatePicker(
                            label: 'من',
                            date: _from,
                            onTap: () => _pickDate(context, isFrom: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDatePicker(
                            label: 'إلى',
                            date: _to,
                            onTap: () => _pickDate(context, isFrom: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // طريقة الدفع
                    _buildDropdown(
                      label: 'طريقة الدفع',
                      value: _method,
                      items: const [
                        DropdownMenuItem(value: null, child: Text('الكل')),
                        DropdownMenuItem(value: 'cash', child: Text('نقدي')),
                        DropdownMenuItem(value: 'bank', child: Text('بنك')),
                      ],
                      onChanged: (v) => setState(() => _method = v),
                    ),
                    const SizedBox(height: 16),

                    // النوع
                    _buildDropdown(
                      label: 'النوع',
                      value: _type,
                      items: const [
                        DropdownMenuItem(value: null, child: Text('الكل')),
                        DropdownMenuItem(value: 'receipt', child: Text('قبض')),
                        DropdownMenuItem(value: 'payment', child: Text('صرف')),
                      ],
                      onChanged: (v) => setState(() => _type = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // === معلومات السجلات ===
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.teal.shade200),
              ),
              child: Column(
                children: [
                  Text(
                    'عدد السجلات: ${filtered.length}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'الفترة: ${_formatDate(_from)} إلى ${_formatDate(_to)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // === أزرار التصدير (يمين وشمال) ===
            Row(
              children: [
                // زر Excel (يمين - أخضر)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading || filtered.isEmpty
                        ? null
                        : () => _exportExcel(payments, filtered),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      disabledBackgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Icon(Icons.table_chart),
                    label: const Text(
                      'Excel',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // زر PDF (شمال - أحمر)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading || filtered.isEmpty
                        ? null
                        : () => _exportPdf(payments, filtered),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      disabledBackgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf),
                    label: const Text(
                      'PDF',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // === زر مسح الفلاتر ===
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _from = null;
                _to = null;
                _method = null;
                _type = null;
              }),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Colors.grey),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.clear, color: Colors.grey),
              label: const Text(
                'مسح الفلاتر',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // === تصدير Excel ===
  void _exportExcel(PaymentsProvider payments, List paymentsList) async {
    try {
      setState(() => _isLoading = true);

      final excel = Excel.createExcel();
      final sheet = excel['Sheet1'];

      // الرؤوس
      sheet.appendRow([
        TextCellValue('التاريخ'),
        TextCellValue('الوقت'),
        TextCellValue('النوع'),
        TextCellValue('طريقة الدفع'),
        TextCellValue('المبلغ'),
        TextCellValue('الملاحظات'),
      ]);

      // البيانات
      for (final p in paymentsList) {
        sheet.appendRow([
          TextCellValue(DateFormat('yyyy-MM-dd').format(p.date)),
          TextCellValue(DateFormat('HH:mm').format(p.date)),
          TextCellValue(p.type == Payment.typeReceipt ? 'قبض' : 'صرف'),
          TextCellValue(p.method == 'cash' ? 'نقدي' : 'بنك'),
          TextCellValue(p.amount.toStringAsFixed(2)),
          TextCellValue(p.note ?? ''),
        ]);
      }

      // الإجمالي
      final totals = payments.totalsForPeriod(
        from: _from,
        to: _to,
        method: _method,
      );

      sheet.appendRow([]);
      sheet.appendRow([
        TextCellValue('الإجمالي'),
        TextCellValue(''),
        TextCellValue('قبض: ${totals['in']?.toStringAsFixed(2)}'),
        TextCellValue('صرف: ${totals['out']?.toStringAsFixed(2)}'),
        TextCellValue('صافي: ${totals['net']?.toStringAsFixed(2)}'),
        TextCellValue(''),
      ]);

      // الحفظ
      final dir = await getApplicationDocumentsDirectory();
      final filename =
          'تقرير_مالي_${DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now())}.xlsx';
      final file = File('${dir.path}/$filename');

      final fileBytes = excel.encode();
      await file.writeAsBytes(fileBytes!);

      _showSuccess('✓ تم حفظ الملف: $filename');
    } catch (e) {
      _showError('❌ خطأ: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // === تصدير PDF ===
  void _exportPdf(PaymentsProvider payments, List paymentsList) async {
  try {
    setState(() => _isLoading = true);

    final totals = payments.totalsForPeriod(
      from: _from,
      to: _to,
      method: _method,
    );

    // تحميل الخط العربي
    final arabicFont = await PdfGoogleFonts.cairoRegular();

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        textDirection: pw.TextDirection.rtl,
        header: (context) => pw.Container(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(width: 2, color: PdfColors.teal),
            ),
          ),
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Column(
            children: [
              pw.Text(
                'تقرير المالية',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.teal,
                  font: arabicFont,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'الفترة: ${_formatDate(_from)} إلى ${_formatDate(_to)}',
                style: pw.TextStyle(
                  fontSize: 11,
                  font: arabicFont,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(width: 1, color: PdfColors.grey),
            ),
          ),
          child: pw.Text(
            'تم التقرير: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
            style: pw.TextStyle(
              fontSize: 10,
              font: arabicFont,
            ),
          ),
        ),
        build: (context) => [
          // جدول البيانات
          pw.Table(
            border: pw.TableBorder.all(
              color: PdfColors.grey400,
              width: 1,
            ),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.5),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(1),
              3: const pw.FlexColumnWidth(1.5),
            },
            children: [
              // الرؤوس
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColors.teal100,
                ),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(
                      'التاريخ',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(
                      'النوع',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(
                      'الطريقة',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(
                      'المبلغ',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                ],
              ),
              // البيانات
              ...paymentsList.map((p) {
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        DateFormat('yyyy-MM-dd HH:mm').format(p.date),
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        p.type == Payment.typeReceipt ? 'قبض ⬇' : 'صرف ⬆',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textDirection: pw.TextDirection.rtl,
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        p.method == 'cash' ? 'نقدي' : 'بنك',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textDirection: pw.TextDirection.rtl,
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        p.amount.toStringAsFixed(2),
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 20),
          // الإجماليات
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.teal50,
              border: pw.Border.all(color: PdfColors.teal),
              borderRadius: const pw.BorderRadius.all(
                pw.Radius.circular(8),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'إجمالي القبض:',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.Text(
                      '${totals['in']?.toStringAsFixed(2) ?? '0'} ج',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFont,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'إجمالي الصرف:',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.Text(
                      '${totals['out']?.toStringAsFixed(2) ?? '0'} ج',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFont,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'الصافي:',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 13,
                        font: arabicFont,
                      ),
                      textDirection: pw.TextDirection.rtl,
                    ),
                    pw.Text(
                      '${totals['net']?.toStringAsFixed(2) ?? '0'} ج',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 13,
                        font: arabicFont,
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

    // حفظ مباشر
    final dir = await getApplicationDocumentsDirectory();
    final filename =
        'تقرير_مالي_${DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now())}.pdf';
    final file = File('${dir.path}/$filename');

    await file.writeAsBytes(await pdf.save());

    _showSuccess('✓ تم حفظ الملف: $filename');
  } catch (e) {
    _showError('❌ خطأ: $e');
  } finally {
    setState(() => _isLoading = false);
  }
}


  // === Widgets المساعدة ===
  Widget _buildDatePicker({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final text = date == null ? 'اختر' : _formatDate(date);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.grey),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String?>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      items: items,
      onChanged: onChanged,
      isExpanded: true,
    );
  }

  Future<void> _pickDate(BuildContext context, {required bool isFrom}) async {
    final now = DateTime.now();
    final initial = isFrom ? (_from ?? now) : (_to ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _from = picked;
        } else {
          _to = picked;
        }
      });
    }
  }

  String _formatDate(DateTime? date) =>
      date == null ? 'بدء' : DateFormat('yyyy-MM-dd').format(date);

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
