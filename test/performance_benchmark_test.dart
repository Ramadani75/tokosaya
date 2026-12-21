import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tokosaya/models/cart_item.dart';
import 'package:tokosaya/models/product.dart';
import 'package:tokosaya/models/store_profile.dart';
import 'package:tokosaya/models/transaction.dart';
import 'package:tokosaya/utils/formatters.dart';
import 'package:tokosaya/widgets/madura_shared_widgets.dart';
import 'package:tokosaya/widgets/thermal_receipt_widget.dart';

List<Product> _generateProducts(int count) {
  const categories = [
    'Sembako',
    'Minuman',
    'Rokok',
    'Makanan Instan',
    'Rumah Tangga',
    'Snack',
    'Perawatan',
    'Lampu Batre',
  ];
  return List.generate(count, (i) {
    final sell = 3000.0 + ((i % 25) * 1500.0);
    final cost = (sell * 0.82).roundToDouble();
    return Product(
      id: 'prod_$i',
      name: 'Produk Toko Madura ${categories[i % categories.length]} #$i',
      barcode: '899${(1000000000 + i).toString()}',
      category: categories[i % categories.length],
      unit: i % 3 == 0 ? 'pcs' : 'btl',
      costPrice: cost,
      sellPrice: sell,
      stock: 10 + (i % 60),
      minStockAlert: 5,
      imageUrl: '',
    );
  });
}

List<PosTransaction> _generateTransactions(int count, List<Product> products) {
  const methods = ['Tunai', 'QRIS', 'Transfer', 'E-Wallet'];
  final now = DateTime.now();
  return List.generate(count, (i) {
    final p1 = products[i % products.length];
    final p2 = products[(i + 7) % products.length];
    final items = [
      CartItem(product: p1, quantity: 2),
      CartItem(product: p2, quantity: 1),
    ];
    final subtotal = items.fold<double>(0, (s, c) => s + c.subtotal);
    final totalCost = items.fold<double>(0, (s, c) => s + c.totalCost);
    final total = subtotal;
    return PosTransaction(
      id: 'TRX-20261217-${i.toString().padLeft(4, '0')}',
      invoiceNumber: 'TR-20261217-${i.toString().padLeft(4, '0')}',
      timestamp: now.subtract(Duration(hours: i % 720)),
      cashierName: i % 2 == 0 ? 'Owner Cak Arip' : 'Kasir Malam',
      items: items,
      subtotal: subtotal,
      plasticFee: 0,
      totalAmount: total,
      paymentMethod: methods[i % methods.length],
      cashPaid: total + 5000,
      changeAmount: 5000,
      totalCost: totalCost,
    );
  });
}

