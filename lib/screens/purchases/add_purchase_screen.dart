import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'add_purchase_controller.dart';
import 'add_purchase_desktop_layout.dart';
import 'add_purchase_mobile_layout.dart';

class AddPurchaseScreen extends StatelessWidget {
  const AddPurchaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AddPurchaseController(context),
      child: const _AddPurchaseResponsive(),
    );
  }
}

class _AddPurchaseResponsive extends StatelessWidget {
  const _AddPurchaseResponsive();

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 650;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FB),
      appBar: AppBar(
        title: const Text('فاتورة شراء جديدة', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFEAF3F7),
        foregroundColor: const Color(0xFF546874),
        elevation: 0,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: isMobile ? const MobilePurchaseLayout() : const DesktopPurchaseLayout(),
      ),
    );
  }
}