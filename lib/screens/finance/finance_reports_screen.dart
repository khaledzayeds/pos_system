// lib/screens/finance/finance_reports_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/payments_provider.dart';
import '../../models/payment.dart';

class FinanceReportsScreen extends StatefulWidget {
  const FinanceReportsScreen({super.key});

  @override
  State<FinanceReportsScreen> createState() => _FinanceReportsScreenState();
}

class _FinanceReportsScreenState extends State<FinanceReportsScreen> {
  DateTime? _from;
  DateTime? _to;
  String? _method;
  String? _type;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقارير المالية'),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: Consumer<PaymentsProvider>(
        builder: (context, payments, _) {
          final filtered = payments.filter(
            from: _from,
            to: _to,
            method: _method,
            type: _type,
          );

          final totals = payments.totalsForPeriod(
            from: _from,
            to: _to,
            method: _method,
          );

          return Column(
            children: [
              _buildFilters(context),
              const SizedBox(height: 8),
              _buildTotalsCards(totals),
              const SizedBox(height: 16),
              Expanded(
                child: _buildReportList(filtered),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.start,
        children: [
          _dateChip('من', _from, () => _pickDate(true)),
          _dateChip('إلى', _to, () => _pickDate(false)),
          _filterChip(
            'الطريقة',
            _method,
            [
              const DropdownMenuItem(value: null, child: Text('الكل')),
              const DropdownMenuItem(value: 'cash', child: Text('نقدي')),
              const DropdownMenuItem(value: 'bank', child: Text('بنك')),
            ],
            (v) => setState(() => _method = v),
          ),
          _filterChip(
            'النوع',
            _type,
            [
              const DropdownMenuItem(value: null, child: Text('الكل')),
              const DropdownMenuItem(value: 'receipt', child: Text('قبض')),
              const DropdownMenuItem(value: 'payment', child: Text('صرف')),
            ],
            (v) => setState(() => _type = v),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _from = null;
              _to = null;
              _method = null;
              _type = null;
            }),
            icon: const Icon(Icons.clear, size: 18, color: Colors.red),
            label: const Text('مسح', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _exportReport,
            icon: Icon(Icons.file_download, size: 18, color: Colors.teal.shade700),
            label: Text('تصدير', style: TextStyle(color: Colors.teal.shade700)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.teal.shade700),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalsCards(Map<String, double> totals) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _totalCard(
              'إجمالي القبض',
              totals['in'] ?? 0,
              Colors.green,
              Icons.arrow_downward,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _totalCard(
              'إجمالي الصرف',
              totals['out'] ?? 0,
              Colors.red,
              Icons.arrow_upward,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _totalCard(
              'الصافي',
              totals['net'] ?? 0,
              Colors.blue,
              Icons.account_balance_wallet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalCard(String title, double value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${value.toStringAsFixed(2)} ج',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportList(List<Payment> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'لا توجد حركات في هذه الفترة',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final p = items[i];
        final isReceipt = p.type == Payment.typeReceipt;
        final accentColor = isReceipt ? Colors.green : Colors.red;
        
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade200,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: accentColor.withOpacity(0.15),
              child: Icon(
                isReceipt ? Icons.arrow_downward : Icons.arrow_upward,
                color: accentColor,
                size: 20,
              ),
            ),
            title: Text(
              '${isReceipt ? 'قبض' : 'صرف'} - ${p.method == 'cash' ? 'نقدي' : 'بنك'}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.grey.shade800,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  _formatDate(p.date),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                if (p.note != null && p.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      p.note!,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            trailing: Text(
              '${p.amount.toStringAsFixed(2)} ج',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _dateChip(String label, DateTime? date, VoidCallback onTap) {
    final text = date == null
        ? 'اختر'
        : DateFormat('yyyy-MM-dd').format(date);
    return ActionChip(
      label: Text('$label: $text', style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: Colors.white,
      side: BorderSide(color: Colors.teal.shade300),
    );
  }

  Widget _filterChip(
    String label,
    String? value,
    List<DropdownMenuItem<String?>> items,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.teal.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 12)),
          DropdownButton<String?>(
            value: value,
            underline: const SizedBox.shrink(),
            items: items,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
            isDense: true,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isFrom) {
          _from = picked;
        } else {
          _to = picked;
        }
      });
    }
  }

  void _exportReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('سيتم تصدير التقرير قريباً'),
        backgroundColor: Colors.teal,
      ),
    );
  }

  String _formatDate(DateTime d) =>
      DateFormat('yyyy-MM-dd hh:mm a').format(d);
}
