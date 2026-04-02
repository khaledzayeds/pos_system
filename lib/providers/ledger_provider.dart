// lib/providers/ledger_provider.dart
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/accounting_models.dart';

class LedgerProvider extends ChangeNotifier {
  late Box<Account> _accountsBox;
  late Box<JournalEntry> _journalBox;
  bool _initialized = false;

  List<Account> get accounts => _accountsBox.values.toList();
  List<JournalEntry> get journalEntries => _journalBox.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  Future<void> init() async {
    if (_initialized) return;
    _accountsBox = Hive.box<Account>('accounts');
    _journalBox = Hive.box<JournalEntry>('journal_entries');
    
    // شلنا شرط الـ isEmpty عشان يتأكد دايماً إن مفيش حساب ناقص ويزرعه فوراً
    await _seedDefaultAccounts();
    
    _initialized = true;
    notifyListeners();
  }
  

  // ─── دوال استخراج الأرصدة ───
  
  double getAccountBalance(String accountId) {
    final account = _accountsBox.get(accountId);
    if (account == null) return 0.0;

    double balance = 0.0;
    for (var entry in _journalBox.values) {
      for (var line in entry.lines) {
        if (line.accountId == accountId) {
          balance += (line.debit - line.credit);
        }
      }
    }

    // عكس الإشارة للحسابات الدائنة بطبيعتها عشان تظهر موجب في التقارير
    if (account.type == AccountType.liability ||
        account.type == AccountType.equity ||
        account.type == AccountType.revenue) {
      return -balance;
    }
    return balance;
  }

  // رصيد عميل أو مورد معين
  double getPartyBalance(String partyId, {bool isCustomer = true}) {
    double balance = 0.0;
    for (var entry in _journalBox.values) {
      for (var line in entry.lines) {
        if (line.partyId == partyId) {
          balance += (line.debit - line.credit);
        }
      }
    }
    // المورد دائن بطبيعته، العميل مدين
    return isCustomer ? balance : -balance;
  }

  // ─── المحرك الأساسي لحفظ أي قيد ───
  Future<bool> _postEntry(JournalEntry entry) async {
    if (!entry.isBalanced) {
      debugPrint('❌ رفض الحفظ: القيد المحاسبي غير متزن!');
      return false;
    }
    await _journalBox.put(entry.id, entry);
    notifyListeners();
    return true;
  }

