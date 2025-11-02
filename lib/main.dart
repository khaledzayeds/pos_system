import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'database/hive_service.dart';
import 'adapters/product_adapter.dart';
import 'adapters/customer_adapter.dart';
import 'adapters/supplier_adapter.dart';
import 'adapters/invoice_adapter.dart';
import 'adapters/invoice_item_adapter.dart';
import 'providers/payments_provider.dart';
import 'providers/products_provider.dart';
import 'providers/customers_provider.dart';
import 'providers/suppliers_provider.dart';
import 'providers/invoices_provider.dart';
import 'screens/main_navigation_screen.dart';
import 'adapters/payment_adapter.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveService.init();

  // ✅ تسجيل الـ Adapters بطريقة آمنة (مع التحقق)
  _registerAllAdapters();

  runApp(const ProstoApp());
}

void _registerAllAdapters() {
  // تسجيل بدون تكرار
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(ProductAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(CustomerAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(SupplierAdapter());
  }
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(InvoiceAdapter());
  }
  if (!Hive.isAdapterRegistered(4)) {
    Hive.registerAdapter(InvoiceItemAdapter());
  }
  if (!Hive.isAdapterRegistered(5)) {
    Hive.registerAdapter(PaymentAdapter());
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
       // ChangeNotifierProvider(create: (_) => PaymentsProvider()),
      ],
      child: MaterialApp(
        title: 'Prosto Clone',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green[700]!,
            primary: Colors.green[700],
            secondary: Colors.green[200],
            background: Colors.white,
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
