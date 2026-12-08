import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/transaction.dart';
import '../models/store_profile.dart';
import '../models/printer_settings.dart';

class PosProvider extends ChangeNotifier {
  List<Product> _products = [];
  final List<CartItem> _cart = [];
  List<PosTransaction> _transactions = [];

  String _selectedCategory = 'Semua';
  String _searchQuery = '';

  // Checkout states
  String _selectedPaymentMethod = 'Tunai'; // 'Tunai', 'QRIS', 'Transfer'
  double _cashPaid = 100000;
  bool _includePlastic = true;
  final double _plasticFee = 500;

  // Settings
  StoreProfile _storeProfile = StoreProfile();
  PrinterSettings _printerSettings = PrinterSettings();

  // Active transaction for receipt screen
  PosTransaction? _lastCompletedTransaction;

  // Analytics filter
  String _analyticsTimeFilter = 'Hari Ini'; // 'Hari Ini', '7 Hari', 'Bulan Ini', 'Semua'

  // Favorites & Voucher UI state
  final Set<String> _favoriteIds = {};
  String? _activeVoucherCode;

  PosProvider() {
    _initData();
  }

  // Getters
  List<Product> get products => _products;
  List<CartItem> get cart => _cart;
  List<PosTransaction> get transactions => _transactions;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  Set<String> get favoriteIds => _favoriteIds;
  List<Product> get favoriteProducts =>
      _products.where((p) => _favoriteIds.contains(p.id)).toList();
  bool isFavorite(String productId) => _favoriteIds.contains(productId);
  String? get activeVoucherCode => _activeVoucherCode;
  String get selectedPaymentMethod => _selectedPaymentMethod;
  double get cashPaid => _cashPaid;
  bool get includePlastic => _includePlastic;
  double get plasticFee => _plasticFee;
  StoreProfile get storeProfile => _storeProfile;
  PrinterSettings get printerSettings => _printerSettings;
  PosTransaction? get lastCompletedTransaction => _lastCompletedTransaction;
  String get analyticsTimeFilter => _analyticsTimeFilter;

  // Category list
  final List<String> categories = [
    'Semua',
    'Sembako & Beras',
    'Minuman Dingin',
    'Rokok & Snack',
    'Bumbu & Dapur',
    'Kebutuhan Umum',
  ];

  // Helper pencocokan kategori yang fleksibel
  bool _matchCategory(String productCat, String selectedCat) {
    if (selectedCat == 'Semua') return true;
    final pCat = productCat.toLowerCase().trim();
    final sCat = selectedCat.toLowerCase().trim();
    if (pCat == sCat) return true;
    if (sCat.contains('&')) {
      final parts = sCat.split('&').map((e) => e.trim()).toList();
      return parts.any((part) => pCat.contains(part) || part.contains(pCat));
    }
    return pCat.contains(sCat) || sCat.contains(pCat);
  }

  // Filtered Products
  List<Product> get filteredProducts {
    final q = _searchQuery.toLowerCase().trim();
    final qNoSpaces = q.replaceAll(RegExp(r'\s+'), '');
    final qDigits = q.replaceAll(RegExp(r'\D'), '');
    final qTrimZero = qDigits.replaceFirst(RegExp(r'^0+'), '');

    bool matchProduct(Product p) {
      if (q.isEmpty) return true;

      // 1. Direct contains check
      if (p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.barcode.toLowerCase().contains(q) ||
          p.supplier.toLowerCase().contains(q) ||
          p.id.toLowerCase().contains(q)) {
        return true;
      }

      // 2. Spaces/dashes tolerance
      if (qNoSpaces.isNotEmpty) {
        final pbClean = p.barcode.toLowerCase().replaceAll(RegExp(r'\s+'), '');
        if (pbClean.contains(qNoSpaces) || qNoSpaces.contains(pbClean)) {
          return true;
        }
      }

      // 3. Numeric barcode matching with leading zero tolerance
      if (qDigits.isNotEmpty) {
        final pbDigits = p.barcode.replaceAll(RegExp(r'\D'), '');
        if (pbDigits.isNotEmpty) {
          if (pbDigits == qDigits || pbDigits.contains(qDigits) || qDigits.contains(pbDigits)) {
            return true;
          }
          final pbTrimZero = pbDigits.replaceFirst(RegExp(r'^0+'), '');
          if (qTrimZero.isNotEmpty &&
              (pbTrimZero == qTrimZero || pbTrimZero.contains(qTrimZero) || qTrimZero.contains(pbTrimZero))) {
            return true;
          }
        }
      }

      return false;
    }

    return _products.where((p) {
      if (!matchProduct(p)) return false;

      if (_selectedCategory == 'Semua') return true;

      // If search query is empty, filter by selected category
      if (q.isEmpty) {
        return _matchCategory(p.category, _selectedCategory);
      }

      // If searching with text, check if selected category has matching products
      final hasMatchInSelected = _products.any((item) =>
          _matchCategory(item.category, _selectedCategory) && matchProduct(item));

      if (hasMatchInSelected) {
        return _matchCategory(p.category, _selectedCategory);
      }

      // If no matching product in selected category, display results across all categories
      return true;
    }).toList();
  }