 // 1. ترحيل المبيعات (المعدلة للضربة القاضية: بضاعة + خدمات + خصومات)
  Future<void> postSale({
    required String invoiceId,
    required String invoiceNo,
    required double totalInventorySales,
    required double totalInventoryCost,
    required double totalDiscount, 
    required List<Map<String, dynamic>> servicesList, 
    String? customerId,
    required bool isCash,
  }) async {
    
    // إجمالي الخدمات
    double totalServicePrices = servicesList.fold(0.0, (sum, s) => sum + (s['price'] as double));
    
    // الإجمالي النهائي اللي العميل المفروض يدفعه (بعد الخصم)
    double invoiceTotal = totalInventorySales + totalServicePrices - totalDiscount;
    if (invoiceTotal < 0) invoiceTotal = 0; // حماية

    final lines = <JournalEntryLine>[];

    // 1. الطرف المدين الأول: (الصندوق أو العملاء) بالصافي
    if (invoiceTotal > 0) {
      lines.add(
        JournalEntryLine(
          accountId: isCash ? '1010' : '1030', 
          debit: invoiceTotal,
          partyId: isCash ? null : customerId,
          note: 'إجمالي فاتورة مبيعات #$invoiceNo',
        )
      );
    }

    // 2. الطرف المدين الثاني: الخصم المسموح به (لو الكاشير عمل خصم)
    if (totalDiscount > 0) {
      lines.add(
        JournalEntryLine(
          accountId: '4040', // 🔴 حساب الخصم المسموح به
          debit: totalDiscount,
          partyId: customerId,
          note: 'خصم مسموح به فاتورة #$invoiceNo',
        )
      );
    }

    // 3. الطرف الدائن الأول: إثبات إيراد البضاعة
    if (totalInventorySales > 0) {
      lines.add(
        JournalEntryLine(
          accountId: '4010', // حساب إيرادات المبيعات
          credit: totalInventorySales,
          partyId: customerId,
          note: 'إيراد مبيعات بضاعة فاتورة #$invoiceNo',
        )
      );
    }

    // 4. معالجة الخدمات وتوجيه المحافظ (سر المهنة)
    double totalServiceNetRevenue = 0.0;
    for (var s in servicesList) {
       double sCost = s['cost'];
       double sPrice = s['price'];
       String? sAccountId = s['accountId'];
       String sName = s['name'];

       if (sAccountId != null && sCost > 0) {
           // خصم التكلفة من المحفظة المربوطة (زي سحب رصيد فوري)
           lines.add(
             JournalEntryLine(
               accountId: sAccountId,
               credit: sCost,
               note: 'سحب رصيد خدمة ($sName) فاتورة #$invoiceNo',
             )
           );
           totalServiceNetRevenue += (sPrice - sCost); // الربح الصافي للخدمة
       } else {
           // لو خدمة ملهاش تكلفة (زي التغليف)، الفلوس كلها إيراد مباشر
           totalServiceNetRevenue += sPrice;
       }
    }

    // 5. الطرف الدائن الثاني: إثبات إيراد الخدمات الصافي
    if (totalServiceNetRevenue > 0) {
       lines.add(
         JournalEntryLine(
           accountId: '4030', 
           credit: totalServiceNetRevenue,
           partyId: customerId,
           note: 'إيراد خدمات/عمولات فاتورة #$invoiceNo',
         )
       );
    } else if (totalServiceNetRevenue < 0) {
       // في حالة نادرة جداً: التكلفة أكبر من البيع
       lines.add(
         JournalEntryLine(
           accountId: '4030',
           debit: totalServiceNetRevenue.abs(),
           partyId: customerId,
           note: 'خسارة في خدمة فاتورة #$invoiceNo',
         )
       );
    }

    // 6. قيد التكلفة (للبضاعة الملموسة فقط عشان نخصم من المخزن)
    if (totalInventoryCost > 0) {
      lines.addAll([
        JournalEntryLine(
          accountId: '5010', // تكلفة المبيعات (مدين)
          debit: totalInventoryCost,
          note: 'تكلفة مبيعات بضاعة فاتورة #$invoiceNo',
        ),
        JournalEntryLine(
          accountId: '1020', // المخزون (دائن - نقص)
          credit: totalInventoryCost,
          note: 'صرف بضاعة مباعة فاتورة #$invoiceNo',
        ),
      ]);
    }

    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: DateTime.now(),
      referenceType: 'sale',
      referenceId: invoiceId,
      description: 'إثبات فاتورة مبيعات رقم $invoiceNo',
      lines: lines,
    ));
  }

  // 3. سند القبض (من عميل)
  Future<void> postReceipt({
    required String paymentId,
    required double amount,
    required String customerId,
    required DateTime date,
  }) async {
    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: date,
      referenceType: 'receipt',
      referenceId: paymentId,
      description: 'سند قبض من عميل',
      lines: [
        JournalEntryLine(accountId: '1010', debit: amount, note: 'تحصيل نقدي'), // صندوق مدين
        JournalEntryLine(accountId: '1030', credit: amount, partyId: customerId, note: 'سداد عميل'), // عميل دائن
      ],
    ));
  }
  // 2. ترحيل المشتريات (يتم إضافتها كدالة جديدة للمنتجات والخدمات)
  Future<void> postPurchase({
    required String invoiceId,
    required String invoiceNo,
    required double totalInventoryPurchases, // مشتريات بضاعة
    required double totalServicePurchases,   // مشتريات خدمات / مصروفات
    required String supplierId,
    required bool isCash,
  }) async {
    
    final double invoiceTotal = totalInventoryPurchases + totalServicePurchases;
    if (invoiceTotal == 0) return;

    final lines = <JournalEntryLine>[];

    // 1. الطرف المدين الأول: زيادة المخزون (بضاعة)
    if (totalInventoryPurchases > 0) {
      lines.add(
        JournalEntryLine(
          accountId: '1020',
          debit: totalInventoryPurchases,
          note: 'مشتريات بضاعة فاتورة #$invoiceNo',
        )
      );
    }

    // 2. الطرف المدين الثاني: مصروفات/خدمات
    if (totalServicePurchases > 0) {
      lines.add(
        JournalEntryLine(
          accountId: '6010', // مصروفات تشغيلية
          debit: totalServicePurchases,
          note: 'تكلفة خدمات/مصروفات فاتورة #$invoiceNo',
        )
      );
    }

    // 3. الطرف الدائن: الصندوق أو المورد
    lines.add(
      JournalEntryLine(
        accountId: isCash ? '1010' : '2010', 
        credit: invoiceTotal,
        partyId: isCash ? null : supplierId,
        note: 'سداد/التزام مورد فاتورة #$invoiceNo',
      )
    );

    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: DateTime.now(),
      referenceType: 'purchase',
      referenceId: invoiceId,
      description: 'إثبات فاتورة مشتريات رقم $invoiceNo',
      lines: lines,
    ));
  }

  // 4. سند الصرف (لمورد)
  Future<void> postPayment({
    required String paymentId,
    required double amount,
    required String supplierId,
    required DateTime date,
  }) async {
    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: date,
      referenceType: 'payment',
      referenceId: paymentId,
      description: 'سند صرف لمورد',
      lines: [
        JournalEntryLine(accountId: '2010', debit: amount, partyId: supplierId, note: 'سداد مورد'), // مورد مدين
        JournalEntryLine(accountId: '1010', credit: amount, note: 'دفع نقدي'), // صندوق دائن
      ],
    ));
  }

  // 5. المصروفات
  Future<void> postExpense({
    required String expenseId,
    required double amount,
    required String category,
    required DateTime date,
  }) async {
    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: date,
      referenceType: 'expense',
      referenceId: expenseId,
      description: 'مصروف: $category',
      lines: [
        JournalEntryLine(accountId: '6010', debit: amount, note: category), // مصروف مدين
        JournalEntryLine(accountId: '1010', credit: amount, note: 'دفع مصروف'), // صندوق دائن
      ],
    ));
  }
  // 6. الأرصدة الافتتاحية (عملاء، موردين، مخزون)
  Future<void> postOpeningBalance({
    required String referenceId,
    required String accountId, // 1030 عملاء، 2010 موردين، 1020 مخزون
    required double amount,
    required String note,
    String? partyId,
  }) async {
    if (amount == 0) return;
    
    bool isAsset = accountId.startsWith('1'); // هل هو أصل (طبيعته مدين)؟
    
    double debit = 0.0;
    double credit = 0.0;

    // لو أصل (العميل عليه فلوس لينا، أو بضاعة في المخزن)
    if (isAsset) {
      if (amount > 0) { debit = amount; } else { credit = amount.abs(); }
    } 
    // لو التزام (علينا فلوس للمورد)
    else {
      if (amount > 0) { credit = amount; } else { debit = amount.abs(); }
    }

    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: DateTime.now(),
      referenceType: 'opening_balance',
      referenceId: referenceId,
      description: note,
      lines: [
        JournalEntryLine(accountId: accountId, debit: debit, credit: credit, partyId: partyId, note: note),
        JournalEntryLine(accountId: '3090', debit: credit, credit: debit, note: 'تسوية رصيد افتتاحي'), // حساب الرصيد الافتتاحي
      ],
    ));
  }

  // 7. شراء أصل ثابت
  Future<void> postAssetPurchase({
    required String assetId,
    required double cost,
    required bool isCash,
    required String name,
  }) async {
    await _postEntry(JournalEntry(
      id: const Uuid().v4(),
      date: DateTime.now(),
      referenceType: 'asset_purchase',
      referenceId: assetId,
      description: 'شراء أصل ثابت: $name',
      lines: [
        JournalEntryLine(accountId: '1040', debit: cost, note: name), // أصول ثابتة (مدين)
        JournalEntryLine(accountId: isCash ? '1010' : '2010', credit: cost, note: isCash ? 'دفع نقدي' : 'التزام آجل'),
      ],
    ));
  }
  // 8. مردودات المبيعات
  Future<void> postSaleReturn({
    required String invoiceId,
    required String invoiceNo,
    required double totalInventorySalesReturn, // بضاعة
    required double totalServiceSalesReturn,   // خدمات
    required double totalCost,                 // تكلفة بضاعة
    String? customerId,
    required bool isCash,
  }) async {
    final double invoiceTotal = totalInventorySalesReturn + totalServiceSalesReturn;
    if (invoiceTotal == 0) return;

    final lines = <JournalEntryLine>[
      // دائن: صندوق أو عملاء
      JournalEntryLine(accountId: isCash ? '1010' : '1030', credit: invoiceTotal, partyId: isCash ? null : customerId, note: 'رد قيمة مبيعات فاتورة #$invoiceNo'),
    ];

    // مدين: مردودات مبيعات (للبضاعة)
    if (totalInventorySalesReturn > 0) {
      lines.add(JournalEntryLine(accountId: '4020', debit: totalInventorySalesReturn, note: 'مردودات مبيعات بضاعة فاتورة #$invoiceNo'));
    }

    // مدين: تخفيض إيراد خدمات (لأن العميل استرد فلوس خدمة)
    if (totalServiceSalesReturn > 0) {
      lines.add(JournalEntryLine(accountId: '4030', debit: totalServiceSalesReturn, note: 'رد إيراد خدمات فاتورة #$invoiceNo'));
    }

    // لو فيه تكلفة (بضاعة رجعت المخزن)
    if (totalCost > 0) {
      lines.addAll([
        JournalEntryLine(accountId: '1020', debit: totalCost, note: 'رد بضاعة للمخزن فاتورة #$invoiceNo'),
        JournalEntryLine(accountId: '5010', credit: totalCost, note: 'تخفيض تكلفة مبيعات فاتورة #$invoiceNo'),
      ]);
    }

    await _postEntry(JournalEntry(
      id: const Uuid().v4(), date: DateTime.now(), referenceType: 'sale_return', referenceId: invoiceId, description: 'مردودات مبيعات فاتورة #$invoiceNo', lines: lines,
    ));
  }

  // 9. مردودات المشتريات
  Future<void> postPurchaseReturn({
    required String invoiceId,
    required String invoiceNo,
    required double totalInventoryPurchasesReturn, // بضاعة
    required double totalServicePurchasesReturn,   // خدمات
    required String supplierId,
    required bool isCash,
  }) async {
    final double invoiceTotal = totalInventoryPurchasesReturn + totalServicePurchasesReturn;
    if (invoiceTotal == 0) return;

    final lines = <JournalEntryLine>[
      // مدين: صندوق أو موردين (لأن فلوسنا رجعتلنا)
      JournalEntryLine(accountId: isCash ? '1010' : '2010', debit: invoiceTotal, partyId: isCash ? null : supplierId, note: 'مردودات مشتريات فاتورة #$invoiceNo'),
    ];

    // دائن: مخزون (لأن البضاعة طلعت من عندنا)
    if (totalInventoryPurchasesReturn > 0) {
      lines.add(JournalEntryLine(accountId: '1020', credit: totalInventoryPurchasesReturn, note: 'تخفيض مخزون مردودات فاتورة #$invoiceNo'));
    }

    // دائن: تخفيض مصروفات/خدمات (لأننا استردينا فلوس خدمة كنا دافعينها)
    if (totalServicePurchasesReturn > 0) {
      lines.add(JournalEntryLine(accountId: '6010', credit: totalServicePurchasesReturn, note: 'تخفيض مصروفات/خدمات فاتورة #$invoiceNo'));
    }

    await _postEntry(JournalEntry(
      id: const Uuid().v4(), date: DateTime.now(), referenceType: 'purchase_return', referenceId: invoiceId, description: 'مردودات مشتريات فاتورة #$invoiceNo', lines: lines,
    ));
  }
  
  // دالة لإضافة حساب جديد (مثل إضافة محفظة فوري جديدة)
  Future<void> addAccount(Account newAccount) async {
    await _accountsBox.put(newAccount.id, newAccount);
    notifyListeners();
  }
  // ─── زراعة شجرة الحسابات الافتراضية ───
  Future<void> _seedDefaultAccounts() async {
    final defaultAccounts = [
      Account(id: '1010', name: 'الصندوق الرئيسي', type: AccountType.asset, isSystem: true),
      Account(id: '1020', name: 'المخزون', type: AccountType.asset, isSystem: true),
      Account(id: '1030', name: 'ذمم العملاء', type: AccountType.asset, isSystem: true),
      Account(id: '1040', name: 'الأصول الثابتة', type: AccountType.asset, isSystem: true), // 🔴 الحساب اللي كان ناقص وعملنا الرعب!
      Account(id: '2010', name: 'ذمم الموردين', type: AccountType.liability, isSystem: true),
      Account(id: '3010', name: 'رأس المال', type: AccountType.equity, isSystem: true),
      Account(id: '3020', name: 'الأرباح المحتجزة', type: AccountType.equity, isSystem: true),
      Account(id: '3090', name: 'الرصيد الافتتاحي', type: AccountType.equity, isSystem: true),
      Account(id: '4010', name: 'إيرادات المبيعات', type: AccountType.revenue, isSystem: true),
      Account(id: '4020', name: 'مردودات المبيعات', type: AccountType.revenue, isSystem: true),
      Account(id: '4030', name: 'إيرادات الخدمات', type: AccountType.revenue, isSystem: true), // حساب جديد لإيرادات الخدمات
      Account(id: '4040', name: 'خصم مسموح به', type: AccountType.revenue, isSystem: true), // حساب جديد لخصم مسموح به
      Account(id: '5010', name: 'تكلفة البضاعة المباعة', type: AccountType.expense, isSystem: true),
      Account(id: '6010', name: 'مصروفات تشغيلية', type: AccountType.expense, isSystem: true),
    ];
    
    for (var acc in defaultAccounts) {
      // الدالة دي بتشيك لو الحساب مش موجود بتضيفه أوتوماتيك
      if (!_accountsBox.containsKey(acc.id)) {
        await _accountsBox.put(acc.id, acc);
      }
    }
  }
  // ══════════════════════════════════════════════════════════════
  // دالة ضخ رأس مال (إيداع من شريك)
  // ══════════════════════════════════════════════════════════════
  Future<void> postCapitalDeposit({
    required String partnerId,
    required String partnerName,
    required double amount,
  }) async {
    final String entryId = const Uuid().v4();
    final entry = JournalEntry(
      id: entryId,
      date: DateTime.now(),
      referenceType: 'capital_deposit',
      referenceId: partnerId,
      description: 'إيداع رأس مال - الشريك: $partnerName',
      lines: [
        // 1. الصندوق زاد (مدين)
        JournalEntryLine(accountId: '1010', debit: amount, credit: 0.0),
        // 2. حقوق الملكية زادت (دائن)
        JournalEntryLine(accountId: '3010', debit: 0.0, credit: amount, partyId: partnerId),
      ],
    );
    await _postEntry(entry);
  }

  // ══════════════════════════════════════════════════════════════
  // دالة سحب أرباح أو مسحوبات شخصية (سحب شريك)
  // ══════════════════════════════════════════════════
  Future<void> postCapitalWithdrawal({
    required String partnerId,
    required String partnerName,
    required double amount,
    required String note,
  }) async {
    final String entryId = const Uuid().v4();
    final entry = JournalEntry(
      id: entryId,
      date: DateTime.now(),
      referenceType: 'capital_withdrawal',
      referenceId: partnerId,
      description: 'مسحوبات شريك ($partnerName) - $note',
      lines: [
        // 1. حقوق الملكية/المسحوبات زادت (مدين) فبتقلل رأس المال
        JournalEntryLine(accountId: '3010', debit: amount, credit: 0.0, partyId: partnerId),
        // 2. الصندوق نقص (دائن)
        JournalEntryLine(accountId: '1010', debit: 0.0, credit: amount),
      ],
    );
    await _postEntry(entry);
  }
 // ══════════════════════════════════════════════════════════════
  // دالة توزيع الأرباح (أو تحميل الخسائر) على الشركاء
  // ══════════════════════════════════════════════════════════════
  Future<void> postProfitDistribution({
    required String partnerId,
    required String partnerName,
    required double amount, // قد يكون موجب (ربح) أو سالب (خسارة)
  }) async {
    final String entryId = const Uuid().v4();
    final bool isProfit = amount >= 0;
    final double absAmount = amount.abs();

    final entry = JournalEntry(
      id: entryId,
      date: DateTime.now(),
      referenceType: 'profit_distribution',
      referenceId: partnerId,
      description: isProfit 
          ? 'توزيع أرباح للفترة - الشريك: $partnerName' 
          : 'تحميل خسائر للفترة - الشريك: $partnerName',
      lines: [
        if (isProfit) ...[
          // الأرباح المحتجزة بتقل (مدين) 
          JournalEntryLine(accountId: '3020', debit: absAmount, credit: 0.0),
          // حقوق ملكية الشريك بتزيد (دائن)
          JournalEntryLine(accountId: '3010', debit: 0.0, credit: absAmount, partyId: partnerId),
        ] else ...[
          // لو خسارة: حقوق الشريك بتقل (مدين) بيتحمل الخسارة
          JournalEntryLine(accountId: '3010', debit: absAmount, credit: 0.0, partyId: partnerId),
          // الأرباح المحتجزة السالبة بتتعوض (دائن) عشان تتصفر
          JournalEntryLine(accountId: '3020', debit: 0.0, credit: absAmount),
        ]
      ],
    );
    await _postEntry(entry);
  }
  // ══════════════════════════════════════════════════════════════
  // دالة تصفير المحرك المالي (تُستدعى عند مسح البيانات أو ضبط المصنع)
  // ══════════════════════════════════════════════════════════════
  Future<void> clearData() async {
    await _journalBox.clear();
    await _accountsBox.clear();
    await _seedDefaultAccounts(); // إعادة زراعة الحسابات الأساسية
    notifyListeners();
  }

