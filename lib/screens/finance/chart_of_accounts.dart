// lib/utils/chart_of_accounts.dart

import 'package:flutter/material.dart';

class Accounts {
  // 1️⃣ الأصول (Assets) - تبدأ بـ 1 - طبيعتها مدينة
  static const String cash = '1010';                      
  static const String inventory = '1020';                 
  static const String accountsReceivable = '1030';        
  static const String fixedAssets = '1040';               
  static const String accumulatedDepreciation = '1041';   

  // 2️⃣ الخصوم (Liabilities) - تبدأ بـ 2 - طبيعتها دائنة
  static const String accountsPayable = '2010';           
  static const String loans = '2020';                     

  // 3️⃣ حقوق الملكية (Equity) - تبدأ بـ 3 - طبيعتها دائنة
  static const String partnersCapital = '3010';           
  static const String partnersDrawings = '3020';          
  static const String openingBalanceEquity = '3099';      

  // 4️⃣ الإيرادات (Revenues) - تبدأ بـ 4 - طبيعتها دائنة
  static const String sales = '4010';                     
  static const String salesReturns = '4020';              
  static const String servicesRevenue = '4030';           
  static const String salesDiscount = '4040'; // 🔴 الخصم المسموح به (حساب عكسي)
  static const String otherIncome = '4050';               

  // 5️⃣ تكلفة المبيعات (COGS) - تبدأ بـ 5 - طبيعتها مدينة
  static const String cogs = '5010';                      

  // 6️⃣ المصروفات (Expenses) - تبدأ بـ 6 - طبيعتها مدينة
  static const String generalExpenses = '6010';           
  static const String depreciationExpense = '6020';       

  static const List<String> allAccountCodes = [
    cash, inventory, accountsReceivable, fixedAssets, accumulatedDepreciation,
    accountsPayable, loans,
    partnersCapital, partnersDrawings, openingBalanceEquity,
    sales, salesReturns, servicesRevenue, salesDiscount, otherIncome, // 🔴 ضفناه هنا
    cogs, generalExpenses, depreciationExpense,
  ];

  static String getAccountName(String code) {
    switch (code) {
      case cash: return 'الصندوق';
      case inventory: return 'المخزون';
      case accountsReceivable: return 'ذمم العملاء';
      case fixedAssets: return 'الأصول الثابتة';
      case accumulatedDepreciation: return 'مجمع الإهلاك';
      case accountsPayable: return 'ذمم الموردين';
      case loans: return 'قروض';
      case partnersCapital: return 'رأس مال الشركاء';
      case partnersDrawings: return 'مسحوبات الشركاء';
      case openingBalanceEquity: return 'حساب الأرصدة الافتتاحية';
      case sales: return 'إيرادات المبيعات';
      case salesReturns: return 'مردودات المبيعات';
      case servicesRevenue: return 'إيرادات الخدمات';
      case salesDiscount: return 'خصم مسموح به'; // 🔴 الاسم
      case otherIncome: return 'إيرادات أخرى';
      case cogs: return 'تكلفة البضاعة المباعة';
      case generalExpenses: return 'مصروفات عامة';
      case depreciationExpense: return 'مصروف الإهلاك';
      default: return 'حساب غير معروف';
    }
  }

  static bool isDebitAccount(String code) {
    if (code.startsWith('1') && code != accumulatedDepreciation) return true;
    if (code.startsWith('5') || code.startsWith('6')) return true;
    if (code == partnersDrawings) return true;
    if (code == salesReturns || code == salesDiscount) return true; // 🔴 عرفناه إنه مدين رغم إنه في الإيرادات
    return false; 
  }

  static Color getAccountColor(String code, BuildContext context) {
    if (code.startsWith('1')) return Colors.blue.shade600;           
    if (code.startsWith('2')) return Colors.red.shade600;            
    if (code.startsWith('3')) return Colors.green.shade600;          
    if (code.startsWith('4')) return Colors.purple.shade600;         
    if (code.startsWith('5') || code.startsWith('6')) return Colors.orange.shade600; 
    return Colors.grey.shade600;
  }

  static IconData getAccountIcon(String code) {
    if (code == cash) return Icons.account_balance_wallet;
    if (code == inventory) return Icons.inventory_2_outlined;
    if (code == accountsReceivable) return Icons.people_outline;
    if (code == accountsPayable) return Icons.people;
    if (code == sales) return Icons.sell_outlined;
    if (code == salesDiscount) return Icons.money_off; // 🔴 أيقونة للخصم
    if (code.startsWith('5') || code.startsWith('6')) return Icons.payments;
    if (code.startsWith('1')) return Icons.account_balance;
    if (code.startsWith('2')) return Icons.receipt_long;
    if (code.startsWith('3')) return Icons.business_center;
    if (code.startsWith('4')) return Icons.trending_up;
    return Icons.account_tree_outlined;
  }

  static String getAccountCategory(String code) {
    if (code.startsWith('1')) return 'أصول';
    if (code.startsWith('2')) return 'خصوم';
    if (code.startsWith('3')) return 'حقوق ملكية';
    if (code.startsWith('4')) return 'إيرادات';
    if (code.startsWith('5')) return 'تكلفة مبيعات';
    if (code.startsWith('6')) return 'مصروفات';
    return 'غير محدد';
  }

  static List<String> getAccountsByCategory(String category) {
    switch (category) {
      case 'أصول': return [cash, inventory, accountsReceivable, fixedAssets];
      case 'خصوم': return [accountsPayable, loans];
      case 'حقوق ملكية': return [partnersCapital, partnersDrawings, openingBalanceEquity];
      case 'إيرادات': return [sales, salesReturns, servicesRevenue, salesDiscount, otherIncome];
      case 'تكلفة مبيعات': return [cogs];
      case 'مصروفات': return [generalExpenses, depreciationExpense];
      default: return [];
    }
  }

  static bool isValidAccountCode(String code) {
    return allAccountCodes.contains(code);
  }
}