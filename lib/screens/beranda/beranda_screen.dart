import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../../widgets/stock_alert_bottom_sheet.dart';
import '../checkout/checkout_screen.dart';
import '../laporan/laporan_screen.dart';
import '../pengaturan/pengaturan_screen.dart';
import '../stok/stok_screen.dart';

class BerandaScreen extends StatefulWidget {
  final void Function(int tabIndex) onNavigateTab;
  final void Function(String categoryName)? onSelectCategory;

  const BerandaScreen({
    super.key,
    required this.onNavigateTab,
    this.onSelectCategory,
  });

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final PageController _bannerController = PageController();
  final ScrollController _catScrollController = ScrollController();
  int _bannerIndex = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _bannerController.dispose();
    _catScrollController.dispose();
    super.dispose();
  }

  /// Prioritaskan produk Indomie Goreng, Teh Botol Sosro, Beras Premium, Daia di urutan awal
  /// tanpa mengubah data atau harga Firebase.
  List<Product> _getOrderedProducts(List<Product> firebaseProducts) {
    if (firebaseProducts.isEmpty) {
      return [
        Product(
          id: 'ref_indomie',
          name: 'Indomie Goreng',
          barcode: '8998866200011',
          category: 'Makanan Instan',
          unit: 'pcs',
          costPrice: 2500,
          sellPrice: 3000,
          stock: 50,
          imageUrl: '',
        ),
        Product(
          id: 'ref_teh_botol',
          name: 'Teh Botol Sosro',
          barcode: '8996001300123',
          category: 'Minuman',
          unit: 'btl',
          costPrice: 4000,
          sellPrice: 5000,
          stock: 40,
          imageUrl: 'assets/images/teh_pucuk.webp',
        ),
        Product(
          id: 'ref_beras',
          name: 'Beras Premium',
          barcode: '8991002003004',
          category: 'Sembako',
          unit: 'sak',
          costPrice: 60000,
          sellPrice: 65000,
          stock: 20,
          imageUrl: '',
        ),
        Product(
          id: 'ref_daia',
          name: 'Daia',
          barcode: '8998866100456',
          category: 'Rumah Tangga',
          unit: 'pcs',
          costPrice: 15000,
          sellPrice: 18000,
          stock: 30,
          imageUrl: '',
        ),
      ];
    }

    int priorityScore(Product p) {
      final n = p.name.toLowerCase();
      if (n.contains('indomie')) return 0;
      if (n.contains('teh botol') || n.contains('sosro') || n.contains('teh')) return 1;
      if (n.contains('beras')) return 2;
      if (n.contains('daia') || n.contains('deterjen')) return 3;
      return 10;
    }

    final sorted = List<Product>.from(firebaseProducts);
    sorted.sort((a, b) => priorityScore(a).compareTo(priorityScore(b)));
    return sorted;
  }

  void _showAddressEditDialog(BuildContext context, PosProvider pos) {
    final addrCtrl = TextEditingController(text: pos.storeProfile.address);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.location_on, color: AppColors.maduraRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Alamat Toko',
                style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: TextField(
          controller: addrCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Alamat Toko',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final updated = pos.storeProfile;
              updated.address = addrCtrl.text.trim().isEmpty
                  ? 'Jl. Raya Madura No.12'
                  : addrCtrl.text.trim();
              pos.saveStoreProfile(updated);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maduraRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showTopUpAndPosMenu(BuildContext context, PosProvider pos) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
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
              Text(
                'Top Up, Bayar & Kelola Warung',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Akses cepat layanan digital dan manajemen POS Toko Madura',
                style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildQuickServiceTile(
                    icon: Icons.inventory_2_rounded,
                    label: 'Kelola Stok',
                    color: AppColors.maduraRed,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StokScreen(),
                        ),
                      );
                    },
                  ),
                  _buildQuickServiceTile(
                    icon: Icons.bar_chart_rounded,
                    label: 'Laporan Omset',
                    color: AppColors.secondary,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LaporanScreen(),
                        ),
                      );
                    },
                  ),
                  _buildQuickServiceTile(
                    icon: Icons.settings_rounded,
                    label: 'Pengaturan Toko',
                    color: const Color(0xFF1565C0),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MaduraSubScreenScaffold(
                            title: 'Pengaturan Warung & Printer',
                            body: PengaturanScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                  _buildQuickServiceTile(
                    icon: Icons.phone_android_rounded,
                    label: 'Pulsa & Data',
                    color: const Color(0xFFE65100),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showPpobDialog(context, 'Isi Pulsa & Paket Data');
                    },
                  ),
                  _buildQuickServiceTile(
                    icon: Icons.bolt_rounded,
                    label: 'Token PLN',
                    color: const Color(0xFFD97706),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showPpobDialog(context, 'Beli Token Listrik PLN');
                    },
                  ),
                  _buildQuickServiceTile(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'E-Wallet',
                    color: const Color(0xFF6A1B9A),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showPpobDialog(context, 'Top Up Dana / OVO / GoPay');
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickServiceTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 98,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPpobDialog(BuildContext context, String title) {
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor HP / ID Pelanggan',
                hintText: '0812xxxx / 5123xxxx',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pilih nominal cepat atau catat di transaksi kasir warung.',
              style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Permintaan $title siap diproses!'),
                  backgroundColor: AppColors.maduraRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maduraRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
  }

  void _showPromoHematSheet(BuildContext context, PosProvider pos) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final promoProducts = _getOrderedProducts(pos.products).take(10).toList();
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.maduraRedLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.local_offer_rounded, color: AppColors.maduraRed, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Promo Hemat Hari Ini',
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Diskon spesial kebutuhan harian Warung Madura',
                          style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: ResponsiveHelper.isTablet(context) ? 3 : 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.74,
                  ),
                  itemCount: promoProducts.length,
                  itemBuilder: (_, i) => MaduraProductGridCard(
                    product: promoProducts[i],
                    displayIndex: i,
                    onAdded: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${promoProducts[i].name} ditambahkan!'),
                          backgroundColor: AppColors.maduraRed,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final alertCount = pos.criticalStockProducts.length;
    final badgeAlertText = alertCount > 0 ? '$alertCount' : '2';
    final query = _searchCtrl.text.trim().toLowerCase();

    final orderedAll = _getOrderedProducts(pos.products);
    final List<Product> displayProducts = query.isEmpty
        ? orderedAll
        : orderedAll.where((p) {
            return p.name.toLowerCase().contains(query) ||
                p.category.toLowerCase().contains(query) ||
                p.barcode.toLowerCase().contains(query);
          }).toList();

    final List<Map<String, String>> favoriteCategories = [
      {
        'label': 'Sembako',
        'key': 'Sembako',
        'asset': 'assets/images/cat_sembako.jpg',
      },
      {
        'label': 'Minuman',
        'key': 'Minuman',
        'asset': 'assets/images/cat_minuman.jpg',
      },
      {
        'label': 'Rokok',
        'key': 'Rokok',
        'asset': 'assets/images/cat_rokok.jpg',
      },
      {
        'label': 'Makanan Instan',
        'key': 'Makanan',
        'asset': 'assets/images/cat_makanan_instan.jpg',
      },
      {
        'label': 'Perawatan Rumah',
        'key': 'Rumah Tangga',
        'asset': 'assets/images/cat_perawatan_rumah.jpg',
      },
      {
        'label': 'Snack',
        'key': 'Snack',
        'asset': 'assets/images/cat_snack.jpg',
      },
      {
        'label': 'Perawatan Diri',
        'key': 'Perawatan',
        'asset': 'assets/images/cat_perawatan_diri.jpg',
      },
      {
        'label': 'Lampu Batre',
        'key': 'Lampu Batre',
        'asset': 'assets/images/cat_lampu_batre.jpg',
      },
      {'label': 'Bumbu Dapur', 'key': 'Bumbu & Dapur'},
      {'label': 'Kebutuhan Umum', 'key': 'Kebutuhan Umum'},
    ];

    for (final p in pos.products) {
      final pCat = p.category.trim();
      if (pCat.isEmpty) continue;
      final alreadyIncluded = favoriteCategories.any((c) {
        final key = c['key']!.toLowerCase();
        final label = c['label']!.toLowerCase();
        final pc = pCat.toLowerCase();
        return pc.contains(key) ||
            key.contains(pc) ||
            pc.contains(label) ||
            label.contains(pc);
      });
      if (!alreadyIncluded) {
        favoriteCategories.add({'label': pCat, 'key': pCat});
      }
    }

    final hPad = isSmall ? 12.0 : 16.0;

    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final availW = outerConstraints.maxWidth.isFinite
            ? outerConstraints.maxWidth
            : MediaQuery.of(context).size.width;
        final bannerWidth = (availW - (hPad * 2)).clamp(260.0, 900.0);
        final h0 = bannerWidth / (804 / 344);
        final h1 = bannerWidth / (1024 / 576);
        const topInsideHeader = 78.0;

        final pageViewChild = ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
              PointerDeviceKind.unknown,
            },
          ),
          child: PageView(
            controller: _bannerController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (i) => setState(() => _bannerIndex = i),
            children: [
              _buildImagePromoBanner(
                assetPath: 'assets/images/banner_beranda.jpg',
                fallbackText: 'Belanja Lebih Mudah! Scan Sekarang →',
                gradientColors: const [
                  Color(0xFFFFD600),
                  Color(0xFFFFC107),
                  Color(0xFFE53935),
                ],
                textColor: AppColors.maduraRedDark,
                onTap: () => widget.onNavigateTab(2),
              ),
              _buildImagePromoBanner(
                assetPath: 'assets/images/poster_beranda.jpg',
                fallbackText: 'Belanja Lebih Mudah di Toko Madura!',
                gradientColors: const [
                  Color(0xFFC80C16),
                  Color(0xFFE52D27),
                ],
                textColor: Colors.white,
                onTap: () => widget.onNavigateTab(1),
              ),
              _buildImagePromoBanner(
                assetPath: 'assets/images/poster_beranda_3.jpg',
                fallbackText: 'Segar Setiap Hari! Minuman Dingin Favorit',
                gradientColors: const [
                  Color(0xFFC80C16),
                  Color(0xFFE52D27),
                ],
                textColor: Colors.white,
                onTap: () {
                  if (widget.onSelectCategory != null) {
                    widget.onSelectCategory!('Minuman');
                  } else {
                    pos.setCategory('Minuman');
                    widget.onNavigateTab(1);
                  }
                },
              ),
            ],
          ),
        );

        return Stack(
          children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. HEADER MERAH + BANNER KUNING-MERAH OVERLAP + SLIDER DOTS
                SliverToBoxAdapter(
                  child: AnimatedBuilder(
                    animation: _bannerController,
                    child: pageViewChild,
                    builder: (context, sliderChild) {
                      final page = (_bannerController.hasClients &&
                              _bannerController.position.hasContentDimensions)
                          ? (_bannerController.page ?? _bannerIndex.toDouble())
                          : _bannerIndex.toDouble();
                      final t = page.clamp(0.0, 1.0);
                      final currentBannerHeight = h0 + (h1 - h0) * t;
                      final bannerOverlap = currentBannerHeight - topInsideHeader;

                      return Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Red Header Background (#E53935 with deeper gradient accent)
                              Container(
                                padding: EdgeInsets.only(
                                  top: MediaQuery.of(context).padding.top + 8,
                                  left: hPad,
                                  right: hPad,
                                  bottom: topInsideHeader + 12,
                                ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFC62828), Color(0xFFE53935)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
                    ),
                    child: Column(
                      children: [
                        // Row 1: Logo Keranjang + TOKO MADURA + Pill Hitam Transparan + Lonceng Badge 2
                        Row(
                          children: [
                            MaduraSpeedCartLogo(
                              width: isSmall ? 38 : 44,
                              height: isSmall ? 30 : 35,
                            ),
                            const SizedBox(width: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TOKO',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FontStyle.italic,
                                    letterSpacing: 0.9,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  'MADURA',
                                  style: GoogleFonts.poppins(
                                    color: AppColors.maduraYellow,
                                    fontSize: isSmall ? 16 : 18.5,
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FontStyle.italic,
                                    letterSpacing: 0.2,
                                    height: 1.0,
                                  ),
                                ),
                                SizedBox(
                                  width: isSmall ? 76 : 90,
                                  height: 3.5,
                                  child: const CustomPaint(
                                    painter: YellowSwooshUnderlinePainter(),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Murah • Lengkap • Dekat',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),

                            // Pill Hitam Transparan: Buka 24 Jam + Jl. Raya Madura No.12
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _showAddressEditDialog(context, pos),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isSmall ? 8 : 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.24),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.28),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.access_time_filled_rounded,
                                            color: Colors.white,
                                            size: 11,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Buka 24 Jam',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: isSmall ? 9.5 : 10.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 1),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.location_on_rounded,
                                            color: Colors.white,
                                            size: 11,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              pos.storeProfile.address.isNotEmpty
                                                  ? pos.storeProfile.address
                                                  : 'Jl. Raya Madura No.12',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: isSmall ? 8.5 : 9.5,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.keyboard_arrow_down,
                                            color: Colors.white,
                                            size: 12,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Ikon Lonceng + Badge 2
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => StockAlertBottomSheet.show(context),
                                  icon: const Icon(
                                    Icons.notifications_none_rounded,
                                    color: Colors.white,
                                    size: 25,
                                  ),
                                ),
                                Positioned(
                                  right: 5,
                                  top: 5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.maduraRed,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.2),
                                    ),
                                    child: Text(
                                      badgeAlertText,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Row 2: Search Bar Putih + Tombol Scan Merah di Kanan
                        Container(
                          height: 46,
                          padding: const EdgeInsets.only(left: 14, right: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 21),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (_) => setState(() {}),
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.onSurface,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Cari barang... (contoh: Indomie, Beras)',
                                    hintStyle: GoogleFonts.poppins(
                                      fontSize: isSmall ? 11 : 12.5,
                                      fontWeight: FontWeight.w400,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                  ),
                                ),
                              ),
                              if (_searchCtrl.text.isNotEmpty)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.clear, size: 17, color: Colors.grey),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                ),
                              GestureDetector(
                                onTap: () => widget.onNavigateTab(2),
                                child: Container(
                                  width: 48,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.maduraRed,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_scanner_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                              // 2. BANNER KUNING-MERAH OVERLAP
                              Positioned(
                                left: hPad,
                                right: hPad,
                                bottom: -bannerOverlap,
                                child: SizedBox(
                                  height: currentBannerHeight,
                                  child: sliderChild,
                                ),
                              ),
                            ],
                          ),

                          // Titik-Titik Slider di Bawah Banner (3 dots)
                          Padding(
                            padding: EdgeInsets.only(
                              top: bannerOverlap + 10,
                              bottom: 10,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (i) {
                                final active = _bannerIndex == i;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  width: active ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.maduraRed
                                        : const Color(0xFFCBD5E1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

            // 3. MENU 5 IKON DI BAWAH BANNER (Kotak Putih Rounded + Ikon Merah)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isSmall ? 10 : 14, vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildQuickActionItem(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Scan\nBarcode',
                      onTap: () => widget.onNavigateTab(2),
                    ),
                    _buildQuickActionItem(
                      icon: Icons.shopping_basket_rounded,
                      label: 'Belanja\nCepat',
                      onTap: () => widget.onNavigateTab(1),
                    ),
                    _buildQuickActionItem(
                      icon: Icons.local_offer_rounded,
                      label: 'Promo\nHemat',
                      onTap: () => _showPromoHematSheet(context, pos),
                    ),
                    _buildQuickActionItem(
                      icon: Icons.list_alt_rounded,
                      label: 'Kategori',
                      onTap: () => widget.onNavigateTab(1),
                    ),
                    _buildQuickActionItem(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Top Up\n& Bayar',
                      onTap: () => _showTopUpAndPosMenu(context, pos),
                    ),
                  ],
                ),
              ),
            ),

            // 4. KATEGORI FAVORIT (Horizontal Scrollable dengan Foto Produk di Kotak Putih Rounded)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.maduraRed,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kategori Favorit',
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigateTab(1),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lihat Semua',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.maduraRed,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.maduraRed,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 112,
                child: Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent && _catScrollController.hasClients) {
                      final delta = event.scrollDelta.dy + event.scrollDelta.dx;
                      final newOffset = (_catScrollController.offset + delta)
                          .clamp(0.0, _catScrollController.position.maxScrollExtent);
                      _catScrollController.jumpTo(newOffset);
                    }
                  },
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                        PointerDeviceKind.trackpad,
                        PointerDeviceKind.stylus,
                        PointerDeviceKind.unknown,
                      },
                    ),
                    child: ListView.separated(
                      controller: _catScrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      scrollDirection: Axis.horizontal,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      itemCount: favoriteCategories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (ctx, i) {
                        final cat = favoriteCategories[i];
                        final assetPath = cat['asset'];
                        return GestureDetector(
                          onTap: () {
                            if (widget.onSelectCategory != null) {
                              widget.onSelectCategory!(cat['key']!);
                            } else {
                              pos.setCategory(cat['key']!);
                              widget.onNavigateTab(1);
                            }
                          },
                          child: Container(
                            width: 84,
                            padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.045),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.045),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: assetPath != null
                                      ? Image.asset(
                                          assetPath,
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              MaduraCategoryVisual(
                                            categoryKey: cat['key']!,
                                            size: 56,
                                          ),
                                        )
                                      : MaduraCategoryVisual(
                                          categoryKey: cat['key']!,
                                          size: 56,
                                        ),
                                ),
                                const SizedBox(height: 5),
                                Flexible(
                                  child: Text(
                                    cat['label']!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.2,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF15192C),
                                      height: 1.12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            // 5. PRODUK TERDEKAT HEADER
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.maduraRed,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        query.isEmpty
                            ? 'Produk Terdekat'
                            : 'Hasil Pencarian (${displayProducts.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigateTab(1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.maduraRed,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat Semua',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 14),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 6. GRID 2 KOLOM PRODUK TERDEKAT
            if (displayProducts.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 54, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text(
                        'Barang "$query" tidak ditemukan.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  pos.cart.isNotEmpty ? 96 : 24,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isTablet ? 4 : 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: isTablet ? 0.78 : (isSmall ? 0.72 : 0.76),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = displayProducts[index];
                      return MaduraProductGridCard(
                        product: product,
                        displayIndex: index,
                        onAdded: () {
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} masuk keranjang!'),
                              backgroundColor: AppColors.maduraRed,
                              duration: const Duration(milliseconds: 900),
                            ),
                          );
                        },
                      );
                    },
                    childCount: displayProducts.length,
                  ),
                ),
              ),
          ],
        ),

        // 7. MINI CART DI ATAS BOTTOM NAV (1 Barang Rp 3.000 + Lanjut Checkout ->)
        if (pos.cart.isNotEmpty)
          Positioned(
            left: 14,
            right: 14,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => widget.onNavigateTab(3),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(
                                Icons.shopping_cart_outlined,
                                color: AppColors.maduraRed,
                                size: 28,
                              ),
                              Positioned(
                                top: -5,
                                right: -6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: const BoxDecoration(
                                    color: AppColors.maduraRed,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${pos.cartTotalQuantity}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${pos.cartTotalQuantity} Barang',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(pos.cartTotalAmount),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.maduraRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.maduraRed,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmall ? 12 : 18,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lanjut Checkout',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
      },
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.maduraRed, size: 24),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.onSurface,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Banner gambar yang dapat digeser pada slider Beranda (3 slide)
  Widget _buildImagePromoBanner({
    required String assetPath,
    required String fallbackText,
    required List<Color> gradientColors,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.all(16),
            child: Text(
              fallbackText,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
