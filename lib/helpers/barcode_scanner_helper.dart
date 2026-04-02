// ============================================================
//  barcode_scanner_helper.dart
//  ضيفه في lib/helpers/
// ============================================================
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerHelper {
  /// يرجع الباركود أو null لو كانسل
  static Future<String?> scan(BuildContext context) async {
    // ويندوز → مفيش كاميرا، رجّع null وخلي الـ NCR Scanner يشتغل
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return null;
    }

    // موبايل → افتح دايلوج الكاميرا
    return showDialog<String>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'صوّب الكاميرا على الباركود',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 280,
                  width: double.infinity,
                  child: MobileScanner(
                    onDetect: (capture) {
                      final barcode = capture.barcodes.firstOrNull?.rawValue;
                      if (barcode != null) Navigator.pop(ctx, barcode);
                    },
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: const Text('إلغاء'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// هل الجهاز الحالي عنده كاميرا؟ (لإخفاء/إظهار الزرار)
  static bool get hasCameraScanner =>
      Platform.isAndroid || Platform.isIOS;
}