class Partner {
  String id;
  String name;
  double managementPercent;
  double profitPercent;
  bool isManager;
  DateTime createdAt;
  double capitalBalance;
  double accumulatedProfit; // ← جديد: الأرباح المتراكمة

  Partner({
    required this.id,
    required this.name,
    this.managementPercent = 0,
    required this.profitPercent,
    this.isManager = false,
    required this.createdAt,
    this.capitalBalance = 0.0,
    this.accumulatedProfit = 0.0, // ← جديد
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'managementPercent': managementPercent,
        'profitPercent': profitPercent,
        'isManager': isManager,
        'createdAt': createdAt.toIso8601String(),
        'capitalBalance': capitalBalance,
        'accumulatedProfit': accumulatedProfit, // ← جديد
      };

  factory Partner.fromJson(Map<String, dynamic> map) => Partner(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        managementPercent: _toDouble(map['managementPercent']),
        profitPercent: _toDouble(map['profitPercent']),
        isManager: map['isManager'] == true,
        createdAt: map['createdAt'] != null
            ? DateTime.tryParse(map['createdAt'].toString()) ??
                DateTime.now()
            : DateTime.now(),
        capitalBalance: _toDouble(map['capitalBalance']),
        accumulatedProfit: _toDouble(map['accumulatedProfit']), // ← جديد
      );

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }
}
