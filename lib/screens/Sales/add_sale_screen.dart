import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'add_sale_controller.dart';
import 'add_sale_mobile_layout.dart';
import 'add_sale_desktop_layout.dart';

class AddSaleScreen extends StatelessWidget {
  const AddSaleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => AddSaleController(ctx),
      child: const _AddSaleScreenBody(),
    );
  }
}

class _AddSaleScreenBody extends StatefulWidget {
  const _AddSaleScreenBody();

  @override
  State<_AddSaleScreenBody> createState() => _AddSaleScreenBodyState();
}

class _AddSaleScreenBodyState extends State<_AddSaleScreenBody> {
  @override
  void initState() {
    super.initState();
    // بنخلي الـ Controller يجهز الصفوف الفاضية أول ما الشاشة تفتح لو هي ديسكتوب
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final isMobile = MediaQuery.of(context).size.width < 650;
      final ctrl = context.read<AddSaleController>();
      
      if (!isMobile) {
        ctrl.ensureDesktopRows();
      } else {
        FocusScope.of(context).requestFocus(ctrl.mobileProductFocus);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AddSaleController>();
    final isMobile = MediaQuery.of(context).size.width < 650;

    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        final key = event.logicalKey;

        if (key == LogicalKeyboardKey.f5) {
          ctrl.saveSale(isMobile: isMobile);
        } else if (key == LogicalKeyboardKey.escape) {
          ctrl.confirmCancel();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F7),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF8FBFD),
          elevation: 0,
          title: const Text(
            'فاتورة بيع جديدة',
            style: TextStyle(
              color: Color(0xFF546874),
              fontWeight: FontWeight.bold,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF546874)),
            onPressed: ctrl.confirmCancel,
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 650) {
              return Column(
                children: [
                  const Expanded(child: MobileSaleLayout()),
                  // بننادي الـ BottomBar من الموبايل هنا عشان يفضل دايما تحت
                  MobileSaleLayout.buildBottomBar(context, ctrl),
                ],
              );
            } else {
              return const DesktopSaleLayout();
            }
          },
        ),
      ),
    );
  }
}