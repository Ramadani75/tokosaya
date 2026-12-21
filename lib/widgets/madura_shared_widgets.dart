import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/pos_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'product_image.dart';

/// Shared helper to compute a realistic promo badge percentage for catalog display
/// without altering actual Firebase sellPrice or checkout totals.
int getDisplayPromoPercent(Product product, {int? index}) {
  if (index != null) {
    const refPromos = [15, 10, 5, 20, 12, 8];
    return refPromos[index % refPromos.length];
  }
  final hash = product.id.codeUnits.fold<int>(0, (a, b) => a + b);
  const promos = [15, 10, 5, 20, 12, 8];
  return promos[hash % promos.length];
}

double getStrikethroughPrice(Product product, {int? promoPercent}) {
  final pct = promoPercent ?? getDisplayPromoPercent(product);
  final raw = product.sellPrice / (1 - (pct / 100));
  return ((raw / 500).round() * 500).toDouble();
}

/// Wrapper Scaffold dengan AppBar Merah Toko Madura untuk halaman lanjutan (Stok, Laporan, Pengaturan)
class MaduraSubScreenScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;

  const MaduraSubScreenScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.maduraRed,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: actions,
      ),
      body: body,
    );
  }
}

/// Modal Detail Produk saat kartu produk di Beranda / Kategori ditekan
void showMaduraProductDetail(BuildContext context, Product product) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Consumer<PosProvider>(
        builder: (context, pos, _) {
          final isFav = pos.isFavorite(product.id);
          final cartQty = pos.cart
              .where((item) => item.product.id == product.id)
              .fold<int>(0, (sum, item) => sum + item.quantity);

          return Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        color: const Color(0xFFF8F9FB),
                        child: ProductImage(
                          imageUrl: product.imageUrl,
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                          iconSize: 40,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.maduraRedLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  product.category,
                                  style: const TextStyle(
                                    color: AppColors.maduraRed,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => pos.toggleFavorite(product.id),
                                icon: Icon(
                                  isFav ? Icons.favorite : Icons.favorite_border,
                                  color: AppColors.maduraRed,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                CurrencyFormatter.format(product.sellPrice),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.maduraRed,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                CurrencyFormatter.format(getStrikethroughPrice(product)),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Stok: ${product.stock} ${product.unit} • Barcode: ${product.barcode}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: product.stock > 0
                      ? () {
                          pos.addToCart(product);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} masuk keranjang!'),
                              backgroundColor: AppColors.maduraRed,
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: Text(
                    product.stock > 0
                        ? (cartQty > 0
                            ? 'Tambah Lagi ke Keranjang (Di keranjang: $cartQty)'
                            : 'Tambah ke Keranjang')
                        : 'Stok Habis',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maduraRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Kartu Produk Grid 2-Kolom seperti Referensi 2 (Beranda - Produk Terdekat)
class MaduraProductGridCard extends StatelessWidget {
  final Product product;
  final int? displayIndex;
  final VoidCallback? onAdded;

  const MaduraProductGridCard({
    super.key,
    required this.product,
    this.displayIndex,
    this.onAdded,
  });

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final promoPct = getDisplayPromoPercent(product, index: displayIndex);
    final strikePrice = getStrikethroughPrice(product, promoPercent: promoPct);
    final qtyInCart = pos.cart
        .where((c) => c.product.id == product.id)
        .fold<int>(0, (sum, c) => sum + c.quantity);

    return GestureDetector(
      onTap: () => showMaduraProductDetail(context, product),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Area + Discount Badge
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ProductImage(
                          imageUrl: product.imageUrl,
                          fit: BoxFit.contain,
                          iconSize: 42,
                        ),
                      ),
                    ),
                  ),
                  // Promo Pill Badge Top Right
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.maduraRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '-$promoPct%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (product.stock <= 0)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'STOK HABIS',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Title, Price, Cart Button
            Padding(
              padding: EdgeInsets.fromLTRB(10, 4, 10, isSmall ? 8 : 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isSmall ? 12 : 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              CurrencyFormatter.format(product.sellPrice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isSmall ? 13 : 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.maduraRed,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(strikePrice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF94A3B8),
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: product.stock > 0
                            ? () {
                                pos.addToCart(product);
                                onAdded?.call();
                              }
                            : null,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: product.stock > 0 ? AppColors.maduraRed : Colors.grey.shade300,
                                shape: BoxShape.circle,
                                boxShadow: product.stock > 0
                                    ? [
                                        BoxShadow(
                                          color: AppColors.maduraRed.withValues(alpha: 0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: const Icon(
                                Icons.shopping_cart_outlined,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                            if (qtyInCart > 0)
                              Positioned(
                                top: -5,
                                right: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.maduraYellow,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white, width: 1.2),
                                  ),
                                  child: Text(
                                    '$qtyInCart',
                                    style: const TextStyle(
                                      color: AppColors.maduraRedDark,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ilustrasi mini toko Madura (awning merah-putih & papan nama) untuk banner & header Akun
class MaduraStorefrontGraphic extends StatelessWidget {
  final double width;
  final double height;

  const MaduraStorefrontGraphic({
    super.key,
    this.width = 115,
    this.height = 90,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Main store building
          Container(
            width: width * 0.88,
            height: height * 0.76,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              children: [
                // Signboard
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
                  decoration: const BoxDecoration(
                    color: AppColors.maduraRed,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'TOKO MADURA',
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        color: AppColors.maduraYellowBright,
                        fontSize: 7.5,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
                // Striped Red & White Awning
                Row(
                  children: List.generate(7, (i) {
                    return Expanded(
                      child: Container(
                        height: 7,
                        decoration: BoxDecoration(
                          color: i.isEven ? AppColors.maduraRed : Colors.white,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
                        ),
                      ),
                    );
                  }),
                ),
                // Warm store glass window (flexibly fills remaining height — zero overflow)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(7, 5, 7, 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFF795548), width: 1.2),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Icon(Icons.storefront, size: 16, color: Color(0xFF8D6E63)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFCC80),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFF795548), width: 1.2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual Kategori Foto / Ikon Berwarna untuk Kategori Favorit & Grid Kategori
class MaduraCategoryVisual extends StatelessWidget {
  final String categoryKey;
  final double size;
  final String? previewImageUrl;

  const MaduraCategoryVisual({
    super.key,
    required this.categoryKey,
    this.size = 46,
    this.previewImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final key = categoryKey.toLowerCase();

    // 1. Jika ada foto produk asli dari Firebase untuk kategori ini
    if (previewImageUrl != null && previewImageUrl!.trim().isNotEmpty) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ProductImage(
            imageUrl: previewImageUrl!,
            fit: BoxFit.contain,
            iconSize: size * 0.55,
          ),
        ),
      );
    }

    // 2. Fallback foto aset lokal yang sudah ada
    if (key.contains('sembako')) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/minyak_bimoli.jpg',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Icons.shopping_basket_rounded,
              color: AppColors.maduraRed,
              size: size * 0.6,
            ),
          ),
        ),
      );
    }

    if (key.contains('minuman')) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/teh_pucuk.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Icons.local_drink_rounded,
              color: const Color(0xFF1565C0),
              size: size * 0.6,
            ),
          ),
        ),
      );
    }

    IconData icon = Icons.category_rounded;
    Color bgColor = const Color(0xFFFFEBEE);
    Color iconColor = AppColors.maduraRed;

    if (key.contains('makanan')) {
      icon = Icons.ramen_dining_rounded;
      bgColor = const Color(0xFFFFF8E1);
      iconColor = const Color(0xFFE65100);
    } else if (key.contains('perawatan')) {
      icon = Icons.sanitizer_rounded;
      bgColor = const Color(0xFFE0F7FA);
      iconColor = const Color(0xFF00838F);
    } else if (key.contains('rumah')) {
      icon = Icons.cleaning_services_rounded;
      bgColor = const Color(0xFFE3F2FD);
      iconColor = const Color(0xFF0288D1);
    } else if (key.contains('snack')) {
      icon = Icons.cookie_rounded;
      bgColor = const Color(0xFFFFF3E0);
      iconColor = const Color(0xFFF57C00);
    } else if (key.contains('rokok')) {
      icon = Icons.inventory_2_rounded;
      bgColor = const Color(0xFFEDE7F6);
      iconColor = const Color(0xFF5E35B1);
    } else if (key.contains('bumbu') || key.contains('dapur')) {
      icon = Icons.soup_kitchen_rounded;
      bgColor = const Color(0xFFFFF3E0);
      iconColor = const Color(0xFFD84315);
    } else if (key.contains('umum') || key.contains('kebutuhan')) {
      icon = Icons.local_mall_rounded;
      bgColor = const Color(0xFFE8F5E9);
      iconColor = const Color(0xFF2E7D32);
    } else if (key.contains('semua') || key.contains('lain')) {
      icon = Icons.grid_view_rounded;
      bgColor = const Color(0xFFFFEBEE);
      iconColor = AppColors.maduraRed;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: iconColor, size: size * 0.62),
    );
  }
}

/// Logo Keranjang Belanja Cepat khas Toko Madura (shared untuk Beranda & Header)
class MaduraSpeedCartLogo extends StatelessWidget {
  final double width;
  final double height;
  final Color cartColor;
  final Color streakColor;

  const MaduraSpeedCartLogo({
    super.key,
    this.width = 44,
    this.height = 35,
    this.cartColor = Colors.white,
    this.streakColor = AppColors.maduraYellowBright,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SharedSpeedCartPainter(
          cartColor: cartColor,
          streakColor: streakColor,
        ),
      ),
    );
  }
}

class _SharedSpeedCartPainter extends CustomPainter {
  final Color cartColor;
  final Color streakColor;

  const _SharedSpeedCartPainter({
    required this.cartColor,
    required this.streakColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final streakPaint = Paint()
      ..color = streakColor
      ..strokeWidth = (h * 0.085).clamp(1.6, 3.0)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(w * 0.04, h * 0.29), Offset(w * 0.25, h * 0.29), streakPaint);
    canvas.drawLine(Offset(w * 0.0, h * 0.43), Offset(w * 0.28, h * 0.43), streakPaint);
    canvas.drawLine(Offset(w * 0.10, h * 0.57), Offset(w * 0.31, h * 0.57), streakPaint);

    final cartStroke = Paint()
      ..color = cartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.08).clamp(1.5, 2.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final gridStroke = Paint()
      ..color = cartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.055).clamp(1.1, 2.0)
      ..strokeCap = StrokeCap.round;

    final framePath = Path()
      ..moveTo(w * 0.21, h * 0.14)
      ..lineTo(w * 0.33, h * 0.14)
      ..lineTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.84, h * 0.62)
      ..lineTo(w * 0.94, h * 0.26)
      ..lineTo(w * 0.36, h * 0.26);
    canvas.drawPath(framePath, cartStroke);

    final chassisPath = Path()
      ..moveTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.40, h * 0.73)
      ..lineTo(w * 0.85, h * 0.73);
    canvas.drawPath(chassisPath, cartStroke);

    canvas.drawLine(Offset(w * 0.385, h * 0.38), Offset(w * 0.905, h * 0.38), gridStroke);
    canvas.drawLine(Offset(w * 0.415, h * 0.50), Offset(w * 0.875, h * 0.50), gridStroke);
    canvas.drawLine(Offset(w * 0.50, h * 0.26), Offset(w * 0.54, h * 0.62), gridStroke);
    canvas.drawLine(Offset(w * 0.65, h * 0.26), Offset(w * 0.66, h * 0.62), gridStroke);
    canvas.drawLine(Offset(w * 0.80, h * 0.26), Offset(w * 0.76, h * 0.62), gridStroke);

    final wheelRadius = (h * 0.085).clamp(1.8, 3.4);
    final wheelPaint = Paint()..color = cartColor..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.48, h * 0.86), wheelRadius, wheelPaint);
    canvas.drawCircle(Offset(w * 0.79, h * 0.86), wheelRadius, wheelPaint);
  }

  @override
  bool shouldRepaint(covariant _SharedSpeedCartPainter oldDelegate) => false;
}

class YellowSwooshUnderlinePainter extends CustomPainter {
  const YellowSwooshUnderlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFEA00), Color(0xFFFFC107), Color(0xFFFFB300)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.45, 0, size.width, size.height * 0.35)
      ..quadraticBezierTo(size.width * 0.48, size.height * 0.55, 0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant YellowSwooshUnderlinePainter oldDelegate) => false;
}
