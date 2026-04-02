import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/invoice.dart';
import '../models/payment.dart';

class ReceiptItem {
  final String name;
  final String? description;
  final int quantity;
  final double price;
  final double total;

  ReceiptItem({
    required this.name,
    this.description,
    required this.quantity,
    required this.price,
    required this.total,
  });
}

class _FontBundle {
  final pw.Font boldFont;
  final pw.Font blackFont;
  _FontBundle({required this.boldFont, required this.blackFont});
}

class _LogoCache {
  final String path;
  final Uint8List bytes;
  _LogoCache({required this.path, required this.bytes});
}

class ReceiptPrinterService {
  static const double _paperWidth = 80 * PdfPageFormat.mm;
  static const double _pageMargin = 6 * PdfPageFormat.mm;

  static _FontBundle? _cachedFonts;
  static _LogoCache?  _cachedLogo;

  // ══════════════════════════════════════════════════════════════
  // تنظيف قائمة الطباعة تلقائياً بعد كل طباعة
  // ══════════════════════════════════════════════════════════════
  static Future<void> _clearPrinterQueue(String printerName) async {
    // ننتظر 8 ثوانٍ عشان الطباعة تخلص أولاً
    await Future.delayed(const Duration(seconds: 8));
    try {
      // ── الطريقة 1: WMI — الأكثر موثوقية وبدون Admin ──
      await Process.run(
        'powershell',
        [
          '-NonInteractive',
          '-Command',
          'Get-WmiObject -Class Win32_PrintJob | Remove-WmiObject',
        ],
        runInShell: true,
      );
    } catch (_) {}

    // ── الطريقة 2: كـ Backup — وقف الـ Spooler ومسح الملفات ──
    try {
      await Process.run(
        'cmd',
        [
          '/c',
          'net stop spooler > nul 2>&1 & '
          'del /Q /F "%WINDIR%\\System32\\spool\\PRINTERS\\*.SPL" > nul 2>&1 & '
          'del /Q /F "%WINDIR%\\System32\\spool\\PRINTERS\\*.SHD" > nul 2>&1 & '
          'net start spooler > nul 2>&1',
        ],
        runInShell: true,
      );
    } catch (_) {}
  }

  // ══════════════════════════════════════════════════════════════
  // تنظيف عام فوري (للاستدعاء اليدوي لو احتجت)
  // ══════════════════════════════════════════════════════════════
  static Future<void> clearAllQueues() async {
    try {
      await Process.run(
        'powershell',
        [
          '-NonInteractive',
          '-Command',
          'Get-Printer | ForEach-Object { Get-PrintJob -PrinterName \$_.Name | Remove-PrintJob }',
        ],
        runInShell: true,
      );
    } catch (_) {}
  }

  static Future<_FontBundle> _loadFontsSafe() async {
    if (_cachedFonts != null) return _cachedFonts!;

    ByteData? boldData;
    ByteData? blackData;

    try { boldData  = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');  } catch (_) {}
    try { blackData = await rootBundle.load('assets/fonts/Cairo-Black.ttf'); } catch (_) {}

    if (boldData == null || blackData == null) {
      throw Exception('تأكد من وجود Cairo-Bold.ttf و Cairo-Black.ttf في مجلد assets/fonts/');
    }

    _cachedFonts = _FontBundle(
      boldFont:  pw.Font.ttf(boldData),
      blackFont: pw.Font.ttf(blackData),
    );
    return _cachedFonts!;
  }

  static Future<Uint8List?> _loadLogo(String? logoPath) async {
    if (logoPath == null || logoPath.trim().isEmpty) return null;
    if (_cachedLogo != null && _cachedLogo!.path == logoPath) return _cachedLogo!.bytes;
    try {
      final file = File(logoPath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      _cachedLogo = _LogoCache(path: logoPath, bytes: bytes);
      return bytes;
    } catch (_) { return null; }
  }

  static Future<Uint8List> _resizeLogo(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 120, targetHeight: 120);
    final frame = await codec.getNextFrame();
    final pngBytes = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return pngBytes!.buffer.asUint8List();
  }

  static String _money(num value) => value.toStringAsFixed(2);

  static pw.Widget _cellText(
    String text, {
    required pw.Font font,
    double size = 8.5,
    pw.TextAlign align = pw.TextAlign.center,
  }) {
    return pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(font: font, fontSize: size, color: PdfColors.black),
    );
  }

