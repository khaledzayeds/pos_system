import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';

const _kBg      = Color(0xFFF3F8FB);
const _kSurface = Color(0xFFFFFFFF);
const _kBorder  = Color(0xFFDCE6EC);
const _kText1   = Color(0xFF37474F);

class PrinterSettingsScreen extends StatelessWidget {
  const PrinterSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('إعدادات الطباعة', style: TextStyle(color: _kText1, fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: Colors.white,
        foregroundColor: _kText1,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(color: _kSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: _kBorder)),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('تفعيل الطباعة التلقائية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text('طباعة الفاتورة بمجرد الضغط على حفظ', style: TextStyle(fontSize: 12)),
                  value: settings.enablePrinter,
                  activeColor: Colors.teal,
                  onChanged: (value) {
                    context.read<SettingsProvider>().saveSettings(enablePrinter: value);
                  },
                ),
                if (settings.enablePrinter) ...[
                  const Divider(height: 1, color: _kBorder),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: DropdownButtonFormField<String>(
                      value: settings.printerModel,
                      decoration: InputDecoration(
                        labelText: 'بروتوكول الطابعة',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'ESC/POS', child: Text('ESC/POS (طابعات ريسيت)')),
                        DropdownMenuItem(value: 'PDF', child: Text('Microsoft Print to PDF')),
                      ],
                      onChanged: (value) {
                        if (value != null) context.read<SettingsProvider>().saveSettings(printerModel: value);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: DropdownButtonFormField<String>(
                      value: settings.paperSize,
                      decoration: InputDecoration(
                        labelText: 'حجم الورق',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: '80mm', child: Text('80mm (الكاشير العادي)')),
                        DropdownMenuItem(value: '58mm', child: Text('58mm (الكاشير الصغير)')),
                        DropdownMenuItem(value: 'A4', child: Text('A4 (طابعات المكاتب)')),
                      ],
                      onChanged: (value) {
                        if (value != null) context.read<SettingsProvider>().saveSettings(paperSize: value);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}