import 'package:hive_flutter/hive_flutter.dart';
import '../models/payment.dart';
import '../models/expense.dart';
import '../models/asset.dart';
import '../adapters/asset_adapter.dart';
import '../models/accounting_models.dart';
import '../adapters/accounting_adapters.dart';


class HiveService {
  static const String productsBox = 'products';
  static const String customersBox = 'customers';
  static const String suppliersBox = 'suppliers';
  static const String invoicesBox = 'invoices';
  static const String invoiceItemsBox = 'invoiceitems';
  static const String settingsBox = 'settings';
  static const String paymentsBox = 'payments';
  static const String expensesBox = 'expenses';
  static const String boxTransactionsBox = 'box';
  static const String partnersBox = 'partners';
  static const String capitalLogBox = 'partner_capital_log';
  static const String assetsBox = 'assets';
  static const String accountsBox = 'accounts';
  static const String journalEntriesBox = 'journal_entries';
  

  static Future<void> init() async {
    await Hive.initFlutter();
    print('HiveService: Opening boxes...');

    if (!Hive.isAdapterRegistered(11)) {
      Hive.registerAdapter(AssetAdapter());
    }

    if (!Hive.isBoxOpen(productsBox)) {
      await Hive.openBox(productsBox);
    }

    if (!Hive.isBoxOpen(customersBox)) {
      await Hive.openBox(customersBox);
    }

    if (!Hive.isBoxOpen(suppliersBox)) {
      await Hive.openBox(suppliersBox);
    }

    if (!Hive.isBoxOpen(invoicesBox)) {
      await Hive.openBox(invoicesBox);
    }

    if (!Hive.isBoxOpen(invoiceItemsBox)) {
      await Hive.openBox(invoiceItemsBox);
    }

    if (!Hive.isBoxOpen(settingsBox)) {
      await Hive.openBox(settingsBox);
    }

    // ✅ typed boxes - لازم يتفتحوا بالـ type الصح
    if (!Hive.isBoxOpen(paymentsBox)) {
      await Hive.openBox<Payment>(paymentsBox);
    }
    print('Payments box opened');

    if (!Hive.isBoxOpen(expensesBox)) {
      await Hive.openBox<Expense>(expensesBox);
    }
    print('Expenses box opened');

    if (!Hive.isBoxOpen(boxTransactionsBox)) {
      await Hive.openBox(boxTransactionsBox);
    }
    print('Box transactions opened');

    if (!Hive.isBoxOpen(partnersBox)) {
      await Hive.openBox(partnersBox);
    }
    print('Partners box opened');

    if (!Hive.isBoxOpen(capitalLogBox)) {
      await Hive.openBox(capitalLogBox);
    }
    print('Capital log box opened');

    if (!Hive.isBoxOpen(assetsBox)) {
      await Hive.openBox<Asset>(assetsBox);
    }
    // ضيف تسجيل الـ Adapters الجديدة
    if (!Hive.isAdapterRegistered(20)) {
      Hive.registerAdapter(AccountAdapter());
      Hive.registerAdapter(JournalEntryLineAdapter());
      Hive.registerAdapter(JournalEntryAdapter());
    }

    // ضيف فتح الـ Boxes الجديدة
    if (!Hive.isBoxOpen('accounts')) {
      await Hive.openBox<Account>('accounts');
    }
    if (!Hive.isBoxOpen('journal_entries')) {
      await Hive.openBox<JournalEntry>('journal_entries');
    }
    print('Assets box opened');

    print('HiveService: All boxes ready ✅');

  }

  static Box getBox(String name) => Hive.box(name);

  static Box<Payment> getPaymentsBox() =>
      Hive.box<Payment>(paymentsBox);

  static Box<Expense> getExpensesBox() =>
      Hive.box<Expense>(expensesBox);

  static Box<Asset> getAssetsBox() =>
      Hive.box<Asset>(assetsBox);

  static Future<void> closeAll() async => await Hive.close();
}
