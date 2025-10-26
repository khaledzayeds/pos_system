import 'package:flutter/material.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({Key? key}) : super(key: key);

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String selectedReport = 'المبيعات';
  String selectedFormat = 'Excel';
  DateTime? fromDate;
  DateTime? toDate;

  final List<String> reportTypes = [
    'المبيعات',
    'المشتريات',
    'أعمار الديون',
    'حركة المخزون',
    'الربحية والإحصائيات',
    'كشف حساب عميل',
    'كشف حساب مورد',
    'جرد المخزون',
  ];

  final List<String> exportFormats = ['Excel', 'PDF'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التصدير لإكسل/PDF'),
        backgroundColor: Colors.teal[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // عنوان رئيسي
              const Text(
                'تصدير التقارير',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'اختر نوع التقرير والصيغة والفترة الزمنية',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // اختيار نوع التقرير
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.description, color: Colors.teal),
                          SizedBox(width: 8),
                          Text('نوع التقرير',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedReport,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        items: reportTypes
                            .map((report) => DropdownMenuItem(
                                  value: report,
                                  child: Text(report),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedReport = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // اختيار صيغة التصدير
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.file_present, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('صيغة التصدير',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: exportFormats.map((format) {
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: ChoiceChip(
                                label: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    format,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: selectedFormat == format
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                                selected: selectedFormat == format,
                                selectedColor: Colors.teal,
                                onSelected: (selected) {
                                  setState(() {
                                    selectedFormat = format;
                                  });
                                },
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // اختيار الفترة الزمنية
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.date_range, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('الفترة الزمنية',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setState(() {
                                    fromDate = picked;
                                  });
                                }
                              },
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(fromDate == null
                                  ? 'من تاريخ'
                                  : '${fromDate!.day}/${fromDate!.month}/${fromDate!.year}'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setState(() {
                                    toDate = picked;
                                  });
                                }
                              },
                              icon: const Icon(Icons.calendar_today, size: 18),
                              label: Text(toDate == null
                                  ? 'إلى تاريخ'
                                  : '${toDate!.day}/${toDate!.month}/${toDate!.year}'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // زر التصدير
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'سيتم تصدير تقرير $selectedReport بصيغة $selectedFormat'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.file_download, size: 24),
                  label: const Text('تصدير الآن',
                      style: TextStyle(fontSize: 18)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
