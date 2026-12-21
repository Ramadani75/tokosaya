import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tokosaya/models/app_user.dart';
import 'package:tokosaya/models/cart_item.dart';
import 'package:tokosaya/models/printer_settings.dart';
import 'package:tokosaya/models/product.dart';
import 'package:tokosaya/models/store_profile.dart';
import 'package:tokosaya/models/transaction.dart';
import 'package:tokosaya/utils/formatters.dart';
import 'package:tokosaya/widgets/madura_shared_widgets.dart';
import 'package:tokosaya/widgets/thermal_receipt_widget.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('1. Modul Product — Logika Harga, Margin, Stok & Parsing Firestore', () {
    test('UT01: Kalkulasi profitPerUnit dan marginPercent normal', () {
      final p = Product(
        id: 'p1',
        name: 'Indomie Goreng',
        barcode: '8998866200011',
        category: 'Makanan Instan',
        unit: 'pcs',
        costPrice: 2500,
        sellPrice: 3500,
        stock: 50,
        imageUrl: '',
      );
      expect(p.profitPerUnit, 1000);
      expect(p.marginPercent, closeTo(28.57, 0.01));
    });

    test('UT02: Toleransi parsing harga & stok Firestore (angka ribuan, string, null)', () {
      final p = Product.fromJson({
        'id': 'p_fs_1',
        'name': 'Minyak Bimoli 1L',
        'barcode': '8991234567890',
        'category': 'Sembako',
        'unit': 'btl',
        'sellPrice': 18.5, // < 1000 -> otomatis dikali 1000 => 18500
        'costPrice': null, // fallback 85% dari sellPrice
        'stock': '25',
      });
      expect(p.sellPrice, 18500);
      expect(p.costPrice, (18500 * 0.85).roundToDouble());
      expect(p.stock, 25);
    });

    test('UT03: Boundary Value Analysis deteksi stok kritis (isCriticalStock)', () {
      final base = Product(
        id: 'p2',
        name: 'Beras 5kg',
        barcode: '8991002003004',
        category: 'Sembako',
        unit: 'sak',
        costPrice: 60000,
        sellPrice: 65000,
        stock: 5,
        minStockAlert: 5,
        imageUrl: '',
      );
      expect(base.isCriticalStock, isTrue); // stock == minStockAlert
      expect(base.copyWith(stock: 4).isCriticalStock, isTrue); // stock < min
      expect(base.copyWith(stock: 0).isCriticalStock, isTrue); // stock == 0
      expect(base.copyWith(stock: 6).isCriticalStock, isFalse); // stock > min
    });

    test('UT04: Imutabilitas dan pembaruan parsial Product.copyWith()', () {
      final orig = Product(
        id: 'p3',
        name: 'Teh Botol Sosro',
        barcode: '8996001300123',
        category: 'Minuman',
        unit: 'btl',
        costPrice: 4000,
        sellPrice: 5000,
        stock: 40,
        imageUrl: '',
      );
      final updated = orig.copyWith(sellPrice: 5500, stock: 35);
      expect(updated.sellPrice, 5500);
      expect(updated.stock, 35);
      expect(updated.name, orig.name);
      expect(orig.sellPrice, 5000);
    });

    test('UT05: Round-trip serialisasi Product.toJson() <-> Product.fromJson()', () {
      final orig = Product(
        id: 'p4',
        name: 'Daia 800g',
        barcode: '8998866100456',
        category: 'Rumah Tangga',
        unit: 'pcs',
        costPrice: 15000,
        sellPrice: 18000,
        stock: 30,
        minStockAlert: 6,
        imageUrl: 'assets/images/minyak_bimoli.jpg',
        supplier: 'PT Wings',
      );
      final restored = Product.fromJson(orig.toJson());
      expect(restored.id, orig.id);
      expect(restored.name, orig.name);
      expect(restored.barcode, orig.barcode);
      expect(restored.sellPrice, orig.sellPrice);
      expect(restored.costPrice, orig.costPrice);
      expect(restored.stock, orig.stock);
      expect(restored.minStockAlert, orig.minStockAlert);
    });
  });

  group('2. Modul CartItem — Kalkulasi Subtotal, HPP & Serialisasi', () {
    final sampleProduct = Product(
      id: 'p_cart',
      name: 'Aqua 600ml',
      barcode: '8991111222233',
      category: 'Minuman',
      unit: 'btl',
      costPrice: 2800,
      sellPrice: 4000,
      stock: 100,
      imageUrl: '',
    );

    test('UT06: Perhitungan subtotal dan totalCost CartItem', () {
      final item = CartItem(product: sampleProduct, quantity: 5);
      expect(item.subtotal, 20000);
      expect(item.totalCost, 14000);
    });

    test('UT07: Perubahan kuantitas dinamis memperbarui subtotal & totalCost', () {
      final item = CartItem(product: sampleProduct, quantity: 2);
      item.quantity = 4;
      expect(item.subtotal, 16000);
      expect(item.totalCost, 11200);
    });

    test('UT08: Round-trip serialisasi CartItem.toJson() <-> CartItem.fromJson()', () {
      final item = CartItem(product: sampleProduct, quantity: 3);
      final restored = CartItem.fromJson(item.toJson());
      expect(restored.quantity, 3);
      expect(restored.product.id, sampleProduct.id);
      expect(restored.subtotal, 12000);
    });
  });

  group('3. Modul PosTransaction — Laba HPP, Multi-Metode & Stok Atomik', () {
    final prodA = Product(
      id: 'pa',
      name: 'Beras 5kg',
      barcode: '8990001',
      category: 'Sembako',
      unit: 'sak',
      costPrice: 60000,
      sellPrice: 68000,
      stock: 10,
      imageUrl: '',
    );
    final prodB = Product(
      id: 'pb',
      name: 'Indomie Goreng',
      barcode: '8990002',
      category: 'Makanan Instan',
      unit: 'pcs',
      costPrice: 2500,
      sellPrice: 3500,
      stock: 20,
      imageUrl: '',
    );

    test('UT09: Kalkulasi profit transaksi (HPP) dan totalItemCount', () {
      final items = [
        CartItem(product: prodA, quantity: 1),
        CartItem(product: prodB, quantity: 4),
      ];
      final subtotal = items.fold<double>(0, (s, c) => s + c.subtotal); // 82000
      final totalCost = items.fold<double>(0, (s, c) => s + c.totalCost); // 70000
      final tx = PosTransaction(
        id: 'TRX-20261217-0001',
        invoiceNumber: 'TR-20261217-0001',
        timestamp: DateTime(2026, 12, 17, 10, 30),
        cashierName: 'Kasir Malam',
        items: items,
        subtotal: subtotal,
        plasticFee: 500,
        totalAmount: subtotal + 500,
        paymentMethod: 'Tunai',
        cashPaid: 100000,
        changeAmount: 17500,
        totalCost: totalCost,
      );
      expect(tx.totalItemCount, 5);
      expect(tx.profit, 12000); // (82500 - 70000 - 500)
    });

    test('UT10: Validasi 4 metode pembayaran (Tunai, QRIS, Transfer, E-Wallet)', () {
      for (final method in ['Tunai', 'QRIS', 'Transfer', 'E-Wallet']) {
        final tx = PosTransaction(
          id: 'TRX-$method',
          invoiceNumber: 'TR-$method',
          timestamp: DateTime.now(),
          cashierName: 'Owner',
          items: [CartItem(product: prodB, quantity: 2)],
          subtotal: 7000,
          plasticFee: 0,
          totalAmount: 7000,
          paymentMethod: method,
          cashPaid: method == 'Tunai' ? 10000 : 7000,
          changeAmount: method == 'Tunai' ? 3000 : 0,
          totalCost: 5000,
        );
        expect(tx.paymentMethod, method);
        expect(tx.changeAmount, method == 'Tunai' ? 3000 : 0);
      }
    });

    test('UT11: Round-trip serialisasi PosTransaction dengan timestamp ISO-8601', () {
      final ts = DateTime(2026, 12, 17, 14, 15, 30);
      final tx = PosTransaction(
        id: 'TRX-RT-1',
        invoiceNumber: 'TR-RT-1',
        timestamp: ts,
        cashierName: 'Owner Cak Arip',
        items: [CartItem(product: prodA, quantity: 2)],
        subtotal: 136000,
        plasticFee: 0,
        totalAmount: 136000,
        paymentMethod: 'QRIS',
        cashPaid: 136000,
        changeAmount: 0,
        totalCost: 120000,
      );
      final restored = PosTransaction.fromJson(tx.toJson());
      expect(restored.id, tx.id);
      expect(restored.timestamp, ts);
      expect(restored.items.length, 1);
      expect(restored.profit, 16000);
    });

    test('UT12: Invariant pemotongan stok atomik tidak pernah negatif (max(0, S - q))', () {
      int deductStock(int current, int qty) => math.max(0, current - qty);
      expect(deductStock(10, 3), 7);
      expect(deductStock(5, 5), 0);
      expect(deductStock(2, 5), 0); // cegah stok negatif
    });
  });

  group('4. Modul AppUser & RBAC — Isolasi Peran Owner vs Kasir', () {
    test('UT13: Normalisasi role pada AppUser.fromMap() (fallback aman ke kasir)', () {
      final u1 = AppUser.fromMap({'nama': 'Arip', 'email': 'a@t.com', 'role': 'OWNER'}, 'u1');
      final u2 = AppUser.fromMap({'nama': 'Budi', 'email': 'b@t.com', 'role': 'kasir'}, 'u2');
      final u3 = AppUser.fromMap({'nama': 'Anon', 'email': 'c@t.com', 'role': 'admin_ilegal'}, 'u3');
      final u4 = AppUser.fromMap({'nama': 'Kosong'}, 'u4');

      expect(u1.role, 'owner');
      expect(u2.role, 'kasir');
      expect(u3.role, 'kasir'); // role tidak dikenal otomatis jatuh ke hak terendah (kasir)
      expect(u4.role, 'kasir');
    });

    test('UT14: Properti boolean isOwner, isKasir, dan roleLabel', () {
      const owner = AppUser(uid: '1', nama: 'Owner', email: 'o@t.com', role: 'owner');
      const kasir = AppUser(uid: '2', nama: 'Kasir', email: 'k@t.com', role: 'kasir');

      expect(owner.isOwner, isTrue);
      expect(owner.isKasir, isFalse);
      expect(owner.roleLabel, 'Owner');
      expect(kasir.isOwner, isFalse);
      expect(kasir.isKasir, isTrue);
      expect(kasir.roleLabel, 'Kasir');
    });

    test('UT15: Round-trip AppUser.toMap() <-> AppUser.fromMap()', () {
      const orig = AppUser(
        uid: 'uid_99',
        nama: 'Cak Arip',
        email: 'arip@tokomadura.id',
        role: 'owner',
        updatedAt: '2026-12-17T08:00:00.000Z',
      );
      final restored = AppUser.fromMap(orig.toMap(), 'uid_99');
      expect(restored.uid, orig.uid);
      expect(restored.nama, orig.nama);
      expect(restored.email, orig.email);
      expect(restored.isOwner, isTrue);
    });

    test('UT16: Proteksi anti-downgrade Owner terakhir (minimal 1 Owner aktif)', () {
      final users = [
        const AppUser(uid: '1', nama: 'Owner Tunggal', email: 'o@t.com', role: 'owner'),
        const AppUser(uid: '2', nama: 'Kasir 1', email: 'k1@t.com', role: 'kasir'),
      ];
      bool canDowngradeOwner(List<AppUser> list, AppUser target) {
        if (!target.isOwner) return true;
        final ownerCount = list.where((u) => u.isOwner).length;
        return ownerCount > 1;
      }

      expect(canDowngradeOwner(users, users[0]), isFalse);
      final twoOwners = [
        ...users,
        const AppUser(uid: '3', nama: 'Owner 2', email: 'o2@t.com', role: 'owner'),
      ];
      expect(canDowngradeOwner(twoOwners, twoOwners[0]), isTrue);
    });
  });

  group('5. Modul StoreProfile, PrinterSettings & Formatter Lokal', () {
    test('UT17: StoreProfile default dan round-trip JSON', () {
      final profile = StoreProfile();
      final restored = StoreProfile.fromJson(profile.toJson());
      expect(restored.name, 'WARUNG MADURA CAK ARIP');
      expect(restored.address, isNotEmpty);
    });

    test('UT18: PrinterSettings (58mm/80mm, autoPrint) round-trip JSON', () {
      final ps = PrinterSettings(paperSize: '80mm', autoPrint: false, batteryLevel: 92);
      final restored = PrinterSettings.fromJson(ps.toJson());
      expect(restored.paperSize, '80mm');
      expect(restored.autoPrint, isFalse);
      expect(restored.batteryLevel, 92);
    });

    test('UT19: CurrencyFormatter.format() dan formatCompact() pada berbagai nominal', () {
      expect(CurrencyFormatter.format(0), 'Rp0');
      expect(CurrencyFormatter.format(3500), 'Rp3.500');
      expect(CurrencyFormatter.format(8250000), 'Rp8.250.000');
      expect(CurrencyFormatter.formatCompact(1500000), '1.5 Jt');
      expect(CurrencyFormatter.formatCompact(25000), '25 Rb');
    });

    test('UT20: Saran pecahan kembalian (getChangeBreakdownHint) & DateFormatter', () {
      expect(
        CurrencyFormatter.getChangeBreakdownHint(0),
        'Uang pas, tidak perlu kembalian.',
      );
      expect(
        CurrencyFormatter.getChangeBreakdownHint(15000),
        contains('Rp10.000'),
      );
      final formattedDate = DateFormatter.formatDateTime(DateTime(2026, 12, 17, 9, 45));
      expect(formattedDate, contains('2026'));
    });
  });

  group('6. Modul Widget Testing — UI Responsif & Zero-Overflow Multi-HP', () {
    testWidgets('WT01: MaduraStorefrontGraphic bebas overflow di HP kecil 320px skala 1.35x', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.35),
            ),
            child: Scaffold(
              body: Center(child: MaduraStorefrontGraphic(width: 112, height: 86)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('TOKO MADURA'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.resetPhysicalSize();
    });

    testWidgets('WT02: MaduraSpeedCartLogo & YellowSwooshUnderlinePainter render normal', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                MaduraSpeedCartLogo(width: 44, height: 35),
                SizedBox(
                  width: 90,
                  height: 4,
                  child: CustomPaint(painter: YellowSwooshUnderlinePainter()),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(MaduraSpeedCartLogo), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('WT03: ThermalReceiptWidget merender 15 item transaksi tanpa overflow', (
      WidgetTester tester,
    ) async {
      final items = List.generate(
        15,
        (i) => CartItem(
          product: Product(
            id: 'r_$i',
            name: 'Barang Uji #$i',
            barcode: '899000$i',
            category: 'Sembako',
            unit: 'pcs',
            costPrice: 3000,
            sellPrice: 4000,
            stock: 20,
            imageUrl: '',
          ),
          quantity: 2,
        ),
      );
      final tx = PosTransaction(
        id: 'TRX-WT-01',
        invoiceNumber: 'TR-WT-01',
        timestamp: DateTime(2026, 12, 17, 10, 0),
        cashierName: 'Kasir Pagi',
        items: items,
        subtotal: 120000,
        plasticFee: 0,
        totalAmount: 120000,
        paymentMethod: 'QRIS',
        cashPaid: 120000,
        changeAmount: 0,
        totalCost: 90000,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ThermalReceiptWidget(
                transaction: tx,
                storeProfile: StoreProfile(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('TR-WT-01'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('WT04: MaduraCategoryVisual menampilkan ikon kategori valid', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                MaduraCategoryVisual(categoryKey: 'Minuman', size: 46),
                MaduraCategoryVisual(categoryKey: 'Snack', size: 46),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(MaduraCategoryVisual), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
