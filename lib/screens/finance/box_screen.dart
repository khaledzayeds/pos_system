import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/box_provider.dart';

class BoxScreen extends StatelessWidget {
  const BoxScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الصندوق'),
        backgroundColor: Colors.green[700],
      ),
      body: Consumer<BoxProvider>(
        builder: (context, boxProvider, child) {
          final balance = boxProvider.currentBalance;
          final transactions = boxProvider.transactions;

          return Column(
            children: [
              // 💰 كارت الرصيد
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade600, Colors.green.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.account_balance_wallet, size: 48, color: Colors.white),
                    const SizedBox(height: 12),
                    const Text(
                      'رصيد الصندوق',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${balance.toStringAsFixed(2)} ج',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildActionButton(
                          icon: Icons.add,
                          label: 'إيداع',
                          onTap: () => _showAddMoneyDialog(context, 'in'),
                        ),
                        _buildActionButton(
                          icon: Icons.remove,
                          label: 'سحب',
                          onTap: () => _showAddMoneyDialog(context, 'out'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 📋 قائمة الحركات
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الحركات الأخيرة',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${transactions.length} حركة',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: transactions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox, size: 80, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'لا توجد حركات',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final transaction = transactions[index];
                          final isIncome = transaction.type == 'in';
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isIncome
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                child: Icon(
                                  isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isIncome ? Colors.green : Colors.red,
                                ),
                              ),
                              title: Text(
                                _getSourceLabel(transaction.source),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                DateFormat('dd/MM/yyyy - hh:mm a').format(transaction.date),
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              ),
                              trailing: Text(
                                '${isIncome ? '+' : '-'}${transaction.amount.toStringAsFixed(2)} ج',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isIncome ? Colors.green : Colors.red,
                                ),
                              ),
                              onLongPress: () => _showDeleteDialog(context, transaction.id),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  String _getSourceLabel(String source) {
    const Map<String, String> labels = {
      'sale': 'مبيعات',
      'purchase': 'مشتريات',
      'expense': 'مصروف',
      'payment': 'دفعة',
      'manual': 'يدوي',
      'transfer': 'تحويل',
    };
    return labels[source] ?? source;
  }

  // ✅ Dialog مبسطة وسريعة
  void _showAddMoneyDialog(BuildContext context, String type) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(type == 'in' ? 'إيداع' : 'سحب'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '0.00',
                  labelText: 'المبلغ',
                  border: OutlineInputBorder(),
                  prefixText: 'ج ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة',
                  border: OutlineInputBorder(),
                  hintText: 'اختياري',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => _handleAddTransaction(context, ctx, type, amountController, noteController),
            style: ElevatedButton.styleFrom(
              backgroundColor: type == 'in' ? Colors.green : Colors.red,
            ),
            child: const Text('تم', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAddTransaction(
    BuildContext screenContext,
    BuildContext dialogContext,
    String type,
    TextEditingController amountController,
    TextEditingController noteController,
  ) async {
    final amountText = amountController.text.trim();
    
    if (amountText.isEmpty) {
      _showErrorSnackBar(screenContext, 'الرجاء إدخال المبلغ');
      return;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      _showErrorSnackBar(screenContext, 'الرجاء إدخال رقم صحيح');
      return;
    }

    try {
      final provider = screenContext.read<BoxProvider>();
      final success = await provider.addTransaction(
        type: type,
        amount: amount,
        source: 'manual',
        note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
      );

      if (screenContext.mounted) {
        Navigator.pop(dialogContext);
        
        if (success) {
          _showSuccessSnackBar(
            screenContext,
            'تم ${type == 'in' ? 'الإيداع' : 'السحب'} بنجاح ✅',
          );
        } else {
          _showErrorSnackBar(screenContext, 'فشلت العملية');
        }
      }
    } catch (e) {
      _showErrorSnackBar(screenContext, 'خطأ: $e');
    }
  }

  void _showDeleteDialog(BuildContext context, String transactionId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف'),
        content: const Text('هل تريد حذف هذه الحركة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = context.read<BoxProvider>();
              await provider.deleteTransaction(transactionId);
              if (context.mounted) {
                Navigator.pop(ctx);
                _showSuccessSnackBar(context, 'تم الحذف ✅');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
