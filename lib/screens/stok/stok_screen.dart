import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/barcode_scanner_modal.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../../widgets/product_image.dart';
import 'add_edit_product_dialog.dart';

class StokScreen extends StatefulWidget {
  const StokScreen({super.key});

  @override
  State<StokScreen> createState() => _StokScreenState();
}

class _StokScreenState extends State<StokScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _activeFilter = 'all'; // 'all', 'safe', 'critical', or category filter

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatRpSpaced(double amount) {
    return 'Rp ${CurrencyFormatter.formatShortNumber(amount.round())}';
  }

  Future<void> _openBarcodeScanner(BuildContext context) async {
    final barcode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarcodeScannerModal(
        showAddToCart: false,
        initialQuery: _searchCtrl.text,
      ),
    );

    if (barcode == null || barcode.isEmpty || !context.mounted) return;

    final pos = Provider.of<PosProvider>(context, listen: false);
    final normScan = barcode.trim().toLowerCase();
    Product? matched;
    for (final p in pos.products) {
      if (p.barcode.trim().toLowerCase() == normScan) {
        matched = p;
        break;
      }
    }

    if (matched != null) {
      setState(() {
        _searchCtrl.text = barcode;
        _activeFilter = 'all';
      });
      _showQuickRestockDialog(context, matched);
    } else {
      AddEditProductDialog.show(context, initialBarcode: barcode);
    }
  }

  void _showAddOrEditProductDialog(
    BuildContext context, {
    Product? product,
    String? initialBarcode,
  }) {
    AddEditProductDialog.show(
      context,
      productToEdit: product,
      initialBarcode: initialBarcode,
    );
  }

  void _showFilterSheet(BuildContext context) {
    final filters = <Map<String, String>>[
      {'key': 'all', 'label': 'Semua Produk'},
      {'key': 'safe', 'label': 'Stok Aman'},
      {'key': 'critical', 'label': 'Stok Menipis'},
      {'key': 'sembako', 'label': 'Kategori: Sembako'},
      {'key': 'minuman', 'label': 'Kategori: Minuman'},
      {'key': 'makanan', 'label': 'Kategori: Makanan Instan'},
      {'key': 'perawatan', 'label': 'Kategori: Perawatan'},
      {'key': 'rokok', 'label': 'Kategori: Rokok'},
      {'key': 'snack', 'label': 'Kategori: Snack'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.filter_alt_rounded, color: AppColors.maduraRed),
                const SizedBox(width: 8),
                Text(
                  'Filter Daftar Stok',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: filters.map((f) {
                final isSelected = _activeFilter == f['key'];
                return ChoiceChip(
                  label: Text(
                    f['label']!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.maduraRed,
                  backgroundColor: const Color(0xFFF1F5F9),
                  side: BorderSide.none,
                  onSelected: (_) {
                    setState(() => _activeFilter = f['key']!);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickRestockDialog(BuildContext context, Product product) {
    final pos = Provider.of<PosProvider>(context, listen: false);
    final qtyCtrl = TextEditingController(text: '10');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.add_box_rounded, color: AppColors.maduraRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tambah Stok Barang',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            Text(
              'Stok saat ini: ${product.stock} ${product.unit}',
              style: GoogleFonts.poppins(fontSize: 12, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Jumlah Tambahan (${product.unit})',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [5, 10, 20, 50].map((n) {
                return ActionChip(
                  label: Text('+$n'),
                  onPressed: () => qtyCtrl.text = n.toString(),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final add = int.tryParse(qtyCtrl.text) ?? 0;
              if (add > 0) {
                pos.quickRestock(product.id, add);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Stok ${product.name} bertambah $add ${product.unit}!'),
                    backgroundColor: const Color(0xFF15803D),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maduraRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Simpan Restok'),
          ),
        ],
      ),
    );
  }

  List<Product> _filteredProducts(PosProvider pos) {
    List<Product> displayList = pos.products.where((p) {
      if (_activeFilter == 'critical') return p.isCriticalStock;
      if (_activeFilter == 'safe') return !p.isCriticalStock;
      if (_activeFilter == 'sembako') {
        return p.category.toLowerCase().contains('sembako');
      }
      if (_activeFilter == 'minuman') {
        return p.category.toLowerCase().contains('minuman');
      }
      if (_activeFilter == 'makanan') {
        return p.category.toLowerCase().contains('makanan') ||
            p.category.toLowerCase().contains('mie');
      }
      if (_activeFilter == 'perawatan') {
        return p.category.toLowerCase().contains('perawatan');
      }
      if (_activeFilter == 'rokok') {
        return p.category.toLowerCase().contains('rokok');
      }
      if (_activeFilter == 'snack') {
        return p.category.toLowerCase().contains('snack');
      }
      return true;
    }).toList();

    if (_searchCtrl.text.isNotEmpty) {
      final q = _searchCtrl.text.toLowerCase().trim();
      final qNoSpaces = q.replaceAll(RegExp(r'\s+'), '');
      final qDigits = q.replaceAll(RegExp(r'\D'), '');
      final qTrimZero = qDigits.replaceFirst(RegExp(r'^0+'), '');

      bool matchProduct(Product p) {
        if (p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.barcode.toLowerCase().contains(q) ||
            p.supplier.toLowerCase().contains(q) ||
            p.id.toLowerCase().contains(q)) {
          return true;
        }
        if (qNoSpaces.isNotEmpty) {
          final pbClean = p.barcode.toLowerCase().replaceAll(RegExp(r'\s+'), '');
          if (pbClean.contains(qNoSpaces) || qNoSpaces.contains(pbClean)) {
            return true;
          }
        }
        if (qDigits.isNotEmpty) {
          final pbDigits = p.barcode.replaceAll(RegExp(r'\D'), '');
          if (pbDigits.isNotEmpty) {
            if (pbDigits == qDigits ||
                pbDigits.contains(qDigits) ||
                qDigits.contains(pbDigits)) {
              return true;
            }
            final pbTrimZero = pbDigits.replaceFirst(RegExp(r'^0+'), '');
            if (qTrimZero.isNotEmpty &&
                (pbTrimZero == qTrimZero ||
                    pbTrimZero.contains(qTrimZero) ||
                    qTrimZero.contains(pbTrimZero))) {
              return true;
            }
          }
        }
        return false;
      }

      final searchMatches = displayList.where(matchProduct).toList();
      displayList = searchMatches.isEmpty
          ? pos.products.where(matchProduct).toList()
          : searchMatches;
    }

    return displayList;
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final displayList = _filteredProducts(pos);

    final totalCount = pos.products.length;
    final menipisCount = pos.products.where((p) => p.isCriticalStock).length;
    final amanCount = totalCount - menipisCount;

    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. TOP CURVED TOKO MADURA HEADER WITH STOREFRONT
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TokoMaduraBannerHeader(
              title: 'Kelola Stok',
              subtitle: 'Pantau dan kelola stok barang di toko Anda',
              icon: Icons.view_in_ar_rounded,
            ),
          ),

          // 2. OVERLAPPING WHITE BODY SHEET + BOTTOM STICKY BAR
          Positioned.fill(
            top: topPad + 128,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        // Search Bar + Filter Button + Quick Add Product Icon
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4F6F9),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.search_rounded,
                                        color: Color(0xFF475569),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _searchCtrl,
                                          onChanged: (_) => setState(() {}),
                                          style: GoogleFonts.poppins(fontSize: 13),
                                          decoration: InputDecoration(
                                            hintText: 'Cari produk...',
                                            hintStyle: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: const Color(0xFF94A3B8),
                                            ),
                                            border: InputBorder.none,
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      if (_searchCtrl.text.isNotEmpty)
                                        GestureDetector(
                                          onTap: () => setState(() => _searchCtrl.clear()),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Filter Button
                              GestureDetector(
                                onTap: () => _showFilterSheet(context),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: _activeFilter != 'all'
                                        ? const Color(0xFFFFF1F2)
                                        : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _activeFilter != 'all'
                                          ? AppColors.maduraRed
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.filter_alt_outlined,
                                    color: Color(0xFFD01119),
                                    size: 21,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Quick Add New Product Button
                              GestureDetector(
                                onTap: () => _showAddOrEditProductDialog(context),
                                child: Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD01119),
                                    borderRadius: BorderRadius.circular(21),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                                      if (!isSmall) ...[
                                        const SizedBox(width: 2),
                                        Text(
                                          'Produk',
                                          style: GoogleFonts.poppins(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 3 SUMMARY CARDS: Total Produk, Stok Aman, Stok Menipis
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildSummaryStatCard(
                                  icon: Icons.inventory_2_rounded,
                                  iconColor: const Color(0xFFD01119),
                                  label: 'Total Produk',
                                  value: '$totalCount',
                                  valueColor: const Color(0xFF0F172A),
                                  isSelected: _activeFilter == 'all',
                                  onTap: () => setState(() => _activeFilter = 'all'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildSummaryStatCard(
                                  icon: Icons.check_circle_rounded,
                                  iconColor: const Color(0xFF16A34A),
                                  label: 'Stok Aman',
                                  value: '$amanCount',
                                  valueColor: const Color(0xFF0F172A),
                                  isSelected: _activeFilter == 'safe',
                                  onTap: () => setState(() {
                                    _activeFilter = _activeFilter == 'safe' ? 'all' : 'safe';
                                  }),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildSummaryStatCard(
                                  icon: Icons.warning_rounded,
                                  iconColor: const Color(0xFFF59E0B),
                                  label: 'Stok Menipis',
                                  value: '$menipisCount',
                                  valueColor: const Color(0xFFD01119),
                                  isSelected: _activeFilter == 'critical',
                                  onTap: () => setState(() {
                                    _activeFilter =
                                        _activeFilter == 'critical' ? 'all' : 'critical';
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // PRODUCT LIST
                        Expanded(
                          child: displayList.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          size: 52,
                                          color: Colors.grey.shade300,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'Produk tidak ditemukan',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Coba kata kunci lain atau tambah produk baru.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                            fontSize: 11.5,
                                            color: const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: displayList.length,
                                  itemBuilder: (ctx, i) => _buildProductRowCard(
                                    context,
                                    pos,
                                    displayList[i],
                                    isSmall,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),

                  // 3. BOTTOM RED SCAN BAR + DECORATIVE WAVE RIBBON
                  Container(
                    color: Colors.white,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                          child: SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () => _openBarcodeScanner(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFC80C16),
                                foregroundColor: Colors.white,
                                elevation: 2,
                                shadowColor:
                                    const Color(0xFFC80C16).withValues(alpha: 0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Spacer(),
                                  const Icon(Icons.qr_code_scanner_rounded, size: 22),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Scan Barcode Produk',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.chevron_right_rounded, size: 22),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 26,
                          width: double.infinity,
                          child: CustomPaint(painter: TokoMaduraBottomWavePainter()),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStatCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF8F8) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFFD01119) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10.2,
                color: const Color(0xFF475569),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductRowCard(
    BuildContext context,
    PosProvider pos,
    Product product,
    bool isSmall,
  ) {
    final isOutOfStock = product.stock <= 0;
    final isMenipis = product.isCriticalStock;

    final Color stockBg;
    final Color stockFg;
    if (isOutOfStock) {
      stockBg = const Color(0xFFFEE2E2);
      stockFg = const Color(0xFFB91C1C);
    } else if (isMenipis) {
      stockBg = const Color(0xFFFEF3C7);
      stockFg = const Color(0xFFB45309);
    } else {
      stockBg = const Color(0xFFDCFCE7);
      stockFg = const Color(0xFF15803D);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(isSmall ? 9 : 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Product Thumbnail
          Container(
            width: isSmall ? 50 : 56,
            height: isSmall ? 50 : 56,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ProductImage(
                imageUrl: product.imageUrl,
                fit: BoxFit.contain,
                iconSize: 24,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Name, Category, Stock Pill & Price
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: isSmall ? 12.5 : 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  product.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: stockBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOutOfStock
                            ? 'Habis: 0 ${product.unit}'
                            : 'Stok: ${product.stock} ${product.unit}',
                        style: GoogleFonts.poppins(
                          fontSize: 10.2,
                          fontWeight: FontWeight.bold,
                          color: stockFg,
                        ),
                      ),
                    ),
                    Text(
                      _formatRpSpaced(product.sellPrice),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFD01119),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right Actions: Edit & + Tambah
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _showAddOrEditProductDialog(context, product: product),
                child: Container(
                  width: 78,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.edit, size: 12.5, color: Color(0xFF334155)),
                      const SizedBox(width: 4),
                      Text(
                        'Edit',
                        style: GoogleFonts.poppins(
                          fontSize: 10.8,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _showQuickRestockDialog(context, product),
                child: Container(
                  width: 78,
                  padding: const EdgeInsets.symmetric(vertical: 5.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD01119),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '+ Tambah',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared curved Toko Madura header used by Kelola Stok & Tambah/Edit Produk
class TokoMaduraBannerHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool circleIcon;
  final Widget? trailingAction;

  const TokoMaduraBannerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.circleIcon = false,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final isSmall = ResponsiveHelper.isSmallScreen(context);

    return SizedBox(
      height: topPad + 148,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Red + Yellow curved base background
          const CustomPaint(painter: _TokoMaduraBannerBgPainter()),

          // Right storefront background photo cleanly blended into red
          Positioned(
            right: -10,
            top: 0,
            bottom: 10,
            width: 170,
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.transparent, Colors.white, Colors.white],
                stops: [0.0, 0.45, 1.0],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: Opacity(
                opacity: 0.72,
                child: Image.asset(
                  'assets/images/toko_madura_store.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),

          // Foreground content: Back button + TOKO MADURA + Screen Title
          Padding(
            padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFFD01119),
                          size: 20,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const MaduraSpeedCartLogo(
                              width: 34,
                              height: 26,
                              cartColor: Colors.white,
                              streakColor: Color(0xFFFFEA00),
                            ),
                            const SizedBox(width: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'TOKO',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.white,
                                    height: 0.95,
                                  ),
                                ),
                                Text(
                                  'MADURA',
                                  style: GoogleFonts.poppins(
                                    fontSize: isSmall ? 16 : 18,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    color: const Color(0xFFFFEA00),
                                    height: 0.96,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                SizedBox(
                                  width: isSmall ? 74 : 84,
                                  height: 5,
                                  child: const CustomPaint(
                                    painter: YellowSwooshUnderlinePainter(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: trailingAction ?? const SizedBox.shrink(),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    circleIcon
                        ? Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              color: const Color(0xFFD01119),
                              size: 22,
                            ),
                          )
                        : Icon(icon, color: Colors.white, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: isSmall ? 17 : 19.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.92),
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
    );
  }
}

class _TokoMaduraBannerBgPainter extends CustomPainter {
  const _TokoMaduraBannerBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final yellowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD600), Color(0xFFFFEA00)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), yellowPaint);

    final redPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBA0C16), Color(0xFFE31B23)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final redPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.78)
      ..quadraticBezierTo(w * 0.62, h * 0.96, 0, h * 0.88)
      ..close();
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant _TokoMaduraBannerBgPainter oldDelegate) => false;
}

class TokoMaduraBottomWavePainter extends CustomPainter {
  const TokoMaduraBottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final yellowPaint = Paint()..color = const Color(0xFFFFD600);
    final yellowPath = Path()
      ..moveTo(0, h * 0.25)
      ..quadraticBezierTo(w * 0.30, h * 0.95, w * 0.68, h * 0.30)
      ..quadraticBezierTo(w * 0.86, 0, w, h * 0.18)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    final redPaint = Paint()..color = const Color(0xFFD01119);
    final redPath = Path()
      ..moveTo(0, h * 0.52)
      ..quadraticBezierTo(w * 0.34, h * 1.05, w * 0.74, h * 0.45)
      ..quadraticBezierTo(w * 0.90, h * 0.22, w, h * 0.36)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant TokoMaduraBottomWavePainter oldDelegate) => false;
}
