// lib/providers/payments_provider.dart
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/payment.dart';
import '../database/hive_service.dart';

class PaymentsProvider extends ChangeNotifier {
  late Box _paymentsBox;
  List<Payment> _payments = [];
  bool _isLoading = false;

  PaymentsProvider() {
    _paymentsBox = HiveService.getBox(HiveService.paymentsBox);
    loadPayments();
  }

  List<Payment> get payments => _payments;
  bool get isLoading => _isLoading;

  void loadPayments() {
    _isLoading = true;
    notifyListeners();
    
    try {
      _payments = _paymentsBox.values.cast<Payment>().toList();
      _payments.sort((a, b) => b.date.compareTo(a.date));
    } catch (e) {
      debugPrint('Error loading payments: $e');
    }
    
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addPayment({
    required String personId,
    required String personName,
    required String type, // 'customer' أو 'supplier'
    required double amount,
    required String paymentMethod,
    String? notes,
  }) async {
    try {
      final payment = Payment(
        id: const Uuid().v4(),
        date: DateTime.now(),
        personId: personId,
        personName: personName,
        type: type,
        amount: amount,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      await _paymentsBox.put(payment.id, payment);
      _payments.add(payment);
      _payments.sort((a, b) => b.date.compareTo(a.date));
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding payment: $e');
      return false;
    }
  }

  Future<bool> deletePayment(String paymentId) async {
    try {
      await _paymentsBox.delete(paymentId);
      _payments.removeWhere((p) => p.id == paymentId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting payment: $e');
      return false;
    }
  }

  List<Payment> getPaymentsByPerson(String personId) {
    return _payments.where((p) => p.personId == personId).toList();
  }

  double getPersonBalance(String personId, String type) {
    double balance = 0;
    for (var payment in _payments.where((p) => p.personId == personId)) {
      balance += payment.amount;
    }
    return balance;
  }

  double getTotalPaymentsByType(String type) {
    return _payments
        .where((p) => p.type == type)
        .fold<double>(0, (sum, p) => sum + p.amount);
  }
}
