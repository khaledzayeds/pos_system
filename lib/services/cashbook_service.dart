// lib/services/cashbook_service.dart
import 'package:hive_flutter/hive_flutter.dart';
import '../models/expense.dart';
import '../models/invoice.dart';
import '../models/payment.dart';

class CashbookService {
  static List<CashbookEntry> getCashbookEntries() {
    final List<CashbookEntry> entries = [];

    try {
      final invoicesBox = Hive.box('invoices');
      for (var inv in invoicesBox.values) {
        if (inv is Invoice) {
          entries.add(CashbookEntry(
            date: inv.date,
            description: inv.type == 'نقدي' 
                ? 'مبيعات - ${inv.customerName ?? "بدون اسم"}'
                : 'مشتريات - ${inv.customerName ?? "بدون اسم"}',
            amount: inv.total,
            type: inv.type == 'نقدي' ? 'receipt' : 'payout',
          ));
        }
      }
    } catch (e) {
      print('Error: $e');
    }

    try {
      final paymentsBox = Hive.box<Payment>('payments');
      for (var payment in paymentsBox.values) {
        entries.add(CashbookEntry(
          date: payment.date,
          description: payment.note ?? (payment.type == 'receipt' ? 'قبض' : 'صرف'),
          amount: payment.amount,
          type: payment.type,
        ));
      }
    } catch (e) {
      print('Error: $e');
    }
    // في getCashbookEntries
try {
  final expensesBox = Hive.box<Expense>('expenses');
  for (var expense in expensesBox.values) {
    entries.add(CashbookEntry(
      date: expense.date,
      description: 'مصروف - ${expense.category}',
      amount: expense.amount,
      type: 'payout',
    ));
  }
} catch (e) {
  print('Error: $e');
}

    entries.sort((a, b) => a.date.compareTo(b.date));
    return entries;
  }

  static double calculateCashBalance() {
    double balance = 0;

    try {
      final invoicesBox = Hive.box('invoices');
      for (var inv in invoicesBox.values) {
        if (inv is Invoice) {
          if (inv.type == 'نقدي') {
            balance += inv.total;
          } else {
            balance -= inv.total;
          }
        }
      }
    } catch (e) {
      print('Error: $e');
    }

    try {
      final paymentsBox = Hive.box<Payment>('payments');
      for (var payment in paymentsBox.values) {
        if (payment.type == 'receipt') {
          balance += payment.amount;
        } else if (payment.type == 'payout') {
          balance -= payment.amount;
        }
      }
    } catch (e) {
      print('Error: $e');
    }
    try {
  final expensesBox = Hive.box<Expense>('expenses');
  for (var expense in expensesBox.values) {
    balance -= expense.amount;
  }
} catch (e) {
  print('Error: $e');
}

    return balance;
  }
}

class CashbookEntry {
  final DateTime date;
  final String description;
  final double amount;
  final String type;

  CashbookEntry({
    required this.date,
    required this.description,
    required this.amount,
    required this.type,
  });
}
