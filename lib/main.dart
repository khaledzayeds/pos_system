// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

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
import 'providers/box_provider.dart';
import 'providers/settings_provider.dart'; // ✅ ضفت ده

import 'screens/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // ✅ 1. تفعيل Hive
  await Hive.initFlutter();
  debugPrint('🔵 main: Hive initialized');
  //  // ✅ أضف الـ 3 أسطر دول (مؤقت للمسح)
  // await Hive.deleteBoxFromDisk('invoices');
  // await Hive.deleteBoxFromDisk('invoiceItems');
  // debugPrint('🗑️ Old boxes deleted!');
  
  
  // ✅ 3. تسجيل الـ Adapters
  _registerAllAdapters();
  debugPrint('✅ main: All adapters registered');
  
  // ✅ 4. فتح الـ Boxes
  await HiveService.init();
  debugPrint('✅ main: HiveService initialized');
  
  runApp(const SalesSystem());
}

void _registerAllAdapters() {
  try {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ProductAdapter());
      debugPrint('✅ ProductAdapter registered (typeId: 0)');
    }
    
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(CustomerAdapter());
      debugPrint('✅ CustomerAdapter registered (typeId: 1)');
    }
    
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(SupplierAdapter());
      debugPrint('✅ SupplierAdapter registered (typeId: 2)');
    }
    
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(InvoiceAdapter());
      debugPrint('✅ InvoiceAdapter registered (typeId: 3)');
    }
    
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(InvoiceItemAdapter());
      debugPrint('✅ InvoiceItemAdapter registered (typeId: 4)');
    }
    
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(PaymentAdapter());
      debugPrint('✅ PaymentAdapter registered (typeId: 5)');
    }
    
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(ExpenseAdapter());
      debugPrint('✅ ExpenseAdapter registered (typeId: 6)');
    }
    
    // ✅ مش محتاجين BoxTransactionAdapter - بنستخدم JSON String
    debugPrint('ℹ️ BoxTransaction uses JSON - no adapter needed');
  } catch (e) {
    debugPrint('❌ Error registering adapters: $e');
  }
}

class SalesSystem extends StatelessWidget {
  const SalesSystem({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CustomersProvider()),
        ChangeNotifierProvider(create: (_) => SuppliersProvider()),
        
        // ✅ BoxProvider أولاً
        ChangeNotifierProvider(create: (_) => BoxProvider()),
        
        // ✅ InvoicesProvider مع ربط BoxProvider
        ChangeNotifierProxyProvider<BoxProvider, InvoicesProvider>(
          create: (ctx) => InvoicesProvider(),
          update: (ctx, boxProvider, invoicesProvider) {
            invoicesProvider?.setBoxProvider(boxProvider);
            return invoicesProvider ?? InvoicesProvider();
          },
        ),
        
        // ✅ ExpensesProvider مع ربط BoxProvider
        ChangeNotifierProxyProvider<BoxProvider, ExpensesProvider>(
          create: (ctx) => ExpensesProvider(),
          update: (ctx, boxProvider, expensesProvider) {
            expensesProvider?.setBoxProvider(boxProvider);
            return expensesProvider ?? ExpensesProvider();
          },
        ),
        
        ChangeNotifierProvider(
          create: (_) => PaymentsProvider(Hive.box<Payment>('payments')),
        ),
        
        // ✅ SettingsProvider (الجديد)
        ChangeNotifierProvider(
          create: (_) => SettingsProvider()..loadSettings(),
        ),
      ],
      child: MaterialApp(
        title: 'Zokaa POS',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green.shade700),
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