  // Stock alerts
  List<Product> get criticalStockProducts =>
      _products.where((p) => p.isCriticalStock).toList();

  int get totalSkuCount => _products.length;

  double get totalInventoryAssetValue =>
      _products.fold(0.0, (sum, p) => sum + (p.costPrice * p.stock));

  // Cart calculations
  int get cartTotalQuantity =>
      _cart.fold(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      _cart.fold(0.0, (sum, item) => sum + item.subtotal);

  double get cartTotalAmount =>
      cartSubtotal + (_includePlastic && _cart.isNotEmpty ? _plasticFee : 0.0);

  double get changeAmount =>
      _selectedPaymentMethod == 'Tunai' ? (_cashPaid - cartTotalAmount) : 0.0;

  // Inisialisasi & Load Data Realtime Langsung dari Cloud Firestore
  Future<void> _initData() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Load Store Profile
    final profileStr = prefs.getString('store_profile');
    if (profileStr != null) {
      try {
        _storeProfile = StoreProfile.fromJson(jsonDecode(profileStr));
      } catch (_) {}
    }

    // 2. Load Printer Settings
    final printerStr = prefs.getString('printer_settings');
    if (printerStr != null) {
      try {
        _printerSettings = PrinterSettings.fromJson(jsonDecode(printerStr));
      } catch (_) {}
    }

    // 3. Load Offline Cache Products (jika ada untuk startup cepat)
    final productsStr = prefs.getString('products_data');
    if (productsStr != null) {
      try {
        final List<dynamic> list = jsonDecode(productsStr);
        _products = list.map((e) => Product.fromJson(e)).toList();
      } catch (_) {
        _products = [];
      }
    }

    // 4. Load Offline Cache Transactions
    final trxStr = prefs.getString('transactions_data');
    if (trxStr != null) {
      try {
        final List<dynamic> list = jsonDecode(trxStr);
        _transactions = list.map((e) => PosTransaction.fromJson(e)).toList();
      } catch (_) {
        _transactions = [];
      }
    }

    // 4.5. Load Favorites
    final favList = prefs.getStringList('favorite_product_ids');
    if (favList != null) {
      _favoriteIds.addAll(favList);
    }

    notifyListeners();

    // 5. WAJIB Realtime Listener Koleksi 'products' di Firebase Firestore TANPA FILTER
    FirebaseFirestore.instance.collection('products').snapshots().listen(
      (snapshot) {
        final docs = snapshot.docs;
        print('Jumlah produk dari Firebase: ${docs.length}');
        _products = docs.map((doc) {
          final data = doc.data();
          return Product.fromFirestore(data, doc.id);
        }).toList();
        _saveProducts();
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Firestore collection products realtime error: $error');
      },
    );

    // 6. WAJIB Realtime Listener Koleksi 'transaksi' di Firebase Firestore
    FirebaseFirestore.instance
        .collection('transaksi')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _transactions = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return PosTransaction.fromJson(data);
        }).toList();
        _saveTransactions();
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Firestore collection transaksi realtime error: $error');
      },
    );
  }

  // Persistence Helpers
  Future<void> _saveProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(_products.map((e) => e.toJson()).toList());
    await prefs.setString('products_data', jsonStr);
  }

  Future<void> _saveTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(_transactions.map((e) => e.toJson()).toList());
    await prefs.setString('transactions_data', jsonStr);
  }

  Future<void> saveStoreProfile(StoreProfile profile) async {
    _storeProfile = profile;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_profile', jsonEncode(_storeProfile.toJson()));
    notifyListeners();
  }

  Future<void> savePrinterSettings(PrinterSettings settings) async {
    _printerSettings = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('printer_settings', jsonEncode(_printerSettings.toJson()));
    notifyListeners();
  }

  // Search & Filter
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> toggleFavorite(String productId) async {
    if (_favoriteIds.contains(productId)) {
      _favoriteIds.remove(productId);
    } else {
      _favoriteIds.add(productId);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorite_product_ids', _favoriteIds.toList());
  }

  void setActiveVoucherCode(String? code) {
    _activeVoucherCode = code;
    notifyListeners();
  }

  // Cart Operations
  void addToCart(Product product) {
    final existingIndex = _cart.indexWhere((item) => item.product.id == product.id);

    if (existingIndex != -1) {
      if (_cart[existingIndex].quantity < product.stock) {
        _cart[existingIndex].quantity++;
      }
    } else {
      if (product.stock > 0) {
        _cart.add(CartItem(product: product, quantity: 1));
      }
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int newQuantity) {
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      if (newQuantity <= 0) {
        _cart.removeAt(index);
      } else {
        final stock = _cart[index].product.stock;
        _cart[index].quantity = newQuantity > stock ? stock : newQuantity;
      }
      notifyListeners();
    }
  }

  void removeFromCart(String productId) {
    _cart.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  void decrementCartItem(String productId) {
    final index = _cart.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      if (_cart[index].quantity > 1) {
        _cart[index].quantity--;
      } else {
        _cart.removeAt(index);
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // Checkout Operations
  void setPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  void setCashPaid(double amount) {
    _cashPaid = amount;
    notifyListeners();
  }

  void addExactCash(double extra) {
    _cashPaid += extra;
    notifyListeners();
  }

  void setIncludePlastic(bool value) {
    _includePlastic = value;
    notifyListeners();
  }

  void togglePlastic(bool value) {
    _includePlastic = value;
    notifyListeners();
  }

  double calculateSuggestedCash(double amount) {
    if (amount <= 50000) return 50000;
    if (amount <= 100000) return 100000;
    if (amount <= 150000) return 150000;
    if (amount <= 200000) return 200000;
    return (amount / 50000).ceil() * 50000.0;
  }

  // Checkout & Selesaikan Transaksi - WAJIB simpan ke collection('transaksi') & kurangi stok di collection('barang')
  Future<PosTransaction> completeTransaction() async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final countTrx = _transactions.length + 1;
    final trxNumber = countTrx.toString().padLeft(4, '0');

    final trxId = 'TRX-$dateStr-$trxNumber';
    final invNumber = 'TR-$dateStr-$trxNumber';

    final totalCost = _cart.fold(0.0, (sum, item) => sum + item.totalCost);

    final transaction = PosTransaction(
      id: trxId,
      invoiceNumber: invNumber,
      timestamp: now,
      cashierName: _storeProfile.cashierName,
      items: List.from(_cart),
      subtotal: cartSubtotal,
      plasticFee: _includePlastic ? _plasticFee : 0,
      totalAmount: cartTotalAmount,
      paymentMethod: _selectedPaymentMethod,
      cashPaid: _selectedPaymentMethod == 'Tunai' ? _cashPaid : cartTotalAmount,
      changeAmount: changeAmount > 0 ? changeAmount : 0,
      totalCost: totalCost,
    );

    try {
      // 1. Simpan ke Firestore via Atomic Batch: Nota di 'transaksi' & potong stok di 'products'
      final batch = FirebaseFirestore.instance.batch();
      final trxDoc = FirebaseFirestore.instance.collection('transaksi').doc(transaction.id);
      batch.set(trxDoc, transaction.toJson());

      for (final cartItem in _cart) {
        final prodDoc = FirebaseFirestore.instance.collection('products').doc(cartItem.product.id);
        batch.update(prodDoc, {
          'stock': FieldValue.increment(-cartItem.quantity),
        });
      }

      await batch.commit();

      // 2. Potong stok lokal
      for (final cartItem in _cart) {
        final pIndex = _products.indexWhere((p) => p.id == cartItem.product.id);
        if (pIndex != -1) {
          _products[pIndex].stock =
              (_products[pIndex].stock - cartItem.quantity).clamp(0, 99999);
        }
      }

      _transactions.insert(0, transaction);
      _lastCompletedTransaction = transaction;

      _saveProducts();
      _saveTransactions();
      _cart.clear();

      notifyListeners();
      return transaction;
    } catch (e) {
      debugPrint('Firestore completeTransaction error: $e');
      rethrow; // Lempar error agar SnackBar menampilkan ke pengguna!
    }
  }

  // Tambah Barang - WAJIB simpan langsung ke FirebaseFirestore collection('products')
  Future<void> addProduct(Product newProduct) async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(newProduct.id)
          .set(newProduct.toJson());

      final idx = _products.indexWhere((p) => p.id == newProduct.id);
      if (idx != -1) {
        _products[idx] = newProduct;
      } else {
        _products.add(newProduct);
      }
      _saveProducts();
      notifyListeners();
    } catch (e) {
      debugPrint('Firestore addProduct error: $e');
      rethrow;
    }
  }

  // Alias tambahBarang
  Future<void> tambahBarang(Product newProduct) async => addProduct(newProduct);

  // Update Barang - WAJIB update langsung ke FirebaseFirestore collection('products')
  Future<void> updateProduct(Product updatedProduct) async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(updatedProduct.id)
          .set(updatedProduct.toJson(), SetOptions(merge: true));

      final index = _products.indexWhere((p) => p.id == updatedProduct.id);
      if (index != -1) {
        _products[index] = updatedProduct;
        _saveProducts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Firestore updateProduct error: $e');
      rethrow;
    }
  }

  // Hapus Barang - WAJIB hapus langsung dari FirebaseFirestore collection('products')
  Future<void> deleteProduct(String productId) async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .delete();

      _products.removeWhere((p) => p.id == productId);
      _saveProducts();
      notifyListeners();
    } catch (e) {
      debugPrint('Firestore deleteProduct error: $e');
      rethrow;
    }
  }

  // Restock Cepat
  Future<void> quickRestock(String productId, int addAmount) async {
    try {
      final index = _products.indexWhere((p) => p.id == productId);
      if (index != -1) {
        final newStock = _products[index].stock + addAmount;
        await FirebaseFirestore.instance
            .collection('products')
            .doc(productId)
            .update({'stock': newStock});

        _products[index].stock = newStock;
        _saveProducts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Firestore quickRestock error: $e');
      rethrow;
    }
  }

  // Analytics Helpers
  void setAnalyticsTimeFilter(String filter) {
    _analyticsTimeFilter = filter;
    notifyListeners();
  }

  List<PosTransaction> get filteredTransactions {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    if (_analyticsTimeFilter == 'Hari Ini') {
      return _transactions
          .where((t) => t.timestamp.isAfter(todayStart))
          .toList();
    } else if (_analyticsTimeFilter == '7 Hari') {
      final sevenDaysAgo = todayStart.subtract(const Duration(days: 7));
      return _transactions
          .where((t) => t.timestamp.isAfter(sevenDaysAgo))
          .toList();
    } else if (_analyticsTimeFilter == 'Bulan Ini') {
      final startOfMonth = DateTime(now.year, now.month, 1);
      return _transactions
          .where((t) => t.timestamp.isAfter(startOfMonth))
          .toList();
    }
    return _transactions;
  }

  double get analyticsTotalOmset =>
      filteredTransactions.fold(0.0, (sum, t) => sum + t.totalAmount);

  double get analyticsTotalCost =>
      filteredTransactions.fold(0.0, (sum, t) => sum + t.totalCost);

  double get analyticsNetProfit => analyticsTotalOmset - analyticsTotalCost;

  double get analyticsProfitMargin => analyticsTotalOmset > 0
      ? (analyticsNetProfit / analyticsTotalOmset) * 100
      : 0;

  double get analyticsAOV => filteredTransactions.isNotEmpty
      ? analyticsTotalOmset / filteredTransactions.length
      : 0;

  int get analyticsTotalTransactions => filteredTransactions.length;

  Map<String, double> get paymentDistribution {
    double tunai = 0;
    double qris = 0;
    double transfer = 0;

    for (final t in filteredTransactions) {
      if (t.paymentMethod == 'Tunai') {
        tunai += t.totalAmount;
      } else if (t.paymentMethod == 'QRIS') {
        qris += t.totalAmount;
      } else if (t.paymentMethod == 'Transfer') {
        transfer += t.totalAmount;
      }
    }

    final total = tunai + qris + transfer;
    if (total == 0) {
      return {'Tunai': 100.0, 'QRIS': 0.0, 'Transfer': 0.0};
    }
    return {
      'Tunai': (tunai / total) * 100,
      'QRIS': (qris / total) * 100,
      'Transfer': (transfer / total) * 100,
    };
  }

  List<Map<String, dynamic>> get topSellingProducts {
    final Map<String, int> qtyMap = {};
    final Map<String, double> revMap = {};
    final Map<String, Product> prodMap = {};

    for (final t in filteredTransactions) {
      for (final item in t.items) {
        qtyMap[item.product.id] =
            (qtyMap[item.product.id] ?? 0) + item.quantity;
        revMap[item.product.id] =
            (revMap[item.product.id] ?? 0) + item.subtotal;
        prodMap[item.product.id] = item.product;
      }
    }

    final list = <Map<String, dynamic>>[];
    for (final entry in qtyMap.entries) {
      final p = prodMap[entry.key];
      if (p != null) {
        list.add({
          'product': p,
          'quantity': entry.value,
          'revenue': revMap[entry.key] ?? 0.0,
        });
      }
    }

    list.sort((a, b) => (b['quantity'] as int).compareTo(a['quantity'] as int));
    return list;
  }

  // Mini Dashboard metrics for Kasir screen (Hari ini)
  double get todayOmset {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _transactions
        .where((t) => t.timestamp.isAfter(todayStart))
        .fold(0.0, (sum, t) => sum + t.totalAmount);
  }

  int get todayTransactionCount {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _transactions
        .where((t) => t.timestamp.isAfter(todayStart))
        .length;
  }
}
