import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/pos_provider.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/barcode_scanner_modal.dart';
import '../../widgets/product_image.dart';
import 'stok_screen.dart';

class AddEditProductDialog extends StatefulWidget {
  final Product? productToEdit;
  final String? initialBarcode;

  const AddEditProductDialog({
    super.key,
    this.productToEdit,
    this.initialBarcode,
  });

  static Future<void> show(
    BuildContext context, {
    Product? productToEdit,
    String? initialBarcode,
  }) {
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditProductDialog(
          productToEdit: productToEdit,
          initialBarcode: initialBarcode,
        ),
      ),
    );
  }

  @override
  State<AddEditProductDialog> createState() => _AddEditProductDialogState();
}

class _AddEditProductDialogState extends State<AddEditProductDialog> {
  late TextEditingController _barcodeCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _costPriceCtrl;
  late TextEditingController _sellPriceCtrl;
  late TextEditingController _stockCtrl;
  late TextEditingController _minAlertCtrl;
  late TextEditingController _unitCtrl;
  late TextEditingController _imageUrlCtrl;
  late TextEditingController _descCtrl;

  String? _selectedCategory;
  bool _isUploadingPhoto = false;
  bool _isSaving = false;
  bool _showAdvanced = false;

  final List<String> _categoryOptions = [
    'Sembako',
    'Minuman',
    'Makanan Instan',
    'Rokok',
    'Snack',
    'Perawatan Diri',
    'Perawatan Rumah',
    'Lampu Batre',
    'Bumbu & Dapur',
    'Kebutuhan Umum',
    'Sembako & Beras',
    'Minuman Dingin',
    'Rokok & Snack',
  ];

  final List<String> _unitOptions = [
    'pcs',
    'kg',
    'liter',
    'bungkus',
    'botol',
    'karung',
    'renceng',
    'pouch',
  ];

  final List<Map<String, String>> _presetPhotos = [
    {'title': 'Indomie', 'url': 'assets/images/indomie_goreng.jpg'},
    {'title': 'Bimoli 2L', 'url': 'assets/images/minyak_bimoli.jpg'},
    {'title': 'Teh Pucuk', 'url': 'assets/images/teh_pucuk.webp'},
    {'title': 'Le Minerale', 'url': 'assets/images/le_minerale.jpg'},
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _barcodeCtrl = TextEditingController(
      text: p?.barcode ?? widget.initialBarcode ?? '',
    );
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _costPriceCtrl = TextEditingController(
      text: p != null ? p.costPrice.toInt().toString() : '',
    );
    _sellPriceCtrl = TextEditingController(
      text: p != null ? p.sellPrice.toInt().toString() : '',
    );
    _stockCtrl = TextEditingController(
      text: p != null ? p.stock.toString() : '',
    );
    _minAlertCtrl = TextEditingController(
      text: p != null ? p.minStockAlert.toString() : '5',
    );
    _unitCtrl = TextEditingController(text: p?.unit ?? 'pcs');
    _imageUrlCtrl = TextEditingController(text: p?.imageUrl ?? '');
    _descCtrl = TextEditingController(
      text: (p != null && p.supplier != 'Distributor Utama') ? p.supplier : '',
    );

    if (p != null && p.category.trim().isNotEmpty) {
      if (!_categoryOptions.contains(p.category.trim())) {
        _categoryOptions.insert(0, p.category.trim());
      }
      _selectedCategory = p.category.trim();
    }
  }

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _nameCtrl.dispose();
    _costPriceCtrl.dispose();
    _sellPriceCtrl.dispose();
    _stockCtrl.dispose();
    _minAlertCtrl.dispose();
    _unitCtrl.dispose();
    _imageUrlCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _openScanner() async {
    final barcode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BarcodeScannerModal(showAddToCart: false),
    );

