import 'package:flutter/material.dart';

class PaymentVoucherDialog extends StatelessWidget {
  final String type; // 'receipt' | 'payment'
  const PaymentVoucherDialog({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(type == 'receipt' ? 'سند قبض' : 'سند صرف'),
      content: const Text('تم إنشاء الحوار بنجاح'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
      ],
    );
  }
}
