import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class SettingsProvider with ChangeNotifier {
  String _companyName = '';
  String _companyAddress = '';
  String _companyPhone = '';
  String? _logoPath;
  String _currency = 'ج';

  String get companyName => _companyName;
  String get companyAddress => _companyAddress;
  String get companyPhone => _companyPhone;
  String? get logoPath => _logoPath;
  String get currency => _currency;

  // تحميل الإعدادات من Hive
  Future<void> loadSettings() async {
    final box = await Hive.openBox('app_settings');
    _companyName = box.get('companyName', defaultValue: 'اسم الشركة');
    _companyAddress = box.get('companyAddress', defaultValue: '');
    _companyPhone = box.get('companyPhone', defaultValue: '');
    _logoPath = box.get('logoPath');
    _currency = box.get('currency', defaultValue: 'ج');
    notifyListeners();
  }

  // حفظ الإعدادات في Hive
  Future<void> saveSettings({
    String? companyName,
    String? companyAddress,
    String? companyPhone,
    String? logoPath,
    String? currency,
  }) async {
    final box = await Hive.openBox('app_settings');

    if (companyName != null) {
      _companyName = companyName;
      await box.put('companyName', companyName);
    }
    if (companyAddress != null) {
      _companyAddress = companyAddress;
      await box.put('companyAddress', companyAddress);
    }
    if (companyPhone != null) {
      _companyPhone = companyPhone;
      await box.put('companyPhone', companyPhone);
    }
    if (logoPath != null) {
      _logoPath = logoPath;
      await box.put('logoPath', logoPath);
    }
    if (currency != null) {
      _currency = currency;
      await box.put('currency', currency);
    }

    notifyListeners();
  }

  // حذف الشعار
  Future<void> removeLogo() async {
    final box = await Hive.openBox('app_settings');
    _logoPath = null;
    await box.delete('logoPath');
    notifyListeners();
  }
}
