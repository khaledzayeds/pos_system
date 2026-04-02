import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/asset.dart';

class AssetsProvider extends ChangeNotifier {
  late Box<Asset> _assetsBox;
  bool _initialized = false;

  List<Asset> get assets {
    if (!_initialized) return [];
    try {
      return _assetsBox.values
          .toList()
        ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
    } catch (e) {
      debugPrint('❌ Error loading assets: $e');
      return [];
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      _assetsBox = Hive.box<Asset>('assets');
      _initialized = true;
      debugPrint('✅ AssetsProvider initialized with ${_assetsBox.length} items');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error initializing assets: $e');
    }
  }

  // ─── إضافة أصل جديد ───
  Future<bool> addAsset({
    required String name,
    required double cost,
    required int usefulLifeMonths,
    required DateTime purchaseDate,
    String? notes,
    String? category,
  }) async {
    if (!_initialized) await init();
    try {
      final asset = Asset(
        id:               const Uuid().v4(),
        name:             name,
        cost:             cost,
        usefulLifeMonths: usefulLifeMonths,
        purchaseDate:     purchaseDate,
        notes:            notes,
        category:         category,
      );
      await _assetsBox.put(asset.id, asset);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Error adding asset: $e');
      return false;
    }
  }

  // ─── حذف أصل ───
  Future<bool> deleteAsset(String id) async {
    if (!_initialized) await init();
    try {
      await _assetsBox.delete(id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Error deleting asset: $e');
      return false;
    }
  }

  // ─── إجمالي الإهلاك الشهري لكل الأصول النشطة ───
  double get totalMonthlyDepreciation {
    return assets
        .where((a) => !a.isFullyDepreciated)
        .fold(0.0, (sum, a) => sum + a.monthlyDepreciation);
  }

  // ─── إجمالي الإهلاك في فترة معينة (للتقارير) ───
  double getTotalDepreciationInRange(DateTime from, DateTime to) {
    return assets.fold(
      0.0,
      (sum, a) => sum + a.depreciationInRange(from, to),
    );
  }

  // ─── إجمالي تكلفة الأصول ───
  double get totalCost =>
      assets.fold(0.0, (sum, a) => sum + a.cost);

  // ─── إجمالي القيمة الدفترية الحالية ───
  double get totalBookValue =>
      assets.fold(0.0, (sum, a) => sum + a.bookValue);

  // ─── إجمالي الإهلاك المتراكم ───
  double get totalAccumulatedDepreciation =>
      assets.fold(0.0, (sum, a) => sum + a.accumulatedDepreciation);

  // ─── مسح كل الأصول ───
  Future<void> clear() async {
    if (!_initialized) await init();
    try {
      await _assetsBox.clear();
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error clearing assets: $e');
    }
  }
}
