import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class SettingsProvider with ChangeNotifier {
  String _companyName = '';
  String _companyAddress = '';
  String _companyPhone = '';
  String? _logoPath;
  String _currency = 'ج';
  String _printerName = 'Microsoft Print to PDF';
  String _userName = 'المستخدم'; 
  String _defaultNotes = 'برجاء مراجعة البضاعة قبل مغادرة المكان\nفي حالة المرتجع أو الاستبدال يتم خصم 10% من قيمة المنتج';
  
  // ── إضافات الطابعة الجديدة ──
  bool _enablePrinter = false;
  String _printerModel = 'ESC/POS';
  String _paperSize = '80mm';

  String get companyName => _companyName;
  String get companyAddress => _companyAddress;
  String get companyPhone => _companyPhone;
  String? get logoPath => _logoPath;
  String get currency => _currency;
  String get printerName => _printerName;
  String get userName => _userName; 
  String get defaultNotes => _defaultNotes; 
  
  // ── Getters الطابعة ──
  bool get enablePrinter => _enablePrinter;
  String get printerModel => _printerModel;
  String get paperSize => _paperSize;

  Future<void> loadSettings() async {
    final box = await Hive.openBox('app_settings');
    _companyName = box.get('companyName', defaultValue: 'اسم الشركة');
    _companyAddress = box.get('companyAddress', defaultValue: '');
    _companyPhone = box.get('companyPhone', defaultValue: '');
    _logoPath = box.get('logoPath');
    _currency = box.get('currency', defaultValue: 'ج');
    _printerName = box.get('printerName', defaultValue: 'Microsoft Print to PDF');
    _userName = box.get('userName', defaultValue: 'المستخدم'); 
    _defaultNotes = box.get('defaultNotes', defaultValue: 'برجاء مراجعة البضاعة قبل مغادرة المكان\nفي حالة المرتجع أو الاستبدال يتم خصم 10% من قيمة المنتج');
    
    // ── تحميل إعدادات الطابعة ──
    _enablePrinter = box.get('enablePrinter', defaultValue: false);
    _printerModel = box.get('printerModel', defaultValue: 'ESC/POS');
    _paperSize = box.get('paperSize', defaultValue: '80mm');

    notifyListeners();
  }

  Future<void> saveSettings({
    String? companyName,
    String? companyAddress,
    String? companyPhone,
    String? logoPath,
    String? currency,
    String? printerName,
    String? userName, 
    String? defaultNotes, 
    bool? enablePrinter,
    String? printerModel,
    String? paperSize,
  }) async {
    final box = await Hive.openBox('app_settings');

    if (companyName != null) { _companyName = companyName; await box.put('companyName', companyName); }
    if (companyAddress != null) { _companyAddress = companyAddress; await box.put('companyAddress', companyAddress); }
    if (companyPhone != null) { _companyPhone = companyPhone; await box.put('companyPhone', companyPhone); }
    if (logoPath != null) { _logoPath = logoPath; await box.put('logoPath', logoPath); }
    if (currency != null) { _currency = currency; await box.put('currency', currency); }
    if (printerName != null) { _printerName = printerName; await box.put('printerName', printerName); }
    if (userName != null) { _userName = userName; await box.put('userName', userName); }
    if (defaultNotes != null) { _defaultNotes = defaultNotes; await box.put('defaultNotes', defaultNotes); }
    
    // ── حفظ إعدادات الطابعة ──
    if (enablePrinter != null) { _enablePrinter = enablePrinter; await box.put('enablePrinter', enablePrinter); }
    if (printerModel != null) { _printerModel = printerModel; await box.put('printerModel', printerModel); }
    if (paperSize != null) { _paperSize = paperSize; await box.put('paperSize', paperSize); }

    notifyListeners();
  }

  Future<void> removeLogo() async {
    final box = await Hive.openBox('app_settings');
    _logoPath = null;
    await box.delete('logoPath');
    notifyListeners();
  }
}