void main() {
  group('Toko Madura POS — Uji Performa & Skalabilitas', () {
    test('Benchmark 1: Serialisasi & Deserialisasi Cache Lokal (JSON)', () {
      for (final n in [50, 200, 1000]) {
        final products = _generateProducts(n);

        final swEnc = Stopwatch()..start();
        final encoded = jsonEncode(products.map((p) => p.toJson()).toList());
        swEnc.stop();

        final swDec = Stopwatch()..start();
        final decodedList = (jsonDecode(encoded) as List<dynamic>)
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList();
        swDec.stop();

        expect(decodedList.length, n);
        // ignore: avoid_print
        print(
          'BENCH_JSON_PRODUCTS|N=$n|encode_ms=${(swEnc.elapsedMicroseconds / 1000).toStringAsFixed(2)}|decode_ms=${(swDec.elapsedMicroseconds / 1000).toStringAsFixed(2)}|payload_kb=${(encoded.length / 1024).toStringAsFixed(1)}',
        );
      }
    });

    test('Benchmark 2: Pencarian Katalog & Lookup Barcode', () {
      for (final n in [100, 500, 2000]) {
        final products = _generateProducts(n);
        final targetBarcode = products[n - 1].barcode;
        const query = 'minuman';

        const runs = 50;
        final swSearch = Stopwatch()..start();
        int matchCount = 0;
        for (int r = 0; r < runs; r++) {
          matchCount = products
              .where(
                (p) =>
                    p.name.toLowerCase().contains(query) ||
                    p.category.toLowerCase().contains(query) ||
                    p.barcode.contains(query),
              )
              .length;
        }
        swSearch.stop();

        final swBarcode = Stopwatch()..start();
        Product? found;
        for (int r = 0; r < runs; r++) {
          found = products.firstWhere((p) => p.barcode == targetBarcode);
        }
        swBarcode.stop();

        expect(matchCount, greaterThan(0));
        expect(found?.barcode, targetBarcode);
        // ignore: avoid_print
        print(
          'BENCH_SEARCH|N=$n|search_avg_ms=${(swSearch.elapsedMicroseconds / runs / 1000).toStringAsFixed(3)}|barcode_avg_ms=${(swBarcode.elapsedMicroseconds / runs / 1000).toStringAsFixed(3)}',
        );
      }
    });

    test('Benchmark 3: Agregasi Laporan Omset, Laba HPP, AOV & Kategori', () {
      final catalog = _generateProducts(200);
      for (final n in [100, 500, 1000]) {
        final txs = _generateTransactions(n, catalog);
        const runs = 20;

        final sw = Stopwatch()..start();
        double omset = 0;
        double laba = 0;
        double aov = 0;
        final Map<String, double> perCategory = {};
        for (int r = 0; r < runs; r++) {
          omset = 0;
          laba = 0;
          perCategory.clear();
          for (final t in txs) {
            omset += t.totalAmount;
            laba += t.profit;
            for (final item in t.items) {
              final cat = item.product.category;
              perCategory[cat] = (perCategory[cat] ?? 0) + item.subtotal;
            }
          }
          aov = txs.isNotEmpty ? omset / txs.length : 0;
        }
        sw.stop();

        expect(omset, greaterThan(0));
        expect(laba, greaterThan(0));
        expect(aov, greaterThan(0));
        expect(perCategory.isNotEmpty, isTrue);
        // ignore: avoid_print
        print(
          'BENCH_ANALYTICS|N=$n|avg_ms=${(sw.elapsedMicroseconds / runs / 1000).toStringAsFixed(3)}|categories=${perCategory.length}',
        );
      }
    });

    test('Benchmark 4: Kalkulasi Checkout 50 Item & Format Rupiah', () {
      final products = _generateProducts(50);
      final sw = Stopwatch()..start();
      final cart = <CartItem>[];
      for (final p in products) {
        cart.add(CartItem(product: p, quantity: 3));
      }
      final subtotal = cart.fold<double>(0, (s, c) => s + c.subtotal);
      final totalCost = cart.fold<double>(0, (s, c) => s + c.totalCost);
      final formatted = CurrencyFormatter.format(subtotal);
      final profit = subtotal - totalCost;
      sw.stop();

      expect(formatted.contains('Rp'), isTrue);
      expect(profit, greaterThan(0));
      // ignore: avoid_print
      print(
        'BENCH_CHECKOUT_50|elapsed_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(3)}|subtotal=$formatted',
      );
    });

    testWidgets('Benchmark 5: Render UI & Uji Zero-Overflow Multi-Layar HP', (
      WidgetTester tester,
    ) async {
      await initializeDateFormatting('id_ID', null);
      final sizes = [
        const Size(320, 568), // HP Kecil (iPhone SE / Android mini)
        const Size(360, 640), // HP Standar (Android 5.5"-6.1")
        const Size(412, 915), // HP Besar (Android modern / RMX3933)
        const Size(440, 956), // Batas Frame Desktop Responsive
      ];
      final scales = [1.0, 1.35];

      for (final sz in sizes) {
        for (final sc in scales) {
          tester.view.physicalSize = sz;
          tester.view.devicePixelRatio = 1.0;

          final sw = Stopwatch()..start();
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: sz,
                  textScaler: TextScaler.linear(sc),
                ),
                child: Scaffold(
                  body: Column(
                    children: const [
                      MaduraStorefrontGraphic(width: 112, height: 86),
                      MaduraSpeedCartLogo(width: 44, height: 35),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          sw.stop();

          expect(tester.takeException(), isNull);
          // ignore: avoid_print
          print(
            'BENCH_UI_HEADER|size=${sz.width.toInt()}x${sz.height.toInt()}|scale=$sc|render_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(2)}|overflow=0',
          );
        }
      }

      // Render ThermalReceiptWidget with 15 items
      tester.view.physicalSize = const Size(412, 915);
      final catalog = _generateProducts(15);
      final tx = _generateTransactions(1, catalog).first;
      final fullTx = PosTransaction(
        id: tx.id,
        invoiceNumber: tx.invoiceNumber,
        timestamp: tx.timestamp,
        cashierName: tx.cashierName,
        items: catalog.map((p) => CartItem(product: p, quantity: 2)).toList(),
        subtotal: 120000,
        plasticFee: 0,
        totalAmount: 120000,
        paymentMethod: 'QRIS',
        cashPaid: 120000,
        changeAmount: 0,
        totalCost: 98000,
      );

      final swReceipt = Stopwatch()..start();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ThermalReceiptWidget(
                transaction: fullTx,
                storeProfile: StoreProfile(
                  name: 'Warung Madura Cak Arip',
                  slogan: 'Murah • Lengkap • Dekat',
                  address: 'Jl. Raya Madura No. 18, Jakarta Timur',
                  phone: '081234567890',
                  cashierName: 'Owner',
                  footerMessage: 'Terima kasih telah berbelanja!',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      swReceipt.stop();

      expect(tester.takeException(), isNull);
      // ignore: avoid_print
      print(
        'BENCH_UI_RECEIPT|items=15|render_ms=${(swReceipt.elapsedMicroseconds / 1000).toStringAsFixed(2)}|overflow=0',
      );
      tester.view.resetPhysicalSize();
    });
  });
}
