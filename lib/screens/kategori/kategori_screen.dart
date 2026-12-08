import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../../widgets/product_image.dart';

class KategoriScreen extends StatefulWidget {
  final VoidCallback onBackToHome;
  final VoidCallback onOpenCart;

  const KategoriScreen({
    super.key,
    required this.onBackToHome,
    required this.onOpenCart,
  });

  @override
  State<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends State<KategoriScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showAllGrid = false;

  final List<Map<String, String>> _gridCategories = const [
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
      'label': 'Makanan\nInstan',
      'key': 'Makanan',
      'asset': 'assets/images/cat_makanan_instan.jpg',
    },
    {
      'label': 'Perawatan\nRumah',
      'key': 'Rumah Tangga',
      'asset': 'assets/images/cat_perawatan_rumah.jpg',
    },
    {
      'label': 'Snack',
      'key': 'Snack',
      'asset': 'assets/images/cat_snack.jpg',
    },
    {
      'label': 'Perawatan\nDiri',
      'key': 'Perawatan',
      'asset': 'assets/images/cat_perawatan_diri.jpg',
    },
    {
      'label': 'Lampu Batre',
      'key': 'Lampu Batre',
      'asset': 'assets/images/cat_lampu_batre.jpg',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Product> _filterProducts(PosProvider pos) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final cat = pos.selectedCategory;

    return pos.products.where((p) {
      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.barcode.toLowerCase().contains(q);
      if (!matchesQuery) return false;

      if (cat == 'Semua') return true;
      final pCat = p.category.toLowerCase();
      final sCat = cat.toLowerCase();
      if (sCat == 'makanan') {
        return pCat.contains('makanan') || pCat.contains('mie') || pCat.contains('bumbu') || pCat.contains('sembako');
      }
      if (sCat == 'rumah tangga') {
        return pCat.contains('rumah') || pCat.contains('umum') || pCat.contains('kebersihan');
      }
      if (sCat == 'lampu batre') {
        return pCat.contains('lampu') ||
            pCat.contains('batre') ||
            pCat.contains('baterai') ||
            pCat.contains('elektronik') ||
            pCat.contains('umum');
      }
      if (sCat.contains('&')) {
        final parts = sCat.split('&').map((e) => e.trim()).toList();
        return parts.any((part) => pCat.contains(part) || part.contains(pCat));
      }
      return pCat.contains(sCat) || sCat.contains(pCat);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final filtered = _filterProducts(pos);
    final popularList = filtered.isNotEmpty ? filtered.take(8).toList() : pos.products.take(8).toList();

    return Column(
      children: [
        // 1. RED APP BAR + WHITE SEARCH PILL + BANNER MENYATU
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFC80C10), Color(0xFFD81518)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 4,
                  left: 8,
                  right: 8,
                  bottom: 8,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          onPressed: widget.onBackToHome,
                        ),
                        const Expanded(
                          child: Text(
                            'Kategori',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
                              onPressed: widget.onOpenCart,
                            ),
                            if (pos.cartTotalQuantity > 0)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.maduraYellowBright,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.maduraRedDark, width: 1),
                                  ),
                                  child: Text(
                                    '${pos.cartTotalQuantity}',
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
                      ],
                    ),
                    const SizedBox(height: 4),
                    // White Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  hintText: 'Cari kategori atau produk...',
                                  hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                                  border: InputBorder.none,
                                  isDense: true,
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
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Banner Lengkap & Hemat menyatu langsung di bawah kotak pencarian
              ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 0.56,
                  child: Image.asset(
                    'assets/images/banner_kategori.jpg',
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    errorBuilder: (_, __, ___) => Container(
                      height: 110,
                      color: AppColors.maduraYellow,
                      alignment: Alignment.center,
                      child: const Text(
                        'Lengkap dan Hemat! di Toko Madura',
                        style: TextStyle(
                          color: AppColors.maduraRedDark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. BODY CONTENT
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 4x2 Category Grid (8 Items)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _gridCategories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isTablet ? 8 : 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: isSmall ? 0.74 : 0.78,
                  ),
                  itemBuilder: (ctx, i) {
                    final cat = _gridCategories[i];
                    final catKey = cat['key']!;
                    final assetPath = cat['asset'];
                    final isSelected = pos.selectedCategory == catKey && catKey != 'Semua';
                    final iconSize = isSmall ? 46.0 : 52.0;

                    return GestureDetector(
                      onTap: () {
                        if (catKey == 'Semua' || isSelected) {
                          pos.setCategory('Semua');
                          setState(() => _showAllGrid = true);
                        } else {
                          pos.setCategory(catKey);
                          setState(() => _showAllGrid = true);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 6, 4, 5),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.maduraRedLight : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.maduraRed
                                : Colors.black.withValues(alpha: 0.045),
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: assetPath != null
                                  ? Image.asset(
                                      assetPath,
                                      width: iconSize,
                                      height: iconSize,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          MaduraCategoryVisual(
                                        categoryKey: catKey,
                                        size: iconSize,
                                      ),
                                    )
                                  : MaduraCategoryVisual(
                                      categoryKey: catKey,
                                      size: iconSize,
                                    ),
                            ),
                            const SizedBox(height: 4),
                            Flexible(
                              child: Text(
                                cat['label']!,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isSmall ? 9.5 : 10,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w700,
                                  color: isSelected
                                      ? AppColors.maduraRed
                                      : const Color(0xFF15192C),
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
                const SizedBox(height: 18),

                // Produk Populer Section Header
                Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded, color: AppColors.maduraRed, size: 20),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        pos.selectedCategory == 'Semua'
                            ? 'Produk Populer'
                            : 'Kategori: ${pos.selectedCategory}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        pos.setCategory('Semua');
                        setState(() => _showAllGrid = !_showAllGrid);
                      },
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lihat Semua',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.maduraRed,
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: AppColors.maduraRed, size: 17),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Horizontal Popular Product Cards (matching Reference 1 Top-Left)
                SizedBox(
                  height: 92,
                  child: popularList.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada produk pada kategori ini.',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: popularList.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (ctx, i) {
                            final product = popularList[i];
                            return GestureDetector(
                              onTap: () => showMaduraProductDetail(context, product),
                              child: Container(
                                width: isSmall ? 185 : 205,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: ProductImage(
                                        imageUrl: product.imageUrl,
                                        width: 62,
                                        height: 68,
                                        fit: BoxFit.contain,
                                        iconSize: 28,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.onSurface,
                                              height: 1.15,
                                            ),
                                          ),
                                          const Spacer(),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  CurrencyFormatter.format(product.sellPrice),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.maduraRed,
                                                  ),
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: product.stock > 0
                                                    ? () {
                                                        pos.addToCart(product);
                                                        ScaffoldMessenger.of(context).clearSnackBars();
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(
                                                            content: Text('${product.name} masuk keranjang!'),
                                                            backgroundColor: AppColors.maduraRed,
                                                            duration: const Duration(milliseconds: 900),
                                                          ),
                                                        );
                                                      }
                                                    : null,
                                                child: Container(
                                                  width: 24,
                                                  height: 24,
                                                  decoration: BoxDecoration(
                                                    color: product.stock > 0
                                                        ? AppColors.maduraRed
                                                        : Colors.grey.shade300,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(Icons.add, color: Colors.white, size: 16),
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
                          },
                        ),
                ),

                // Grid produk hasil filter / seluruh barang jika user memilih kategori atau mengetik pencarian
                if (_showAllGrid || _searchCtrl.text.trim().isNotEmpty || pos.selectedCategory != 'Semua') ...[
                  const SizedBox(height: 18),
                  Text(
                    'Semua Produk (${filtered.length})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 42, color: Colors.grey),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada produk yang cocok',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isTablet ? 4 : 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: isSmall ? 0.72 : 0.76,
                      ),
                      itemBuilder: (ctx, i) => MaduraProductGridCard(
                        product: filtered[i],
                        onAdded: () {
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${filtered[i].name} masuk keranjang!'),
                              backgroundColor: AppColors.maduraRed,
                              duration: const Duration(milliseconds: 900),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
