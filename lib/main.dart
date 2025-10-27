import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'database/hive_service.dart';
import 'adapters/product_adapter.dart';
import 'adapters/customer_adapter.dart';
import 'providers/products_provider.dart';
import 'providers/customers_provider.dart';
import 'screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Hive
  await HiveService.init();

  // تسجيل Adapters
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(ProductAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(CustomerAdapter());
  }

  runApp(const ProstoApp());
}

class ProstoApp extends StatelessWidget {
  const ProstoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductsProvider()),
        ChangeNotifierProvider(create: (_) => CustomersProvider()),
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
        
        // إعدادات RTL الصحيحة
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
