class Product {
  final String id;
  final String name;
  final String barcode;
  final String category;
  final String unit;
  final double costPrice; // HPP
  final double sellPrice;
  int stock;
  final int minStockAlert;
  final String imageUrl;
  final String supplier;

  Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.category,
    required this.unit,
    required this.costPrice,
    required this.sellPrice,
    required this.stock,
    this.minStockAlert = 5,
    required this.imageUrl,
    this.supplier = 'Distributor Utama',
  });

  double get profitPerUnit => sellPrice - costPrice;

  double get marginPercent => sellPrice > 0 ? (profitPerUnit / sellPrice) * 100 : 0;

  bool get isCriticalStock => stock <= minStockAlert;

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    String? category,
    String? unit,
    double? costPrice,
    double? sellPrice,
    int? stock,
    int? minStockAlert,
    String? imageUrl,
    String? supplier,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      costPrice: costPrice ?? this.costPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      stock: stock ?? this.stock,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      imageUrl: imageUrl ?? this.imageUrl,
      supplier: supplier ?? this.supplier,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'barcode': barcode,
    'category': category,
    'unit': unit,
    'costPrice': costPrice,
    'sellPrice': sellPrice,
    'stock': stock,
    'minStockAlert': minStockAlert,
    'imageUrl': imageUrl,
    'supplier': supplier,
  };

  /// Fungsi helper toleran untuk membaca harga jual & harga beli dari Firestore
  /// Jika harga < 1000 (misal: 24, 24.5, 23), dianggap dalam ribuan dan otomatis dikalikan 1000
  static double _parsePrice(dynamic val) {
    if (val == null) return 0.0;
    double price = 0.0;
    if (val is num) {
      price = val.toDouble();
    } else if (val is String) {
      price = double.tryParse(val.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    }
    // Jika harga < 1000 dan > 0, anggap dalam ribuan: kalikan 1000 saat tampil
    if (price > 0 && price < 1000) {
      price *= 1000;
    }
    return price;
  }

  static double _parseCost(dynamic val, double sellPrice) {
    if (val == null) {
      return (sellPrice * 0.85).roundToDouble();
    }
    double cost = 0.0;
    if (val is num) {
      cost = val.toDouble();
    } else if (val is String) {
      cost = double.tryParse(val.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    }
    if (cost > 0 && cost < 1000) {
      cost *= 1000;
    }
    if (cost <= 0 && sellPrice > 0) {
      cost = (sellPrice * 0.85).roundToDouble();
    }
    return cost;
  }

  static int _parseStock(dynamic val) {
    if (val == null) return 0;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? 0;
    return 0;
  }

  /// Factory toleran dari Map Firestore:
  /// Menggunakan doc['field'] ?? fallback, toleran int/double, jangan pakai doc.get() yang error jika field tidak ada
  factory Product.fromFirestore(Map<String, dynamic> doc, [String? docId]) {
    final id = (docId ?? doc['id'] ?? doc['productId'] ?? doc['sku'] ?? doc['barcode'] ?? '').toString();
    final name = (doc['name'] ?? doc['nama'] ?? doc['productName'] ?? doc['namaBarang'] ?? doc['title'] ?? 'Tanpa Nama').toString();
    final barcode = (doc['barcode'] ?? doc['kodeBarang'] ?? doc['code'] ?? doc['sku'] ?? id).toString();
    final category = (doc['category'] ?? doc['kategori'] ?? 'Kebutuhan Umum').toString();
    final unit = (doc['unit'] ?? doc['satuan'] ?? 'pcs').toString();
    final sellPrice = _parsePrice(doc['sellPrice'] ?? doc['harga'] ?? doc['price'] ?? doc['hargaJual'] ?? doc['sellingPrice']);
    final costPrice = _parseCost(doc['costPrice'] ?? doc['hpp'] ?? doc['hargaBeli'] ?? doc['cost'] ?? doc['buyPrice'], sellPrice);
    final stock = _parseStock(doc['stock'] ?? doc['stok'] ?? doc['qty'] ?? doc['quantity']);
    final minStockAlert = _parseStock(doc['minStockAlert'] ?? doc['minStock'] ?? doc['stokMinimum']);
    final imageUrl = (doc['imageUrl'] ?? doc['image'] ?? doc['gambar'] ?? doc['photo'] ?? doc['foto'] ?? '').toString();
    final supplier = (doc['supplier'] ?? doc['distributor'] ?? doc['pemasok'] ?? 'Distributor Utama').toString();

    return Product(
      id: id,
      name: name,
      barcode: barcode,
      category: category,
      unit: unit,
      costPrice: costPrice,
      sellPrice: sellPrice,
      stock: stock,
      minStockAlert: minStockAlert > 0 ? minStockAlert : 5,
      imageUrl: imageUrl,
      supplier: supplier,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) =>
      Product.fromFirestore(json, json['id']?.toString());
}

