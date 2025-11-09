import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'adapters/expense_adapter.dart';
import 'database/hive_service.dart';

// Adapters
import 'adapters/product_adapter.dart';
import 'adapters/customer_adapter.dart';
import 'adapters/supplier_adapter.dart';
import 'adapters/invoice_adapter.dart';
import 'adapters/invoice_item_adapter.dart';
import 'adapters/payment_adapter.dart';
import 'adapters/expense_adapter.dart';

// Models
import 'models/payment.dart';

// Providers
import 'providers/products_provider.dart';
import 'providers/customers_provider.dart';
import 'providers/suppliers_provider.dart';
import 'providers/invoices_provider.dart';
import 'providers/payments_provider.dart';
import 'providers/expenses_provider.dart';

import 'screens/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) سجّل كل Adapters قبل فتح أي صندوق
  _registerAllAdapters();

  // 2) الآن فعّل Hive وافتح الصناديق عبر الخدمة المركزية
  //    تأكد أن init تفتح 'payments' كـ Box<Payment>
  await HiveService.init();

  runApp(const ProstoApp());
}

void _registerAllAdapters() {
  // استخدم typeId الخاص بكل Adapter لتجنب التعارض مع أرقام ثابتة
  if (!Hive.isAdapterRegistered(ProductAdapter().typeId)) {
    Hive.registerAdapter(ProductAdapter());
  }
  if (!Hive.isAdapterRegistered(CustomerAdapter().typeId)) {
    Hive.registerAdapter(CustomerAdapter());
  }
  if (!Hive.isAdapterRegistered(SupplierAdapter().typeId)) {
    Hive.registerAdapter(SupplierAdapter());
  }
  if (!Hive.isAdapterRegistered(InvoiceAdapter().typeId)) {
    Hive.registerAdapter(InvoiceAdapter());
  }
  if (!Hive.isAdapterRegistered(InvoiceItemAdapter().typeId)) {
    Hive.registerAdapter(InvoiceItemAdapter());
  }
  if (!Hive.isAdapterRegistered(PaymentAdapter().typeId)) {
    Hive.registerAdapter(PaymentAdapter());
  }
  if (!Hive.isAdapterRegistered(ExpenseAdapter().typeId)) {
  Hive.registerAdapter(ExpenseAdapter());
  }

}

class ProstoApp extends StatelessWidget {
  const ProstoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CustomersProvider()),
        ChangeNotifierProvider(create: (_) => SuppliersProvider()),
        ChangeNotifierProvider(create: (_) => InvoicesProvider()),
        
        
        // تمرير صندوق المدفوعات المفتوح إلى المزود
        ChangeNotifierProvider(
          create: (_) => PaymentsProvider(Hive.box<Payment>('payments')),

        ),
        ChangeNotifierProvider(create: (_) => ExpensesProvider()), // Create instance of ExpensesProvider

      ],
      child: MaterialApp(
        title: 'zokaa sales point',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green.shade700,
          ),
          useMaterial3: true,
          fontFamily: 'Cairo',
        ),
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [
          Locale('ar', 'EG'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          );
        },
        home: const MainNavigationScreen(),
      ),
    );
  }
}
