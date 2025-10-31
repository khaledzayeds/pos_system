import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'adapters/product_adapter.dart';
import 'adapters/customer_adapter.dart';
import 'adapters/supplier_adapter.dart';
import 'adapters/invoice_adapter.dart';
import 'adapters/invoice_item_adapter.dart';

import 'providers/products_provider.dart';
import 'providers/customers_provider.dart';
import 'providers/suppliers_provider.dart';
import 'providers/invoices_provider.dart';

import 'screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Hive.initFlutter();
  
  // تسجيل الـ Adapters
  Hive.registerAdapter(ProductAdapter());
  Hive.registerAdapter(CustomerAdapter());
  Hive.registerAdapter(SupplierAdapter());
  Hive.registerAdapter(InvoiceAdapter());
  Hive.registerAdapter(InvoiceItemAdapter());
  
  // فتح الصناديق
  await Hive.openBox('products');
  await Hive.openBox('customers');
  await Hive.openBox('suppliers');
  await Hive.openBox('invoices');
  await Hive.openBox('invoiceitems');
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CustomersProvider()),
        ChangeNotifierProvider(create: (_) => SuppliersProvider()),
        ChangeNotifierProvider(create: (_) => InvoicesProvider()),
      ],
      child: MaterialApp(
        title: 'POS System',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.green,
          fontFamily: 'Cairo',
        ),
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
