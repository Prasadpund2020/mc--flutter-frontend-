/// Product catalog, unit templates, and stock ledger models (`/api/v1/products/*`).
class ProductUnit {
  const ProductUnit({
    required this.id,
    required this.name,
    this.img = '',
    this.screenName = '',
    this.placeholder = '',
    this.returnBottle = false,
    this.professionType = 'water',
    this.gst = 0,
  });

  final int id;
  final String name;
  final String img;
  final String screenName;
  final String placeholder;
  final bool returnBottle;
  final String professionType;
  final num gst;

  factory ProductUnit.fromJson(Map<String, dynamic> json) {
    return ProductUnit(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      img: (json['img'] as String?) ?? '',
      screenName: (json['screenName'] as String?) ?? '',
      placeholder: (json['placeholder'] as String?) ?? '',
      returnBottle: json['returnBottle'] == true,
      professionType: (json['professionType'] as String?) ?? 'water',
      gst: (json['gst'] as num?) ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ProductUnit && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class VendorProduct {
  const VendorProduct({
    required this.id,
    required this.name,
    required this.unit,
    required this.unitId,
    required this.rate,
    this.mrp = 0,
    this.currentStock = 0,
    this.stockDate,
    this.defaultProduct = false,
    this.cantDelete = false,
    this.status = 'active',
    this.todayEmptyCans = 0,
  });

  final int id;
  final String name;
  final String unit;
  final int unitId;
  final num rate;
  final num mrp;
  final int currentStock;
  final String? stockDate;
  final bool defaultProduct;
  final bool cantDelete;
  final String status;
  final int todayEmptyCans;

  bool get isActive => status != 'suspend';

  factory VendorProduct.fromJson(Map<String, dynamic> json) {
    return VendorProduct(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      unit: (json['unit'] as String?) ?? '',
      unitId: (json['unitId'] as num?)?.toInt() ?? 0,
      rate: (json['rate'] as num?) ?? 0,
      mrp: (json['mrp'] as num?) ?? 0,
      currentStock: (json['currentStock'] as num?)?.toInt() ?? 0,
      stockDate: json['stockDate'] as String?,
      defaultProduct: json['defaultProduct'] == true,
      cantDelete: json['cantDelete'] == true,
      status: (json['status'] as String?) ?? 'active',
      todayEmptyCans: (json['todayEmptyCans'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is VendorProduct && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class ProductsListResult {
  const ProductsListResult({
    required this.active,
    required this.suspended,
    required this.totalActiveProducts,
    required this.totalStock,
  });

  final List<VendorProduct> active;
  final List<VendorProduct> suspended;
  final int totalActiveProducts;
  final int totalStock;

  factory ProductsListResult.fromJson(Map<String, dynamic> json) {
    final activeList = (json['active'] as List<dynamic>? ?? const [])
        .map((e) => VendorProduct.fromJson(e as Map<String, dynamic>))
        .toList();
    final suspendedList = (json['suspended'] as List<dynamic>? ?? const [])
        .map((e) => VendorProduct.fromJson(e as Map<String, dynamic>))
        .toList();
    final summary = json['summary'] as Map<String, dynamic>? ?? const {};

    return ProductsListResult(
      active: activeList,
      suspended: suspendedList,
      totalActiveProducts:
          (summary['totalActiveProducts'] as num?)?.toInt() ?? activeList.length,
      totalStock: (summary['totalStock'] as num?)?.toInt() ?? 0,
    );
  }
}

class StockHistoryEntry {
  final String kind;
  const StockHistoryEntry({
    this.kind = 'movement',
    required this.id,
    required this.productId,
    required this.stock,
    this.stockDate,
    this.datetime,
  });

  final int id;
  final int productId;
  final int stock;
  final String? stockDate;
  final String? datetime;

  factory StockHistoryEntry.fromJson(Map<String, dynamic> json) {
    return StockHistoryEntry(
      kind: json['kind'] as String? ?? 'legacy',
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      stockDate: json['stockDate'] as String?,
      datetime: json['datetime'] as String?,
    );
  }
}

class ProductStockHistory {
  const ProductStockHistory({
    required this.productId,
    required this.currentStock,
    required this.totalAddedStock,
    required this.entries,
  });

  final int productId;
  final int currentStock;
  final int totalAddedStock;
  final List<StockHistoryEntry> entries;

  factory ProductStockHistory.fromJson(Map<String, dynamic> json) {
    return ProductStockHistory(
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      currentStock: (json['currentStock'] as num?)?.toInt() ?? 0,
      totalAddedStock: (json['totalAddedStock'] as num?)?.toInt() ?? 0,
      entries: (json['entries'] as List<dynamic>? ?? const [])
          .map((e) => StockHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
