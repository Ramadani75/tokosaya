import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../models/transaction.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _productsRef =>
      _firestore.collection('products');

  CollectionReference<Map<String, dynamic>> get _transactionsRef =>
      _firestore.collection('transaksi');

  /// Ambil seluruh data produk dari koleksi 'products' di Cloud Firestore (Tanpa Filter)
  Future<List<Product>> fetchProducts() async {
    try {
      final snapshot = await _productsRef.get();
      final docs = snapshot.docs;
      print('Jumlah produk dari Firebase: ${docs.length}');
      return docs.map((doc) {
        final data = doc.data();
        return Product.fromFirestore(data, doc.id);
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetchProducts error: $e');
      return [];
    }
  }

  /// Stream daftar produk secara realtime dari Firestore (Tanpa Filter)
  Stream<List<Product>> streamProducts() {
    return _productsRef.snapshots().map((snapshot) {
      final docs = snapshot.docs;
      print('Jumlah produk dari Firebase: ${docs.length}');
      return docs.map((doc) {
        final data = doc.data();
        return Product.fromFirestore(data, doc.id);
      }).toList();
    });
  }

  /// Simpan atau perbarui produk langsung ke Firestore
  Future<bool> saveProduct(Product product) async {
    try {
      await _productsRef.doc(product.id).set(
            product.toJson(),
            SetOptions(merge: true),
          );
      return true;
    } catch (e) {
      debugPrint('Firestore saveProduct error: $e');
      return false;
    }
  }

  /// Hapus produk dari koleksi Firestore
  Future<bool> deleteProduct(String productId) async {
    try {
      await _productsRef.doc(productId).delete();
      return true;
    } catch (e) {
      debugPrint('Firestore deleteProduct error: $e');
      return false;
    }
  }

  /// Update stok produk secara langsung di Firestore
  Future<void> updateStock(String productId, int newStock) async {
    try {
      await _productsRef.doc(productId).update({'stock': newStock});
    } catch (e) {
      debugPrint('Firestore updateStock error: $e');
    }
  }

  /// Catat transaksi baru ke Firestore & kurangi stok barang secara otomatis (Atomic Batch)
  Future<bool> recordTransaction(PosTransaction transaction) async {
    try {
      final batch = _firestore.batch();

      // 1. Simpan dokumen transaksi ke koleksi 'transactions'
      final trxDoc = _transactionsRef.doc(transaction.id);
      batch.set(trxDoc, transaction.toJson());

      // 2. Kurangi stok barang terkait di koleksi 'products'
      for (final item in transaction.items) {
        final prodDoc = _productsRef.doc(item.product.id);
        batch.update(prodDoc, {
          'stock': FieldValue.increment(-item.quantity),
        });
      }

      await batch.commit();
      return true;
    } catch (e) {
      debugPrint('Firestore recordTransaction error: $e');
      return false;
    }
  }

  /// Ambil riwayat transaksi dari koleksi 'transactions' di Firestore
  Future<List<PosTransaction>> fetchTransactions() async {
    try {
      final snapshot = await _transactionsRef
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();
      return snapshot.docs.map((doc) => PosTransaction.fromJson(doc.data())).toList();
    } catch (e) {
      debugPrint('Firestore fetchTransactions error: $e');
      return [];
    }
  }

  /// Sinkronisasi awal produk ke Firestore jika database di cloud masih kosong
  Future<void> seedProducts(List<Product> products) async {
    try {
      final snap = await _productsRef.limit(1).get();
      if (snap.docs.isEmpty && products.isNotEmpty) {
        final batch = _firestore.batch();
        for (final p in products) {
          batch.set(_productsRef.doc(p.id), p.toJson());
        }
        await batch.commit();
        debugPrint('Firestore: Berhasil menyimpan ${products.length} produk awal ke Firebase.');
      }
    } catch (e) {
      debugPrint('Firestore seedProducts error: $e');
    }
  }

  /// Konversi foto barang menjadi Base64 Data URL untuk disimpan langsung ke dokumen Firestore
  String processProductImageBase64(Uint8List bytes) {
    final base64String = base64Encode(bytes);
    return 'data:image/jpeg;base64,$base64String';
  }
}
