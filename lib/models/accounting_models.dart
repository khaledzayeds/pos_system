// lib/models/accounting_models.dart
import 'package:hive/hive.dart';
// ضيف الكلاس ده هنا
class AccountType {
  static const String asset = 'asset';
  static const String liability = 'liability';
  static const String equity = 'equity';
  static const String revenue = 'revenue';
  static const String expense = 'expense';
}
// ─── 1. موديل الحساب (Account) ───
class Account extends HiveObject {
  final String id;           // كود الحساب (مثال: 1010، 2010)
  final String name;         // اسم الحساب (الصندوق، ذمم موردين)
  final String type;         // نوع الحساب (أصول، خصوم، إيرادات، مصروفات، حقوق ملكية)
  final bool isSystem;       // هل هو حساب أساسي لا يمكن حذفه؟
  final String? parentId;    // لو هو حساب فرعي من حساب رئيسي
  final String? notes;

  

  Account({
    required this.id,
    required this.name,
    required this.type,
    this.isSystem = false,
    this.parentId,
    this.notes,
  });
}

// ─── 2. سطر القيد (Journal Entry Line) ───
// ده بيمثل طرف واحد من القيد (إما مدين أو دائن)
class JournalEntryLine {
  final String accountId;    // كود الحساب اللي هيتأثر
  final double debit;        // مدين (عليه)
  final double credit;       // دائن (له)
  final String? partyId;     // كود العميل أو المورد (عشان كشف الحساب)
  final String? note;        // ملاحظة على السطر ده

  JournalEntryLine({
    required this.accountId,
    this.debit = 0.0,
    this.credit = 0.0,
    this.partyId,
    this.note,
  });
}

// ─── 3. قيد اليومية (Journal Entry) ───
// ده القيد المزدوج الكامل اللي بيوزن العملية
class JournalEntry extends HiveObject {
  final String id;
  final DateTime date;
  final String referenceType; // نوع العملية (sale, purchase, receipt, payment, expense)
  final String referenceId;   // كود الفاتورة أو السند المربوط بيه
  final String description;   // شرح القيد بشكل عام
  final List<JournalEntryLine> lines; // أطراف القيد (لازم مجموع المدين = الدائن)
  final DateTime createdAt;

  JournalEntry({
    required this.id,
    required this.date,
    required this.referenceType,
    required this.referenceId,
    required this.description,
    required this.lines,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // دالة تتأكد إن القيد موزون (مجموع المدين = مجموع الدائن)
  bool get isBalanced {
    double totalDebit = lines.fold(0.0, (sum, line) => sum + line.debit);
    double totalCredit = lines.fold(0.0, (sum, line) => sum + line.credit);
    // بنستخدم الفرق البسيط جداً عشان نتفادى مشاكل تقريب الكسور في البرمجة
    return (totalDebit - totalCredit).abs() < 0.01;
  }
}