// lib/services/pdf_service.dart
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart' as intl;

import '../models/invoice.dart';
import '../models/invoice_item.dart';

class PdfService {
  
  static Future<void> printInvoice(Invoice invoice, List<InvoiceItem> items) async {
    try {
      // تحميل الخط العربي
      final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
      final arabicFont = pw.Font.ttf(fontData);

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // 1. رأس الفاتورة
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'فاتورة بيع',
                        style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          font: arabicFont,
                          color: PdfColors.green700,
                        ),
                        textDirection: pw.TextDirection.rtl,
                      ),
                      pw.SizedBox(height: 8),
                      pw.Container(
                        width: 120,
                        height: 3,
                        color: PdfColors.green700,
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // 2. بيانات الفاتورة
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.green700, width: 1.5),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'رقم الفاتورة: ${invoice.invoiceNo}',
                            style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                              font: arabicFont,
                            ),
                            textDirection: pw.TextDirection.rtl,
                          ),
                          pw.Text(
                            'التاريخ: ${intl.DateFormat('yyyy-MM-dd').format(invoice.date)}',
                            style: pw.TextStyle(fontSize: 12, font: arabicFont),
                            textDirection: pw.TextDirection.rtl,
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'العميل: ${invoice.customerName ?? 'عميل نقدي'}',
                        style: pw.TextStyle(fontSize: 12, font: arabicFont),
                        textDirection: pw.TextDirection.rtl,
                      ),
                      pw.Text(
                        'نوع الفاتورة: ${invoice.type}',
                        style: pw.TextStyle(fontSize: 12, font: arabicFont),
                        textDirection: pw.TextDirection.rtl,
                      ),
                      if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
                        pw.SizedBox(height: 5),
                        pw.Text(
                          'ملاحظات: ${invoice.notes}',
                          style: pw.TextStyle(
                            fontSize: 11,
                            font: arabicFont,
                            color: PdfColors.grey700,
                          ),
                          textDirection: pw.TextDirection.rtl,
                        ),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // 3. جدول المنتجات (بدون خلفيات ملونة، ترتيب من اليمين لليسار)
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(1.5),  // الإجمالي
                    1: const pw.FlexColumnWidth(1.2),  // السعر
                    2: const pw.FlexColumnWidth(1),    // الكمية
                    3: const pw.FlexColumnWidth(3),    // المنتج
                  },
                  children: [
                    // رأس الجدول (بدون خلفية خضراء)
                    pw.TableRow(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey700, width: 1),
                      ),
                      children: [
                        _buildTableHeader('الإجمالي', arabicFont, align: pw.TextAlign.center),
                        _buildTableHeader('السعر', arabicFont, align: pw.TextAlign.center),
                        _buildTableHeader('الكمية', arabicFont, align: pw.TextAlign.center),
                        _buildTableHeader('المنتج', arabicFont, align: pw.TextAlign.right),
                      ],
                    ),
                    // بيانات المنتجات
                    ...items.map((item) {
                      return pw.TableRow(
                        children: [
                          _buildTableCell(
                            item.amount.toStringAsFixed(2),
                            arabicFont,
                            align: pw.TextAlign.center,
                          ),
                          _buildTableCell(
                            item.price.toStringAsFixed(2),
                            arabicFont,
                            align: pw.TextAlign.center,
                          ),
                          _buildTableCell(
                            '${item.quantity.toInt()}',
                            arabicFont,
                            align: pw.TextAlign.center,
                          ),
                          _buildTableCell(
                            item.productName ?? 'غير معروف',
                            arabicFont,
                            align: pw.TextAlign.right,
                          ),
                        ],
                      );
                    }).toList(),
                  ],
                ),
                pw.SizedBox(height: 20),

                // 4. الإجمالي النهائي (بدون خلفية خضراء)
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.green700, width: 1.5),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'الإجمالي النهائي:',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          font: arabicFont,
                        ),
                        textDirection: pw.TextDirection.rtl,
                      ),
                      pw.Text(
                        '${invoice.total.toStringAsFixed(2)} ج',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          font: arabicFont,
                          color: PdfColors.green800,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.Spacer(),
                pw.Divider(color: PdfColors.grey400),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text(
                    'شكراً لتعاملكم معنا',
                    style: pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.grey700,
                      font: arabicFont,
                    ),
                    textDirection: pw.TextDirection.rtl,
                  ),
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'فاتورة-${invoice.invoiceNo}.pdf',
      );
    } catch (e) {
      print('❌ خطأ في الطباعة: $e');
    }
  }

  // دالة مساعدة لرأس الجدول (بدون خلفية)
  static pw.Widget _buildTableHeader(
    String text,
    pw.Font font, {
    pw.TextAlign align = pw.TextAlign.right,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          font: font,
        ),
        textAlign: align,
        textDirection: pw.TextDirection.rtl,
      ),
    );
  }

  // دالة مساعدة لخلايا الجدول
  static pw.Widget _buildTableCell(
    String text,
    pw.Font font, {
    pw.TextAlign align = pw.TextAlign.right,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 10, font: font),
        textAlign: align,
        textDirection: pw.TextDirection.rtl,
      ),
    );
  }
}
