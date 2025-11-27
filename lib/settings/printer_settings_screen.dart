import 'package:flutter/material.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({Key? key}) : super(key: key);

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  bool _enablePrinter = false;
  String _printerModel = 'ESC/POS';
  String _paperSize = '80mm';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الطباعة'),
        backgroundColor: Colors.purple[700],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ✅ تفعيل الطابعة
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('تفعيل الطابعة'),
                    value: _enablePrinter,
                    onChanged: (value) {
                      setState(() => _enablePrinter = value);
                    },
                  ),
                ],
              ),
            ),
          ),

          if (_enablePrinter) ...[
            const SizedBox(height: 16),

            // ✅ نموذج الطابعة
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: _printerModel,
                  decoration: const InputDecoration(
                    labelText: 'نموذج الطابعة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ESC/POS', child: Text('ESC/POS')),
                    DropdownMenuItem(value: 'Star', child: Text('Star Micronics')),
                    DropdownMenuItem(value: 'Thermal', child: Text('Thermal Printer')),
                  ],
                  onChanged: (value) {
                    setState(() => _printerModel = value ?? 'ESC/POS');
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ✅ حجم الورقة
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: _paperSize,
                  decoration: const InputDecoration(
                    labelText: 'حجم الورقة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '80mm', child: Text('80mm')),
                    DropdownMenuItem(value: '58mm', child: Text('58mm')),
                    DropdownMenuItem(value: 'A4', child: Text('A4')),
                  ],
                  onChanged: (value) {
                    setState(() => _paperSize = value ?? '80mm');
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