// ══════════════════════════════════════════════════════════════
// دالة التحويلات النقدية (نقل أموال بين حسابين)
// ══════════════════════════════════════════════════════════════
Future<void> postMoneyTransfer({
  required String fromAccountId, // الحساب اللي هنسحب منه (الدائن - نقص)
  required String toAccountId,   // الحساب اللي هنحط فيه (المدين - زاد)
  required double amount,        // المبلغ
  required String note,          // البيان
  DateTime? date,                // التاريخ (اختياري)
}) async {
  
  // 1. التحقق من إن المبلغ منطقي عشان نمنع القيود الصفرية أو بالسالب
  if (amount <= 0) {
    throw Exception('المبلغ يجب أن يكون أكبر من صفر');
  }

  // 2. تجهيز تاريخ الحركة ورقم القيد (Transaction ID)
  final transactionDate = date ?? DateTime.now();
  final referenceId = const Uuid().v4();

  try {
    // 3. بناء القيد المزدوج (Journal Entry)
    final entry = JournalEntry(
      id: referenceId,
      date: transactionDate,
      referenceType: 'money_transfer', // نوع الحركة عشان الفلترة
      referenceId: referenceId, // ممكن نربطها برقم إيصال لو فيه مستقبلاً
      description: note,
      lines: [
        // الطرف المدين (الوجهة) - الحساب اللي الفلوس زادت فيه
        JournalEntryLine(
          accountId: toAccountId,
          debit: amount,
          credit: 0.0,
          note: note,
        ),
        // الطرف الدائن (المصدر) - الحساب اللي الفلوس نقصت منه
        JournalEntryLine(
          accountId: fromAccountId,
          debit: 0.0,
          credit: amount,
          note: note,
        ),
      ],
    );

    // 4. حفظ القيد باستخدام المحرك الأساسي بتاعك
    await _postEntry(entry);

  } catch (e) {
    debugPrint('❌ خطأ في تسجيل التحويل المالي: $e');
    throw Exception('حدث خطأ أثناء تسجيل الحركة المالية، يرجى المحاولة مرة أخرى.');
  }
}
// ══════════════════════════════════════════════════════════════
  // دالة إثبات رأس المال الافتتاحي (لا تؤثر على النقدية)
  // ══════════════════════════════════════════════════════════════
  Future<void> postOpeningCapital({
    required String partnerId,
    required String partnerName,
    required double amount,
  }) async {
    final String entryId = const Uuid().v4();
    final entry = JournalEntry(
      id: entryId,
      date: DateTime.now(),
      referenceType: 'opening_capital',
      referenceId: partnerId,
      description: 'إثبات رأس مال افتتاحي مستثمر - الشريك: $partnerName',
      lines: [
        // 1. حساب الأرصدة الافتتاحية زاد (مدين) عشان يوزن البضاعة والأصول
        JournalEntryLine(accountId: '3090', debit: amount, credit: 0.0, note: 'إقفال رصيد افتتاحي'),
        // 2. حقوق ملكية الشريك زادت (دائن)
        JournalEntryLine(accountId: '3010', debit: 0.0, credit: amount, partyId: partnerId, note: 'رأس مال افتتاحي'),
      ],
    );
    await _postEntry(entry);
  }
}