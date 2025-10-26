import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';

class ExportHelper {
  /// تصدير أعمار الديون إلى Excel
  static Future<void> exportAgingToExcel(
      BuildContext context, List<Map<String, dynamic>> data) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['أعمار الديون'];

      // إضافة العناوين
      sheetObject.appendRow([
        TextCellValue('اسم العميل'),
        TextCellValue('حالي'),
        TextCellValue('30 يوم'),
        TextCellValue('60 يوم'),
        TextCellValue('90 يوم'),
        TextCellValue('+90 يوم'),
        TextCellValue('الإجمالي'),
      ]);

      // إضافة البيانات
      for (var row in data) {
        double total = (row['current'] ?? 0.0) +
            (row['days30'] ?? 0.0) +
            (row['days60'] ?? 0.0) +
            (row['days90'] ?? 0.0) +
            (row['over90'] ?? 0.0);

        sheetObject.appendRow([
          TextCellValue(row['customer'] ?? ''),
          DoubleCellValue(row['current'] ?? 0.0),
          DoubleCellValue(row['days30'] ?? 0.0),
          DoubleCellValue(row['days60'] ?? 0.0),
          DoubleCellValue(row['days90'] ?? 0.0),
          DoubleCellValue(row['over90'] ?? 0.0),
          DoubleCellValue(total),
        ]);
      }

      // حفظ الملف
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/aging_report_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(excel.encode()!);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم التصدير بنجاح: $filePath')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في التصدير: $e')),
      );
    }
  }

  /// تصدير تقرير المبيعات إلى Excel
  static Future<void> exportSalesToExcel(
      BuildContext context, List<Map<String, dynamic>> data) async {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['تقرير المبيعات'];

      // العناوين
      sheetObject.appendRow([
        TextCellValue('كود الفاتورة'),
        TextCellValue('اسم العميل'),
        TextCellValue('التاريخ'),
        TextCellValue('القيمة'),
        TextCellValue('الحالة'),
      ]);

      // البيانات
      for (var row in data) {
        sheetObject.appendRow([
          TextCellValue(row['invoice'] ?? ''),
          TextCellValue(row['customer'] ?? ''),
          TextCellValue(row['date'] ?? ''),
          DoubleCellValue((row['amount'] ?? 0).toDouble()),
          TextCellValue(row['paid'] ? 'مدفوع' : 'آجل'),
        ]);
      }

      // حفظ الملف
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/sales_report_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(excel.encode()!);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم التصدير بنجاح: $filePath')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في التصدير: $e')),
      );
    }
  }
}