  static pw.Widget _buildItemNameCell({
    required ReceiptItem item,
    required pw.Font font,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(3, 3, 3, 3),
      child: pw.Container(
        alignment: pw.Alignment.centerRight,
        child: pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisAlignment:  pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                item.name.trim(),
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(font: font, fontSize: 8.5, color: PdfColors.black),
              ),
              if ((item.description ?? '').trim().isNotEmpty) ...[
                pw.SizedBox(height: 1),
                pw.Text(
                  item.description!.trim(),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(font: font, fontSize: 7.5, color: PdfColors.black),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _paymentLabel(String? method) {
    switch (method) {
      case 'cash':     return 'نقدي';
      case 'credit':   return 'بطاقة ائتمانية';
      case 'deferred': return 'آجل';
      default:         return method ?? 'نقدي';
    }
  }

  static pw.Widget _voucherRow(
    String label,
    String value, {
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        _cellText(value, font: fontBold,  size: 9, align: pw.TextAlign.left),
        _cellText(label, font: fontBlack, size: 9, align: pw.TextAlign.right),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // طباعة الفاتورة
  // ══════════════════════════════════════════════════════════════
  static Future<void> printProfessionalReceipt({
    required String printerName,
    required String storeName,
    required String phone,
    required String address,
    required String invoiceNumber,
    required String date,
    required String customerName,
    required String cashierName,
    required List<ReceiptItem> items,
    required double totalAmount,
    required double discount,
    required double netAmount,
    String? logoPath,
    String? paymentMethod,
    double? paidAmount,
    double? changeAmount,
    String? notes,
  }) async {
    final fonts     = await _loadFontsSafe();
    final rawLogo   = await _loadLogo(logoPath);
    final logoBytes = rawLogo != null ? await _resizeLogo(rawLogo) : null;
    final fontBlack = fonts.blackFont;
    final fontBold  = fonts.boldFont;
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_paperWidth, double.infinity, marginAll: _pageMargin),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _cellText(storeName.isEmpty ? 'اسم المحل' : storeName,
                            font: fontBlack, size: 13, align: pw.TextAlign.right),
                        pw.SizedBox(height: 4),
                        _cellText('رقم الفاتورة: $invoiceNumber', font: fontBlack, size: 9, align: pw.TextAlign.right),
                        pw.SizedBox(height: 1.5),
                        _cellText('التاريخ: $date',               font: fontBlack, size: 9, align: pw.TextAlign.right),
                        pw.SizedBox(height: 1.5),
                        _cellText('المستخدم: $cashierName',        font: fontBlack, size: 9, align: pw.TextAlign.right),
                        pw.SizedBox(height: 1.5),
                        _cellText('العميل: $customerName',         font: fontBlack, size: 9, align: pw.TextAlign.right),
                      ],
                    ),
                  ),
                  if (logoBytes != null) ...[
                    pw.SizedBox(width: 6),
                    pw.Container(
                      width: 55, height: 55,
                      child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
                    ),
                  ],
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 3),
              pw.Table(
                border: pw.TableBorder.all(width: 0.45, color: PdfColors.black),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.60),
                  1: const pw.FlexColumnWidth(1.30),
                  2: const pw.FlexColumnWidth(1.30),
                  3: const pw.FlexColumnWidth(3.80),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('الإجمالي', font: fontBlack, size: 8)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('السعر',    font: fontBlack, size: 8)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('الكمية',   font: fontBlack, size: 8)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('اسم الصنف',font: fontBlack, size: 8)),
                    ],
                  ),
                  ...items.map((item) => pw.TableRow(
                    verticalAlignment: pw.TableCellVerticalAlignment.middle,
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText(_money(item.total),    font: fontBold, size: 8.5)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText(_money(item.price),    font: fontBold, size: 8.5)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText(item.quantity.toString(), font: fontBold, size: 8.5)),
                      _buildItemNameCell(item: item, font: fontBold),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _cellText('قيمة الفاتورة:', font: fontBlack, size: 10, align: pw.TextAlign.right),
                  _cellText(_money(totalAmount), font: fontBlack, size: 10, align: pw.TextAlign.left),
                ],
              ),
              if (discount > 0) ...[
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText('خصم:', font: fontBlack, size: 10, align: pw.TextAlign.right),
                    _cellText(_money(discount), font: fontBlack, size: 10, align: pw.TextAlign.left),
                  ],
                ),
              ],
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _cellText('الإجمالي:', font: fontBlack, size: 12.5, align: pw.TextAlign.right),
                  _cellText(_money(netAmount), font: fontBlack, size: 12.5, align: pw.TextAlign.left),
                ],
              ),
              if (paymentMethod != null) ...[
                pw.SizedBox(height: 3),
                pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText('طريقة الدفع:', font: fontBlack, size: 9.5, align: pw.TextAlign.right),
                    _cellText(_paymentLabel(paymentMethod), font: fontBlack, size: 9.5, align: pw.TextAlign.left),
                  ],
                ),
                if (paidAmount != null && paidAmount > 0) ...[
                  pw.SizedBox(height: 2),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _cellText('المدفوع:', font: fontBlack, size: 9.5, align: pw.TextAlign.right),
                      _cellText(_money(paidAmount), font: fontBlack, size: 9.5, align: pw.TextAlign.left),
                    ],
                  ),
                ],
                if (changeAmount != null && changeAmount >= 0) ...[
                  pw.SizedBox(height: 2),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _cellText('الباقي:', font: fontBlack, size: 11, align: pw.TextAlign.right),
                      _cellText(_money(changeAmount), font: fontBlack, size: 11, align: pw.TextAlign.left),
                    ],
                  ),
                ],
              ],
              pw.SizedBox(height: 5),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 4),
              if (phone.trim().isNotEmpty)
                _cellText('تليفون رقم $phone', font: fontBlack, size: 8.5, align: pw.TextAlign.center),
              if (address.trim().isNotEmpty) ...[
                pw.SizedBox(height: 1.5),
                _cellText('عنوان: $address', font: fontBlack, size: 8.5, align: pw.TextAlign.center),
              ],
              pw.SizedBox(height: 3),
              if ((notes ?? '').trim().isNotEmpty)
                ...notes!.trim().split('\n').map((line) =>
                  _cellText(line, font: fontBold, size: 7.5, align: pw.TextAlign.center)),
            ],
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    await Printing.directPrintPdf(
      printer: Printer(url: printerName),
      onLayout: (_) async => pdfBytes,
    );
    // ✅ تنظيف قائمة الطباعة تلقائياً بعد الانتهاء
    unawaited(_clearPrinterQueue(printerName));
  }

  // ══════════════════════════════════════════════════════════════
  // طباعة كشف حساب عميل / مورد (مختصر)
  // ══════════════════════════════════════════════════════════════
  static Future<void> printCustomerStatementReceipt({
    required String printerName,
    required String storeName,
    required String customerName,
    required String customerPhone,
    required double balance,
    required String date,
    required List<Invoice> invoices,
    required List<Payment> payments,
    String? logoPath,
    bool isSupplier = false,
  }) async {
    final fonts     = await _loadFontsSafe();
    final rawLogo   = await _loadLogo(logoPath);
    final logoBytes = rawLogo != null ? await _resizeLogo(rawLogo) : null;
    final fontBlack = fonts.blackFont;
    final fontBold  = fonts.boldFont;
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_paperWidth, double.infinity, marginAll: _pageMargin),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logoBytes != null) ...[
                    pw.Container(
                      width: 55, height: 55,
                      child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
                    ),
                    pw.SizedBox(width: 6),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        _cellText(storeName.isEmpty ? 'اسم المحل' : storeName,
                            font: fontBlack, size: 13, align: pw.TextAlign.right),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.grey300,
                            borderRadius: pw.BorderRadius.all(pw.Radius.circular(3)),
                          ),
                          child: _cellText('كشف حساب', font: fontBlack, size: 9, align: pw.TextAlign.right),
                        ),
                        pw.SizedBox(height: 4),
                        _cellText('تاريخ الطباعة: $date',  font: fontBlack, size: 9, align: pw.TextAlign.right),
                        pw.SizedBox(height: 1.5),
                        _cellText('العميل: $customerName',  font: fontBlack, size: 9, align: pw.TextAlign.right),
                        if (customerPhone.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 1.5),
                          _cellText('التليفون: $customerPhone', font: fontBlack, size: 9, align: pw.TextAlign.right),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText(
                      isSupplier
                          ? (balance > 0 ? 'له (دائن):' : 'عليه (مدين):')
                          : (balance < 0 ? 'له (دائن):' : 'عليه (مدين):'),
                      font: fontBlack, size: 11),
                    _cellText(_money(balance.abs()), font: fontBlack, size: 11),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),
              if (invoices.isNotEmpty) ...[
                _cellText('آخر الفواتير:', font: fontBlack, size: 10, align: pw.TextAlign.right),
                pw.SizedBox(height: 2),
                pw.Table(
                  border: pw.TableBorder.all(width: 0.45, color: PdfColors.black),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(2),
                    2: const pw.FlexColumnWidth(3),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('المبلغ', font: fontBlack, size: 8)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('النوع',  font: fontBlack, size: 8)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('التاريخ',font: fontBlack, size: 8)),
                      ],
                    ),
                    ...invoices.take(5).map((inv) {
                      final invDate   = DateFormat('yyyy-MM-dd').format(inv.date);
                      final typeLabel = inv.type == 'مرتجع'
                          ? 'مرتجع'
                          : inv.type.startsWith('شراء')
                              ? inv.type.replaceAll('شراء-', '')
                              : 'مبيعات';
                      return pw.TableRow(children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3),
                            child: _cellText(inv.type.contains('مرتجع')
                                ? '- ${_money(inv.total)}'
                                : '+ ${_money(inv.total)}',
                                font: fontBold, size: 8.5)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3),
                            child: _cellText(typeLabel, font: fontBold, size: 8.5)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3),
                            child: _cellText(invDate,   font: fontBold, size: 8.5)),
                      ]);
                    }),
                  ],
                ),
                pw.SizedBox(height: 6),
              ],
              if (payments.isNotEmpty) ...[
                _cellText('آخر الدفعات:', font: fontBlack, size: 10, align: pw.TextAlign.right),
                pw.SizedBox(height: 2),
                pw.Table(
                  border: pw.TableBorder.all(width: 0.45, color: PdfColors.black),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(3),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('المبلغ', font: fontBlack, size: 8)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('التاريخ',font: fontBlack, size: 8)),
                      ],
                    ),
                    ...payments.take(5).map((pay) {
                      final payDate = DateFormat('yyyy-MM-dd').format(pay.date);
                      return pw.TableRow(children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3),
                            child: _cellText(_money(pay.amount), font: fontBold, size: 8.5)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3),
                            child: _cellText(payDate, font: fontBold, size: 8.5)),
                      ]);
                    }),
                  ],
                ),
              ],
              pw.SizedBox(height: 12),
            ],
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    await Printing.directPrintPdf(
      printer: Printer(url: printerName),
      onLayout: (_) async => pdfBytes,
    );
    // ✅ تنظيف قائمة الطباعة تلقائياً بعد الانتهاء
    unawaited(_clearPrinterQueue(printerName));
  }

  // ══════════════════════════════════════════════════════════════
  // طباعة كشف حساب مفصل
  // ══════════════════════════════════════════════════════════════
  static Future<void> printCustomerStatementDetailed({
    required String printerName,
    required String storeName,
    required String customerName,
    required String customerPhone,
    required double balance,
    required String date,
    required List<Map<String, dynamic>> detailedInvoices,
    String? logoPath,
    List<Payment>? payments,
    double? openingBalance,
    String? fromDate,
    String? toDate,
    bool isSupplier = false,
  }) async {
    final fonts     = await _loadFontsSafe();
    final rawLogo   = await _loadLogo(logoPath);
    final logoBytes = rawLogo != null ? await _resizeLogo(rawLogo) : null;
    final fontBlack = fonts.blackFont;
    final fontBold  = fonts.boldFont;
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_paperWidth, double.infinity, marginAll: _pageMargin),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logoBytes != null) ...[
                    pw.Container(
                      width: 55, height: 55,
                      child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
                    ),
                    pw.SizedBox(width: 6),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        _cellText(storeName.isEmpty ? 'اسم المحل' : storeName,
                            font: fontBlack, size: 13, align: pw.TextAlign.right),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.grey300,
                            borderRadius: pw.BorderRadius.all(pw.Radius.circular(3)),
                          ),
                          child: _cellText('كشف حساب مفصل', font: fontBlack, size: 9, align: pw.TextAlign.right),
                        ),
                        pw.SizedBox(height: 4),
                        _cellText('تاريخ الطباعة: $date',  font: fontBlack, size: 9, align: pw.TextAlign.right),
                        pw.SizedBox(height: 1.5),
                        _cellText('العميل: $customerName',  font: fontBlack, size: 9, align: pw.TextAlign.right),
                        if (customerPhone.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 1.5),
                          _cellText('التليفون: $customerPhone', font: fontBlack, size: 9, align: pw.TextAlign.right),
                        ],
                        if (fromDate != null && toDate != null) ...[
                          pw.SizedBox(height: 1.5),
                          _cellText('الفترة: $fromDate → $toDate', font: fontBlack, size: 8.5, align: pw.TextAlign.right),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black, width: 1)),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText(
                      isSupplier
                          ? (balance > 0 ? 'له (دائن):' : 'عليه (مدين):')
                          : (balance < 0 ? 'له (دائن):' : 'عليه (مدين):'),
                      font: fontBlack, size: 11),
                    _cellText(_money(balance.abs()), font: fontBlack, size: 11),
                  ],
                ),
              ),
              if (openingBalance != null) ...[
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText(_money(openingBalance.abs()), font: fontBold, size: 9),
                    _cellText('رصيد افتتاحي:', font: fontBlack, size: 9, align: pw.TextAlign.right),
                  ],
                ),
              ],
              pw.SizedBox(height: 8),
              ...detailedInvoices.map((entry) {
                final inv   = entry['invoice'] as Invoice;
                final items = entry['items']   as List;
                return pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _cellText(_money(inv.total), font: fontBlack, size: 9),
                          _cellText(
                            'فاتورة #${inv.invoiceNo}  '
                            '(${inv.type.replaceAll('شراء-', '')})  '
                            '${DateFormat('yyyy-MM-dd').format(inv.date)}',
                            font: fontBlack, size: 9, align: pw.TextAlign.right,
                          ),
                        ],
                      ),
                    ),
                    pw.Table(
                      border: pw.TableBorder.all(width: 0.45, color: PdfColors.grey600),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(1.60),
                        1: const pw.FlexColumnWidth(1.30),
                        2: const pw.FlexColumnWidth(1.30),
                        3: const pw.FlexColumnWidth(3.80),
                      },
                      children: [
                        pw.TableRow(
                          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                          children: [
                            pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('الإجمالي', font: fontBlack, size: 7.5)),
                            pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('السعر',    font: fontBlack, size: 7.5)),
                            pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('الكمية',   font: fontBlack, size: 7.5)),
                            pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('الصنف',    font: fontBlack, size: 7.5, align: pw.TextAlign.right)),
                          ],
                        ),
                        ...items.map((item) {
                          final name  = item.productName  ?? '';
                          final desc  = item.description  ?? '';
                          final qty   = item.quantity;
                          final price = item.price  as double;
                          final total = item.amount as double;
                          return pw.TableRow(
                            verticalAlignment: pw.TableCellVerticalAlignment.middle,
                            children: [
                              pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText(_money(total), font: fontBold, size: 8)),
                              pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText(_money(price), font: fontBold, size: 8)),
                              pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('$qty',        font: fontBold, size: 8)),
                              _buildItemNameCell(
                                item: ReceiptItem(
                                  name: name, description: desc.isNotEmpty ? desc : null,
                                  quantity: qty, price: price, total: total,
                                ),
                                font: fontBold,
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                    if ((inv.notes ?? '').trim().isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 2, bottom: 2),
                        child: _cellText('ملاحظات: ${inv.notes}',
                            font: fontBold, size: 7.5, align: pw.TextAlign.right),
                      ),
                    pw.SizedBox(height: 8),
                  ],
                );
              }),
              if (payments != null && payments.isNotEmpty) ...[
                pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
                pw.SizedBox(height: 4),
                _cellText('المدفوعات:', font: fontBlack, size: 10, align: pw.TextAlign.right),
                pw.SizedBox(height: 2),
                pw.Table(
                  border: pw.TableBorder.all(width: 0.45, color: PdfColors.black),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(2),
                    2: const pw.FlexColumnWidth(3),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('المبلغ', font: fontBlack, size: 8)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('النوع',  font: fontBlack, size: 8)),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: _cellText('التاريخ',font: fontBlack, size: 8)),
                      ],
                    ),
                    ...payments.map((p) => pw.TableRow(children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(3),
                          child: _cellText(_money(p.amount), font: fontBold, size: 8.5)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3),
                          child: _cellText(p.type == 'receipt' ? 'قبض' : 'صرف', font: fontBold, size: 8.5)),
                      pw.Padding(padding: const pw.EdgeInsets.all(3),
                          child: _cellText(DateFormat('yyyy-MM-dd').format(p.date), font: fontBold, size: 8.5)),
                    ])),
                  ],
                ),
                pw.SizedBox(height: 6),
              ],
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _cellText(_money(detailedInvoices.fold<double>(0, (sum, e) {
                    final inv = e['invoice'] as Invoice;
                    return sum + (inv.type.contains('مرتجع') ? -inv.total : inv.total);
                  })), font: fontBlack, size: 12),
                  _cellText('إجمالي الفواتير:', font: fontBlack, size: 12, align: pw.TextAlign.right),
                ],
              ),
              pw.SizedBox(height: 12),
            ],
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    await Printing.directPrintPdf(
      printer: Printer(url: printerName),
      onLayout: (_) async => pdfBytes,
    );
    // ✅ تنظيف قائمة الطباعة تلقائياً بعد الانتهاء
    unawaited(_clearPrinterQueue(printerName));
  }

  // ══════════════════════════════════════════════════════════════
  // طباعة سند قبض / صرف
  // ══════════════════════════════════════════════════════════════
  static Future<void> printPaymentVoucher({
    required String printerName,
    required String storeName,
    required String phone,
    required String address,
    required String voucherType,
    required String partyType,
    required String partyName,
    required double amount,
    required String date,
    required String cashierName,
    required String voucherId,
    String? logoPath,
    String? note,
  }) async {
    final fonts     = await _loadFontsSafe();
    final rawLogo   = await _loadLogo(logoPath);
    final logoBytes = rawLogo != null ? await _resizeLogo(rawLogo) : null;
    final fontBlack = fonts.blackFont;
    final fontBold  = fonts.boldFont;

    final isReceipt  = voucherType == 'receipt';
    final titleText  = isReceipt ? 'سند قبض نقدية' : 'سند صرف نقدية';
    final partyLabel = isReceipt ? 'قبض من' : 'صرف لـ';
    final partyKind  = partyType == 'customer' ? 'عميل' : 'مورد';

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(_paperWidth, double.infinity, marginAll: _pageMargin),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        _cellText(storeName.isEmpty ? 'اسم المحل' : storeName,
                            font: fontBlack, size: 13, align: pw.TextAlign.right),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                          decoration: pw.BoxDecoration(
                            color: isReceipt ? PdfColors.green100 : PdfColors.red100,
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
                          ),
                          child: _cellText(titleText, font: fontBlack, size: 10, align: pw.TextAlign.right),
                        ),
                      ],
                    ),
                  ),
                  if (logoBytes != null) ...[
                    pw.SizedBox(width: 6),
                    pw.Container(
                      width: 55, height: 55,
                      child: pw.Image(pw.MemoryImage(logoBytes), fit: pw.BoxFit.contain),
                    ),
                  ],
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 1)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _voucherRow('رقم السند:', voucherId, fontBlack: fontBlack, fontBold: fontBold),
                    pw.SizedBox(height: 4),
                    _voucherRow('التاريخ:', date, fontBlack: fontBlack, fontBold: fontBold),
                    pw.SizedBox(height: 4),
                    _voucherRow('الكاشير:', cashierName, fontBlack: fontBlack, fontBold: fontBold),
                    pw.SizedBox(height: 4),
                    _voucherRow('$partyLabel ($partyKind):', partyName, fontBlack: fontBlack, fontBold: fontBold),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: isReceipt ? PdfColors.green50 : PdfColors.red50,
                  border: pw.Border.all(
                      color: isReceipt ? PdfColors.green700 : PdfColors.red700,
                      width: 1.5),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _cellText('\${_money(amount)} ج', font: fontBlack, size: 16),
                    _cellText('المبلغ:', font: fontBlack, size: 14, align: pw.TextAlign.right),
                  ],
                ),
              ),
              if ((note ?? '').trim().isNotEmpty) ...[
                pw.SizedBox(height: 6),
                _cellText('ملاحظة: $note', font: fontBold, size: 8.5, align: pw.TextAlign.right),
              ],
              pw.SizedBox(height: 12),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
                    _cellText('توقيع المستلم', font: fontBlack, size: 8),
                    pw.SizedBox(height: 16),
                    pw.Container(width: 80, height: 0.5, color: PdfColors.black),
                  ]),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
                    _cellText('توقيع المسؤول', font: fontBlack, size: 8),
                    pw.SizedBox(height: 16),
                    pw.Container(width: 80, height: 0.5, color: PdfColors.black),
                  ]),
                ],
              ),
              pw.SizedBox(height: 8),
              if (phone.trim().isNotEmpty)
                _cellText('تليفون: $phone', font: fontBlack, size: 8, align: pw.TextAlign.center),
              if (address.trim().isNotEmpty) ...[
                pw.SizedBox(height: 1.5),
                _cellText('عنوان: $address', font: fontBlack, size: 8, align: pw.TextAlign.center),
              ],
            ],
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    await Printing.directPrintPdf(
      printer: Printer(url: printerName),
      onLayout: (_) async => pdfBytes,
    );
    // ✅ تنظيف قائمة الطباعة تلقائياً بعد الانتهاء
    unawaited(_clearPrinterQueue(printerName));
  }
  //   // ============================================================================
  // // لوحة تحكم المقاسات للملصق الحراري الثلاثي (Thermal Triple Layout Config)
  // // ============================================================================
  // //
  // // 1. أبعاد الملصق الواحد (مربع واحد من الـ 3)
  // // المربع ده متصمم كأنه A4 صغير: الاسم يمين والباركود شمال
  // static const double _thermalLabelWidthMm  = 45.0; // العرض الإجمالي للملصق (طول الرول المفتوح)
  // static const double _thermalLabelHeightMm = 23.0; // طول الملصق (ثلث مساحة الـ 70 مللي الآمنة)
  
  // // 2. الهوامش الآمنة (علشان مفيش حاجة تتقص)
  // static const double _thermalPaddingMm     = 2.0;  // مسافة أمان جوة الملصق من جميع الجهات
  
  // // 3. مساحة النص (الاسم والسعر على اليمين)
  // static const double _thermalTextAreaWidthMm = 12.0; // المساحة المخصصة للاسم والسعر
  // static const double _thermalNameFontSize    = 6.5;  // حجم خط اسم المنتج
  // static const double _thermalPriceFontSize   = 6.5;  // حجم خط السعر
  
  // // 4. مساحة الباركود (على الشمال)
  // static const double _thermalBarcodeWidthMm  = 28.0; // عرض خطوط الباركود (مهم جداً للقرائة)
  // static const double _thermalBarcodeHeightMm = 10.0; // ارتفاع خطوط الباركود
  // static const double _thermalCodeFontSize    = 5.5;  // حجم خط الأرقام اللي تحت الباركود
  
  // // 5. إعدادات الطباعة
  // // غيّر الرقم ده لو عايز تزود أو تقلل المهلة بين كل طباعة والتانية في الـ separateCut
  // static const Duration _separateCutDelay     = Duration(milliseconds: 7000); 
  // // ============================================================================

   // ============================================================================
  // لوحة تحكم المقاسات للملصق الحراري الثلاثي (Thermal Triple Layout Config)
  // ============================================================================
  static const double _thermalLabelWidthMm  = 45.0; 
  static const double _thermalLabelHeightMm = 23.0; 
  static const double _thermalPaddingMm     = 2.0;  
  static const double _thermalTextAreaWidthMm = 12.0; 
  static const double _thermalNameFontSize    = 6.5;  
  static const double _thermalPriceFontSize   = 6.5;  
  static const double _thermalBarcodeWidthMm  = 28.0; 
  static const double _thermalBarcodeHeightMm = 10.0; 
  static const double _thermalCodeFontSize    = 5.5;  
  static const Duration _separateCutDelay     = Duration(milliseconds: 7000); 
  // ============================================================================

  // ============================================================================
  // الدوال المساعدة لرسم ملصقات الباركود (داخل الكلاس)
  // ============================================================================

      static pw.Widget _buildHorizontalLabel({
    required String name,
    required double price,
    required String barcode,
    required bool showPrice,
    required pw.Font fontBlack,
    required pw.Font fontBold,
    double? fixedWidth,
    double? fixedHeight,
  }) {
    final bool isA4 = fixedWidth != null;

    return pw.Container(
      width: fixedWidth ?? _paperWidth,
      height: fixedHeight,
      // الـ padding العام للبلوك
      padding: isA4
          ? const pw.EdgeInsets.fromLTRB(4, 4, 4, 4)
          : const pw.EdgeInsets.only(left: 4, right: 4),
      decoration: isA4
          ? pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            )
          : null,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.SizedBox(height: isA4 ? 4 : 8),

          // ── النصوص (السعر والاسم) ──
          // Padding مخصوص بزيادة (12 يمين وشمال) عشان مايتقطعوش في الحراري
          pw.Padding(
            padding: isA4 
                ? const pw.EdgeInsets.all(0) 
                : const pw.EdgeInsets.only(left: 12, right: 12),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // السعر (شمال)
                if (showPrice)
                  pw.Text(
                    '${_money(price)} ج',
                    style: pw.TextStyle(font: fontBlack, fontSize: isA4 ? 8 : 13),
                    textDirection: pw.TextDirection.rtl,
                  )
                else
                  pw.SizedBox(width: isA4 ? 24 : 30),
                
                pw.SizedBox(width: 8), // مسافة أمان
                
                // الاسم (يمين)
                pw.Expanded(
                  child: pw.Text(
                    name,
                    textAlign: pw.TextAlign.left,
                    maxLines: 2,
                    style: pw.TextStyle(font: fontBlack, fontSize: isA4 ? 7.2 : 12),
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: isA4 ? 3 : 6),

          // ── الباركود ──
          // العرض الأصلي الناجح (56 مللي للحراري)
          pw.Container(
            height: isA4 ? 8 * PdfPageFormat.mm : 12 * PdfPageFormat.mm,
            alignment: pw.Alignment.center,
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.code128(), 
              data: barcode,
              drawText: false,
              width: isA4 ? double.infinity : 56 * PdfPageFormat.mm,
              height: isA4 ? 8 * PdfPageFormat.mm : 12 * PdfPageFormat.mm,
            ),
          ),

          pw.SizedBox(height: isA4 ? 2 : 3),

          // رقم الباركود تحته
          pw.Text(
            barcode,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: fontBold, 
              fontSize: isA4 ? 7 : 10, 
              letterSpacing: isA4 ? 0.8 : 1.5
            ),
          ),

          // المسافة السفلية وخط القص للحراري فقط (مش للـ A4)
          if (!isA4) ...[
            pw.SizedBox(height: 6),
            pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.8),
            // مسافة التغذية السفلية عشان القص مايخبطش في الباركود
            pw.SizedBox(height: 14 * PdfPageFormat.mm),
          ],
        ],
      ),
    );
  }
  // هذا هو التصميم الجديد للملصق الواحد داخل التصميم الثلاثي
  // متصمم إنه يترص بالعرض زي الـ A4 بالظبط (الاسم يمين، الباركود شمال)
      static pw.Widget _buildThermalTripleLabelBlock({
    required String name,
    required double price,
    required String barcode,
    required bool showPrice,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) {
    return pw.Container(
      width: _thermalLabelWidthMm * PdfPageFormat.mm,
      height: _thermalLabelHeightMm * PdfPageFormat.mm,
      padding: const pw.EdgeInsets.symmetric(horizontal: 2.0 * PdfPageFormat.mm, vertical: 2.5 * PdfPageFormat.mm),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
          color: PdfColors.grey300,
          width: 0.4,
          style: pw.BorderStyle.dashed,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // 1. مساحة النص (الاسم والسعر)
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              if (showPrice)
                pw.Text(
                  '${_money(price)} ج',
                  style: pw.TextStyle(
                    font: fontBlack,
                    fontSize: _thermalPriceFontSize,
                  ),
                  textDirection: pw.TextDirection.rtl,
                )
              else
                pw.SizedBox(),
              pw.SizedBox(width: 4),
              pw.Expanded(
                child: pw.Text(
                  name,
                  textAlign: pw.TextAlign.left,
                  maxLines: 2,
                  style: pw.TextStyle(
                    font: fontBlack,
                    fontSize: _thermalNameFontSize,
                  ),
                  overflow: pw.TextOverflow.clip,
                ),
              ),
            ],
          ),
          
          pw.SizedBox(height: 1.5 * PdfPageFormat.mm),

          // 2. مساحة الباركود (نستخدم Expanded عشان ما يزقش الرقم برة)
          pw.Expanded(
            child: pw.Container(
              alignment: pw.Alignment.center,
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: barcode,
                drawText: false,
                width: double.infinity,
                height: double.infinity, // هياخد بس المساحة المتاحة
              ),
            ),
          ),
          
          pw.SizedBox(height: 1.0 * PdfPageFormat.mm),
          
          // 3. رقم الباركود (هيبان بوضوح دلوقتي)
          pw.Text(
            barcode,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: fontBold,
              fontSize: _thermalCodeFontSize,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // دوال مساعدة داخلية للطباعة
  // ============================================================================

    static Future<Uint8List> _buildA4BarcodePdf({
    required List<Map<String, dynamic>> expandedItems,
    required bool showPrice,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) async {
    final pdf = pw.Document();

    final allLabels = expandedItems.map((item) {
      final price = ((item['price'] ?? 0) as num).toDouble();
      return _buildHorizontalLabel(
        name: (item['name'] ?? '').toString(),
        price: price,
        barcode: (item['barcode'] ?? '').toString(),
        showPrice: showPrice,
        fontBlack: fontBlack,
        fontBold: fontBold,
        // قللنا العرض هنا حاجة بسيطة عشان 4 ملصقات يكفوا جنب بعض في الـ A4
        fixedWidth: 44 * PdfPageFormat.mm, 
        fixedHeight: 25 * PdfPageFormat.mm,
      );
    }).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        // صغرنا الهوامش الجانبية للورقة عشان ندي مساحة للـ 4 أعمدة
        margin: const pw.EdgeInsets.symmetric(
          horizontal: 6 * PdfPageFormat.mm, 
          vertical: 10 * PdfPageFormat.mm,
        ),
        build: (context) => [
          pw.Wrap(
            // المسافة بين الملصقات وبعضها (أفقياً ورأسياً)
            spacing: 3 * PdfPageFormat.mm,
            runSpacing: 4 * PdfPageFormat.mm,
            children: allLabels,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> _buildSingleThermalLabelPdf({
    required String name,
    required double price,
    required String barcode,
    required bool showPrice,
    required double cutterGapMm,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        margin: pw.EdgeInsets.only(top: cutterGapMm),
        build: (context) => _buildHorizontalLabel(
          name: name,
          price: price,
          barcode: barcode,
          showPrice: showPrice,
          fontBlack: fontBlack,
          fontBold: fontBold,
        ),
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> _buildContinuousThermalPdf({
    required List<Map<String, dynamic>> expandedItems,
    required bool showPrice,
    required double cutterGapMm,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) async {
    final pdf = pw.Document();

    final allLabels = expandedItems.map((item) {
      final price = ((item['price'] ?? 0) as num).toDouble();
      return _buildHorizontalLabel(
        name: (item['name'] ?? '').toString(),
        price: price,
        barcode: (item['barcode'] ?? '').toString(),
        showPrice: showPrice,
        fontBlack: fontBlack,
        fontBold: fontBold,
      );
    }).toList();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        margin: pw.EdgeInsets.only(top: cutterGapMm),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: allLabels,
        ),
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> _buildTripleRowPdf({
    required List<Map<String, dynamic>> rowItems,
    required bool showPrice,
    required double cutterGapMm,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) async {
    final pdf = pw.Document();

    final rowChildren = rowItems.map((item) {
      final price = ((item['price'] ?? 0) as num).toDouble();
      // هنا بنلف المربع بالكامل 90 درجة عشان يترص صح في العرض الـ 80 مللي للطابعة
      return pw.Transform.rotateBox(
        angle: 1.5708,
        child: _buildThermalTripleLabelBlock(
          name: (item['name'] ?? '').toString(),
          price: price,
          barcode: (item['barcode'] ?? '').toString(),
          showPrice: showPrice,
          fontBlack: fontBlack,
          fontBold: fontBold,
        ),
      );
    }).toList();

    while (rowChildren.length < 3) {
      rowChildren.add(pw.SizedBox(width: _thermalLabelHeightMm * PdfPageFormat.mm) as pw.Transform); // Spacer بحجم الملصق
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        margin: pw.EdgeInsets.only(top: cutterGapMm),
        build: (context) => pw.Container(
          width: _paperWidth,
          margin: const pw.EdgeInsets.only(bottom: 2 * PdfPageFormat.mm),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center, // توسيط الـ 3 ملصقات جوه الـ 80 مللي
            children: [
              rowChildren[0],
              pw.SizedBox(width: 1 * PdfPageFormat.mm), // مسافة صغيرة جداً بين الملصقات
              rowChildren[1],
              pw.SizedBox(width: 1 * PdfPageFormat.mm),
              rowChildren[2],
            ],
          ),
        ),
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> _buildTripleContinuousPdf({
    required List<Map<String, dynamic>> expandedItems,
    required bool showPrice,
    required double cutterGapMm,
    required pw.Font fontBlack,
    required pw.Font fontBold,
  }) async {
    final pdf = pw.Document();
    final List<pw.Widget> rows = [];

    for (int i = 0; i < expandedItems.length; i += 3) {
      int end = i + 3;
      if (end > expandedItems.length) end = expandedItems.length;
      final chunk = expandedItems.sublist(i, end);

      final rowChildren = chunk.map((item) {
        final price = ((item['price'] ?? 0) as num).toDouble();
        return pw.Transform.rotateBox(
          angle: 1.5708,
          child: _buildThermalTripleLabelBlock(
            name: (item['name'] ?? '').toString(),
            price: price,
            barcode: (item['barcode'] ?? '').toString(),
            showPrice: showPrice,
            fontBlack: fontBlack,
            fontBold: fontBold,
          ),
        );
      }).toList();

      while (rowChildren.length < 3) {
        rowChildren.add(pw.SizedBox(width: _thermalLabelHeightMm * PdfPageFormat.mm) as pw.Transform);
      }

      rows.add(
        pw.Container(
          width: _paperWidth,
          margin: const pw.EdgeInsets.only(bottom: 2 * PdfPageFormat.mm),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              rowChildren[0],
              pw.SizedBox(width: 1 * PdfPageFormat.mm),
              rowChildren[1],
              pw.SizedBox(width: 1 * PdfPageFormat.mm),
              rowChildren[2],
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: fontBold, bold: fontBlack),
        margin: pw.EdgeInsets.only(top: cutterGapMm),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );

    return pdf.save();
  }

  // ============================================================================
  // دالة الطباعة الرئيسية المعدلة
  // ============================================================================

  static Future<void> printBarcodeLabels({
    required String printerName,
    required String storeName,
    required List<Map<String, dynamic>> itemsToPrint,
    bool separateCut = false,
    bool showPrice = true,
    String paperSize = '80mm',
    String layout = 'single',
  }) async {
    final fonts = await _loadFontsSafe();
    final fontBlack = fonts.blackFont;
    final fontBold = fonts.boldFont;
    final double cutterGapMm = 16.0 * PdfPageFormat.mm;

    final List<Map<String, dynamic>> expandedItems = [];
    for (final item in itemsToPrint) {
      final barcode = (item['barcode'] ?? '').toString().trim();
      final qty = ((item['quantity'] ?? 0) as num).toInt();
      if (barcode.isEmpty || qty <= 0) continue;

      final price = ((item['price'] ?? 0) as num).toDouble();
      final name = (item['name'] ?? '').toString();

      for (int i = 0; i < qty; i++) {
        expandedItems.add({
          'name': name,
          'price': price,
          'barcode': barcode,
          'quantity': 1,
        });
      }
    }

    if (expandedItems.isEmpty) return;

    if (paperSize == 'a4') {
      final pdfBytes = await _buildA4BarcodePdf(
        expandedItems: expandedItems,
        showPrice: showPrice,
        fontBlack: fontBlack,
        fontBold: fontBold,
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'Barcode_A4_Labels',
      );
      return;
    }

    if (layout == 'triple') {
      if (separateCut) {
        for (int i = 0; i < expandedItems.length; i += 3) {
          int end = i + 3;
          if (end > expandedItems.length) end = expandedItems.length;
          final chunk = expandedItems.sublist(i, end);

          final pdfBytes = await _buildTripleRowPdf(
            rowItems: chunk,
            showPrice: showPrice,
            cutterGapMm: cutterGapMm,
            fontBlack: fontBlack,
            fontBold: fontBold,
          );

          await Printing.directPrintPdf(
            printer: Printer(url: printerName),
            onLayout: (_) async => pdfBytes,
          );

          await Future.delayed(_separateCutDelay);
        }

        unawaited(_clearPrinterQueue(printerName));
        return;
      } else {
        final pdfBytes = await _buildTripleContinuousPdf(
          expandedItems: expandedItems,
          showPrice: showPrice,
          cutterGapMm: cutterGapMm,
          fontBlack: fontBlack,
          fontBold: fontBold,
        );

        await Printing.directPrintPdf(
          printer: Printer(url: printerName),
          onLayout: (_) async => pdfBytes,
        );

        unawaited(_clearPrinterQueue(printerName));
        return;
      }
    }

    if (separateCut) {
      for (final item in expandedItems) {
        final pdfBytes = await _buildSingleThermalLabelPdf(
          name: (item['name'] ?? '').toString(),
          price: ((item['price'] ?? 0) as num).toDouble(),
          barcode: (item['barcode'] ?? '').toString(),
          showPrice: showPrice,
          cutterGapMm: cutterGapMm,
          fontBlack: fontBlack,
          fontBold: fontBold,
        );

        await Printing.directPrintPdf(
          printer: Printer(url: printerName),
          onLayout: (_) async => pdfBytes,
        );

        await Future.delayed(_separateCutDelay);
      }

      unawaited(_clearPrinterQueue(printerName));
      return;
    } else {
      final pdfBytes = await _buildContinuousThermalPdf(
        expandedItems: expandedItems,
        showPrice: showPrice,
        cutterGapMm: cutterGapMm,
        fontBlack: fontBlack,
        fontBold: fontBold,
      );

      await Printing.directPrintPdf(
        printer: Printer(url: printerName),
        onLayout: (_) async => pdfBytes,
      );

      unawaited(_clearPrinterQueue(printerName));
      return;
    }
  }
}