    if (barcode != null && barcode.isNotEmpty && mounted) {
      setState(() {
        _barcodeCtrl.text = barcode;
      });
    }
  }

  Future<void> _pickAndUploadPhoto(
    ImageSource source, [
    StateSetter? setModalState,
  ]) async {
    try {
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 82,
      );

      if (pickedFile == null) return;

      if (setModalState != null) {
        setModalState(() => _isUploadingPhoto = true);
      }
      setState(() => _isUploadingPhoto = true);

      final bytes = await pickedFile.readAsBytes();
      final uploadedUrl = FirestoreService().processProductImageBase64(bytes);

      if (mounted) {
        setState(() {
          _imageUrlCtrl.text = uploadedUrl;
          _isUploadingPhoto = false;
        });
        if (setModalState != null) {
          setModalState(() => _isUploadingPhoto = false);
        }
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto barang berhasil dipilih & siap disimpan!'),
            backgroundColor: Color(0xFF15803D),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
        if (setModalState != null) {
          setModalState(() => _isUploadingPhoto = false);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil/mengunggah foto: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _openPhotoPicker() {
    final manualUrlCtrl = TextEditingController(text: _imageUrlCtrl.text);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setPickerState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 20,
            left: 20,
            right: 20,
          ),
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
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Upload / Pilih Foto Produk',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _isUploadingPhoto
                          ? null
                          : () => _pickAndUploadPhoto(
                                ImageSource.gallery,
                                setPickerState,
                              ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFDBEAFE),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.photo_library_rounded,
                                color: Color(0xFF2563EB),
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Galeri / File',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E40AF),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pilih foto dari HP',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: Colors.blue.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _isUploadingPhoto
                          ? null
                          : () => _pickAndUploadPhoto(
                                ImageSource.camera,
                                setPickerState,
                              ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFBBF7D0),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFDCFCE7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Color(0xFF16A34A),
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Foto Kamera',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF166534),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Potret langsung',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_isUploadingPhoto) ...[
                const SizedBox(height: 14),
                const LinearProgressIndicator(
                  backgroundColor: Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.maduraRed),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: manualUrlCtrl,
                decoration: InputDecoration(
                  labelText: 'Atau masukkan URL foto manual',
                  hintText: 'https://...',
                  prefixIcon: const Icon(Icons.link),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check),
                    onPressed: () {
                      setState(() {
                        _imageUrlCtrl.text = manualUrlCtrl.text.trim();
                      });
                      Navigator.pop(ctx);
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Foto Cepat Produk Warung:',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presetPhotos.map((item) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _imageUrlCtrl.text = item['url']!;
                      });
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      width: 78,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: ProductImage(
                              imageUrl: item['url']!,
                              width: 56,
                              height: 46,
                              fit: BoxFit.contain,
                              iconSize: 22,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item['title']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final p = widget.productToEdit;
    if (p == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Produk?'),
        content: Text('Apakah Anda yakin ingin menghapus "${p.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await Provider.of<PosProvider>(
                  context,
                  listen: false,
                ).deleteProduct(p.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Produk "${p.name}" berhasil dihapus!'),
                      backgroundColor: const Color(0xFF15803D),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menghapus produk: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _onSave() async {
    if (_isSaving) return;

    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama produk wajib diisi!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_sellPriceCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga jual wajib diisi!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final pos = Provider.of<PosProvider>(context, listen: false);
      final cleanSell = _sellPriceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final sell = double.tryParse(cleanSell) ?? 0.0;
      final cleanCost = _costPriceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final parsedCost = double.tryParse(cleanCost);
      final cost = parsedCost ?? (sell * 0.85).roundToDouble();
      final stock = int.tryParse(_stockCtrl.text.trim()) ?? 10;
      final minAlert = int.tryParse(_minAlertCtrl.text.trim()) ?? 5;
      final barcode = _barcodeCtrl.text.trim().isEmpty
          ? '899${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}'
          : _barcodeCtrl.text.trim();
      final unit = _unitCtrl.text.trim().isEmpty ? 'pcs' : _unitCtrl.text.trim();
      final category = _selectedCategory ?? 'Sembako';
      final imageUrl = _imageUrlCtrl.text.trim();
      final supplierNote = _descCtrl.text.trim().isEmpty
          ? (widget.productToEdit?.supplier ?? 'Distributor Utama')
          : _descCtrl.text.trim();

      if (widget.productToEdit != null) {
        final updated = widget.productToEdit!.copyWith(
          name: _nameCtrl.text.trim(),
          barcode: barcode,
          category: category,
          unit: unit,
          costPrice: cost,
          sellPrice: sell,
          stock: stock,
          minStockAlert: minAlert,
          imageUrl: imageUrl,
          supplier: supplierNote,
        );
        await pos.updateProduct(updated);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Produk "${updated.name}" berhasil diperbarui!'),
              backgroundColor: const Color(0xFF15803D),
            ),
          );
        }
      } else {
        final newProd = Product(
          id: DateTime.now().millisecondsSinceEpoch.toString().substring(7),
          name: _nameCtrl.text.trim(),
          barcode: barcode,
          category: category,
          unit: unit,
          costPrice: cost,
          sellPrice: sell,
          stock: stock,
          minStockAlert: minAlert,
          imageUrl: imageUrl,
          supplier: supplierNote,
        );
        await pos.addProduct(newProd);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Produk "${newProd.name}" berhasil disimpan!'),
              backgroundColor: const Color(0xFF15803D),
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan produk: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildRequiredLabel(String title, {bool required = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: RichText(
        text: TextSpan(
          text: title,
          style: GoogleFonts.poppins(
            fontSize: 12.2,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
          children: required
              ? [
                  TextSpan(
                    text: ' *',
                    style: GoogleFonts.poppins(
                      fontSize: 12.2,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFD01119),
                    ),
                  ),
                ]
              : const [],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        fontSize: 12.5,
        color: const Color(0xFF94A3B8),
      ),
      filled: true,
      fillColor: Colors.white,
      prefixIcon: prefixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.maduraRed, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.productToEdit != null;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. TOP CURVED TOKO MADURA HEADER
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TokoMaduraBannerHeader(
              title: isEdit ? 'Edit Produk' : 'Tambah Produk',
              subtitle: isEdit
                  ? 'Perbarui detail dan stok produk Anda'
                  : 'Masukkan detail produk dengan mudah',
              icon: isEdit ? Icons.edit_rounded : Icons.add_rounded,
              circleIcon: true,
              trailingAction: isEdit
                  ? GestureDetector(
                      onTap: () => _confirmDelete(context),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFD01119),
                          size: 19,
                        ),
                      ),
                    )
                  : null,
            ),
          ),

          // 2. WHITE ROUNDED SHEET FORM + BOTTOM ACTION BAR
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
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Yellow Scan Barcode Produk Card
                          InkWell(
                            onTap: _openScanner,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8DF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.qr_code_scanner_rounded,
                                    color: Color(0xFFD01119),
                                    size: 32,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Scan Barcode Produk',
                                          style: GoogleFonts.poppins(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                        Text(
                                          _barcodeCtrl.text.trim().isEmpty
                                              ? 'Arahkan kamera ke barcode barang'
                                              : 'Barcode: ${_barcodeCtrl.text.trim()}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFFD01119),
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // "--- atau ---" Divider
                          Row(
                            children: [
                              const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'atau',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Row: Photo Picker Box (left) + Nama Produk & Kategori (right)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 18),
                                child: GestureDetector(
                                  onTap: _openPhotoPicker,
                                  child: Container(
                                    width: 88,
                                    height: 108,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: _imageUrlCtrl.text.trim().isNotEmpty
                                        ? Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              ProductImage(
                                                imageUrl: _imageUrlCtrl.text.trim(),
                                                fit: BoxFit.contain,
                                                iconSize: 30,
                                              ),
                                              Positioned(
                                                right: 4,
                                                bottom: 4,
                                                child: Container(
                                                  padding: const EdgeInsets.all(4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.55),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.camera_alt_rounded,
                                                    color: Colors.white,
                                                    size: 13,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.camera_alt_rounded,
                                                color: Color(0xFF64748B),
                                                size: 28,
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Tambah\nFoto',
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: const Color(0xFF475569),
                                                  height: 1.15,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildRequiredLabel('Nama Produk'),
                                    TextField(
                                      controller: _nameCtrl,
                                      onChanged: (_) => setState(() {}),
                                      style: GoogleFonts.poppins(fontSize: 13),
                                      decoration: _fieldDecoration(
                                        hint: 'Masukkan nama produk...',
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildRequiredLabel('Kategori'),
                                    DropdownButtonFormField<String>(
                                      value: _selectedCategory,
                                      isExpanded: true,
                                      hint: Text(
                                        'Pilih kategori produk',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12.2,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: Color(0xFF334155),
                                      ),
                                      decoration: _fieldDecoration(
                                        hint: 'Pilih kategori produk',
                                        prefixIcon: const Icon(
                                          Icons.grid_view_rounded,
                                          size: 18,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      items: _categoryOptions
                                          .map(
                                            (cat) => DropdownMenuItem<String>(
                                              value: cat,
                                              child: Text(
                                                cat,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) =>
                                          setState(() => _selectedCategory = val),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Harga Jual *
                          _buildRequiredLabel('Harga Jual'),
                          TextField(
                            controller: _sellPriceCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.poppins(fontSize: 13),
                            decoration: _fieldDecoration(
                              hint: 'Masukkan harga jual...',
                              prefixIcon: Container(
                                width: 44,
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.horizontal(
                                    left: Radius.circular(13),
                                  ),
                                  border: Border(
                                    right: BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: Text(
                                  'Rp',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFD01119),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Stok Barang *
                          _buildRequiredLabel('Stok Barang'),
                          TextField(
                            controller: _stockCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.poppins(fontSize: 13),
                            decoration: _fieldDecoration(
                              hint: 'Masukkan jumlah stok...',
                              prefixIcon: Container(
                                width: 44,
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.horizontal(
                                    left: Radius.circular(13),
                                  ),
                                  border: Border(
                                    right: BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.inventory_2_rounded,
                                  color: Color(0xFFD01119),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Deskripsi (Opsional)
                          _buildRequiredLabel('Deskripsi (Opsional)', required: false),
                          TextField(
                            controller: _descCtrl,
                            maxLines: 3,
                            minLines: 2,
                            style: GoogleFonts.poppins(fontSize: 13),
                            decoration: _fieldDecoration(
                              hint: 'Masukkan deskripsi produk...',
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Collapsible optional detail (Harga Modal, Satuan & Barcode manual)
                          InkWell(
                            onTap: () =>
                                setState(() => _showAdvanced = !_showAdvanced),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    _showAdvanced
                                        ? Icons.expand_less_rounded
                                        : Icons.tune_rounded,
                                    size: 17,
                                    color: const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Detail Tambahan (Harga Modal, Satuan & Barcode)',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showAdvanced) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _costPriceCtrl,
                                    keyboardType: TextInputType.number,
                                    style: GoogleFonts.poppins(fontSize: 12.5),
                                    decoration: _fieldDecoration(
                                      hint: 'Harga Modal (HPP)',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: PopupMenuButton<String>(
                                    onSelected: (val) =>
                                        setState(() => _unitCtrl.text = val),
                                    itemBuilder: (_) => _unitOptions
                                        .map(
                                          (u) => PopupMenuItem(
                                            value: u,
                                            child: Text(u),
                                          ),
                                        )
                                        .toList(),
                                    child: AbsorbPointer(
                                      child: TextField(
                                        controller: _unitCtrl,
                                        style: GoogleFonts.poppins(fontSize: 12.5),
                                        decoration: _fieldDecoration(
                                          hint: 'Satuan (pcs)',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: _barcodeCtrl,
                                    style: GoogleFonts.poppins(fontSize: 12.5),
                                    decoration: _fieldDecoration(
                                      hint: 'Kode Barcode (opsional)',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _minAlertCtrl,
                                    keyboardType: TextInputType.number,
                                    style: GoogleFonts.poppins(fontSize: 12.5),
                                    decoration: _fieldDecoration(
                                      hint: 'Min. Alert',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),

                          // Soft Pink Info Alert Box
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBEB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.info_rounded,
                                    color: Color(0xFFD01119),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Informasi Produk',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFFD01119),
                                        ),
                                      ),
                                      Text(
                                        'Pastikan data produk sudah benar sebelum disimpan.',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: const Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3. BOTTOM ACTION BUTTONS + DECORATIVE WAVE RIBBON
                  Container(
                    color: Colors.white,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.pop(context),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: const Color(0xFFF1F5F9),
                                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(23),
                                      ),
                                    ),
                                    child: Text(
                                      'Batal',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton.icon(
                                    onPressed: _isSaving ? null : _onSave,
                                    icon: _isSaving
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.save_rounded, size: 19),
                                    label: Text(
                                      isEdit ? 'Simpan Perubahan' : 'Simpan Produk',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFC80C16),
                                      foregroundColor: Colors.white,
                                      elevation: 2,
                                      shadowColor: const Color(0xFFC80C16)
                                          .withValues(alpha: 0.35),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(23),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
}
