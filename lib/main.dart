// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'adapters/accounting_adapters.dart';
import 'adapters/box_transaction_adapter.dart';
import 'database/hive_service.dart';

import 'adapters/product_adapter.dart';
import 'adapters/customer_adapter.dart';
import 'adapters/supplier_adapter.dart';
import 'adapters/invoice_adapter.dart';
import 'adapters/invoice_item_adapter.dart';
import 'adapters/payment_adapter.dart';
import 'adapters/expense_adapter.dart';
import 'adapters/partner_adapter.dart';
import 'adapters/asset_adapter.dart';

import 'models/payment.dart';

import 'providers/products_provider.dart';
import 'providers/customers_provider.dart';
import 'providers/suppliers_provider.dart';
import 'providers/invoices_provider.dart';
import 'providers/payments_provider.dart';
import 'providers/expenses_provider.dart';
import 'providers/box_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/partners_provider.dart';
import 'providers/assets_provider.dart';
import 'providers/ledger_provider.dart';


import 'screens/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  registerAllAdapters();
  await HiveService.init();
  runApp(const RestartWidget(child: MeezanApp()));
}

void registerAllAdapters() {
  if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ProductAdapter());
  if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(CustomerAdapter());
  if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(InvoiceAdapter());
  if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(InvoiceItemAdapter());
  if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(SupplierAdapter());
  if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(PaymentAdapter());
  if (!Hive.isAdapterRegistered(7)) Hive.registerAdapter(ExpenseAdapter());
  if (!Hive.isAdapterRegistered(8)) Hive.registerAdapter(BoxTransactionAdapter());
  if (!Hive.isAdapterRegistered(10)) Hive.registerAdapter(PartnerAdapter());
  if (!Hive.isAdapterRegistered(11)) Hive.registerAdapter(AssetAdapter());

  // المحرك المالي
  if (!Hive.isAdapterRegistered(20)) Hive.registerAdapter(AccountAdapter());
  if (!Hive.isAdapterRegistered(21)) Hive.registerAdapter(JournalEntryLineAdapter());
  if (!Hive.isAdapterRegistered(22)) Hive.registerAdapter(JournalEntryAdapter());
}

class RestartWidget extends StatefulWidget {
  final Widget child;
  const RestartWidget({required this.child, super.key});

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<_RestartWidgetState>()?.restartApp();
  }

  @override
  State<RestartWidget> createState() => _RestartWidgetState();
}

class _RestartWidgetState extends State<RestartWidget> {
  Key _key = UniqueKey();

  void restartApp() {
    setState(() => _key = UniqueKey());
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _key,
      child: widget.child,
    );
  }
}

class MeezanApp extends StatelessWidget {
  const MeezanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ─── 1. الأساسيات (لا تعتمد على غيرها) ───
        ChangeNotifierProvider<ProductsProvider>(
          create: (_) => ProductsProvider(),
        ),
        ChangeNotifierProvider<CustomersProvider>(
          create: (_) => CustomersProvider(),
        ),
        ChangeNotifierProvider<SuppliersProvider>(
          create: (_) => SuppliersProvider(),
        ),
        ChangeNotifierProvider<BoxProvider>(
          create: (_) => BoxProvider(),
        ),
        
        // ─── 2. المعتمدين على الأساسيات ───
        ChangeNotifierProxyProvider<BoxProvider, InvoicesProvider>(
          create: (_) => InvoicesProvider(),
          update: (_, boxProvider, invoicesProvider) {
            final inv = invoicesProvider ?? InvoicesProvider();
            inv.setBoxProvider(boxProvider);
            return inv;
          },
        ),

        ChangeNotifierProxyProvider<BoxProvider, PartnersProvider>(
          create: (_) => PartnersProvider()..init(),
          update: (_, boxProvider, partnersProvider) {
            final p = partnersProvider ?? (PartnersProvider()..init());
            p.setBoxProvider(boxProvider);
            return p;
          },
        ),

        ChangeNotifierProxyProvider<BoxProvider, ExpensesProvider>(
          create: (_) => ExpensesProvider(),
          update: (_, boxProvider, expensesProvider) {
            final e = expensesProvider ?? ExpensesProvider();
            e.setBoxProvider(boxProvider);
            return e;
          },
        ),

        // ─── 3. الباقي ───
        ChangeNotifierProvider<PaymentsProvider>(
          create: (_) => PaymentsProvider(Hive.box<Payment>('payments')),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider()..loadSettings(),
        ),
        ChangeNotifierProvider<AssetsProvider>(
          create: (_) => AssetsProvider()..init(),
        ),
        
ChangeNotifierProvider<LedgerProvider>(
  create: (_) => LedgerProvider()..init(),
    ),
      ],
      child: MaterialApp(
        title: 'ميزان',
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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green.shade700,
          ),
          useMaterial3: true,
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