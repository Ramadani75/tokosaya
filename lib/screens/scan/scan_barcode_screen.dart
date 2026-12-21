import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../models/product.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/product_image.dart';

class ScanBarcodeScreen extends StatefulWidget {
  final bool isActive;
  final VoidCallback onBack;
  final bool isKasirMode;

  const ScanBarcodeScreen({
    super.key,
    required this.isActive,
    required this.onBack,
    this.isKasirMode = false,
  });

  @override
  State<ScanBarcodeScreen> createState() => _ScanBarcodeScreenState();
}

class _ScanBarcodeScreenState extends State<ScanBarcodeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  // Mobile / Web Scanner
  MobileScannerController? _mobileScannerController;
  bool _isMobileCameraReady = false;
  bool _isTorchOn = false;

  // Windows Desktop Camera
  CameraController? _windowsCameraController;
  bool _isWindowsCameraReady = false;
  bool _isWindowsScanning = false;
  bool _isProcessingFrame = false;
  List<CameraDescription> _windowsCameras = [];
  int _selectedWindowsCameraIndex = 0;

  String? _cameraErrorMessage;
  Product? _scannedProduct;
  String? _lastScannedCode;
  bool _notFound = false;
  DateTime _lastScanTime = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _isWindowsDesktop =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  bool get _isMobileCameraSupported {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return true;
      default:
        return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    if (widget.isActive) {
      _activateCamera();
    }
  }

  @override
  void didUpdateWidget(covariant ScanBarcodeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _activateCamera();
    } else if (!widget.isActive && oldWidget.isActive) {
      _deactivateCamera();
    }
  }

  void _activateCamera() {
    if (_isWindowsDesktop) {
      _initWindowsCamera();
    } else if (_isMobileCameraSupported) {
      _initMobileCamera();
    }
  }

  Future<void> _deactivateCamera() async {
    _isWindowsScanning = false;
    await _windowsCameraController?.dispose();
    _windowsCameraController = null;
    _isWindowsCameraReady = false;

    await _mobileScannerController?.dispose();
    _mobileScannerController = null;
    _isMobileCameraReady = false;
    _isTorchOn = false;
  }

  Future<void> _initWindowsCamera() async {
    if (_windowsCameraController != null && _windowsCameraController!.value.isInitialized) {
      _isWindowsScanning = true;
      _runWindowsScanLoop();
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _cameraErrorMessage = 'Tidak ada webcam terdeteksi di laptop.');
        }
        return;
      }
      _windowsCameras = cameras;
      await _setupWindowsCamera(0);
    } catch (e) {
      if (mounted) {
        setState(() => _cameraErrorMessage = 'Gagal mengakses kamera laptop: $e');
      }
    }
  }

  Future<void> _setupWindowsCamera(int index) async {
    try {
      _isWindowsScanning = false;
      await _windowsCameraController?.dispose();

      final camera = _windowsCameras[index];
      CameraController controller;
      try {
        controller = CameraController(
          camera,
          ResolutionPreset.high,
          enableAudio: false,
        );
        await controller.initialize();
      } catch (_) {
        controller = CameraController(
          camera,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await controller.initialize();
      }

      if (!mounted || !widget.isActive) {
        await controller.dispose();
        return;
      }

      setState(() {
        _selectedWindowsCameraIndex = index;
        _windowsCameraController = controller;
        _isWindowsCameraReady = true;
        _cameraErrorMessage = null;
      });

      _isWindowsScanning = true;
      _runWindowsScanLoop();
    } catch (e) {
      if (mounted) {
        setState(() => _cameraErrorMessage = 'Gagal membuka webcam: $e');
      }
    }
  }

  Future<void> _runWindowsScanLoop() async {
    while (_isWindowsScanning && mounted && widget.isActive) {
      final controller = _windowsCameraController;
      if (controller != null &&
          controller.value.isInitialized &&
          !controller.value.isTakingPicture &&
          !_isProcessingFrame) {
        await _processWindowsFrame();
      }
      await Future.delayed(const Duration(milliseconds: 350));
    }
  }

  Future<void> _processWindowsFrame() async {
    final controller = _windowsCameraController;
    if (controller == null || !controller.value.isInitialized || controller.value.isTakingPicture) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final XFile picture = await controller.takePicture();
      final Code result = await zx.readBarcodeImagePath(
        picture,
        DecodeParams(
          tryHarder: true,
          tryRotate: true,
          tryInverted: true,
        ),
      );

      try {
        final file = File(picture.path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}

      if (result.isValid && result.text != null && result.text!.trim().isNotEmpty) {
        _onBarcodeDetected(result.text!.trim());
      }
    } catch (_) {
      // Ignore single frame failures
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _initMobileCamera() {
    if (_mobileScannerController != null) return;
    try {
      final initialFacing = kIsWeb ? CameraFacing.front : CameraFacing.back;
      _mobileScannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: initialFacing,
        torchEnabled: false,
        returnImage: false,
        autoStart: true,
      );
      if (mounted) {
        setState(() {
          _isMobileCameraReady = true;
          _cameraErrorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraErrorMessage = e.toString();
          _isMobileCameraReady = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _isWindowsScanning = false;
    _windowsCameraController?.dispose();
    _mobileScannerController?.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _onBarcodeDetected(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    final now = DateTime.now();
    final elapsed = now.difference(_lastScanTime).inMilliseconds;
    if (_lastScannedCode == code && elapsed < 1500) return;
    if (_lastScannedCode != code && elapsed < 450) return;

    _lastScanTime = now;
    _lastScannedCode = code;

    try {
      HapticFeedback.mediumImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}

    _matchBarcode(code);
  }

  void _matchBarcode(String code) {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) return;

    final pos = Provider.of<PosProvider>(context, listen: false);
    final allProducts = pos.products;

    final searchClean = cleanCode.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final digitsOnly = cleanCode.replaceAll(RegExp(r'\D'), '');
    final digitsTrimZero = digitsOnly.replaceFirst(RegExp(r'^0+'), '');

    Product? match;

    // 1. Exact barcode match
    for (final p in allProducts) {
      final pb = p.barcode.trim().toLowerCase();
      if (pb == cleanCode.toLowerCase() || pb.replaceAll(RegExp(r'\s+'), '') == searchClean) {
        match = p;
        break;
      }
    }

    // 2. Numeric leading-zero tolerant match
    if (match == null && digitsOnly.isNotEmpty) {
      for (final p in allProducts) {
        final pbDigits = p.barcode.replaceAll(RegExp(r'\D'), '');
        if (pbDigits.isEmpty) continue;
        final pbTrim = pbDigits.replaceFirst(RegExp(r'^0+'), '');
        if (pbDigits == digitsOnly || (digitsTrimZero.isNotEmpty && pbTrim == digitsTrimZero)) {
          match = p;
          break;
        }
        if (digitsOnly.length >= 5 && (pbDigits.contains(digitsOnly) || digitsOnly.contains(pbDigits))) {
          match = p;
          break;
        }
      }
    }

    // 3. ID / partial barcode / product name fallback
    match ??= allProducts.cast<Product?>().firstWhere(
      (p) {
        if (p == null) return false;
        return p.id.toLowerCase() == cleanCode.toLowerCase() ||
            (searchClean.length >= 3 && p.barcode.toLowerCase().contains(searchClean)) ||
            (cleanCode.length >= 2 && p.name.toLowerCase().contains(cleanCode.toLowerCase()));
      },
      orElse: () => null,
    );

    if (mounted) {
      setState(() {
        _lastScannedCode = cleanCode;
        _scannedProduct = match;
        _notFound = match == null;
      });
    }
  }

  void _showManualInputSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final pos = Provider.of<PosProvider>(context, listen: false);
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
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
                const Text(
                  'Cari Kode / Nama Barcode Manual',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Ketik angka barcode atau nama barang...',
                          filled: true,
                          fillColor: const Color(0xFFF3F4F6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.qr_code_2_rounded),
                        ),
                        onSubmitted: (val) {
                          _matchBarcode(val);
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        _matchBarcode(ctrl.text);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.maduraRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cari'),
                    ),
                  ],
                ),
                if (pos.products.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Contoh Produk Cepat:',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pos.products.take(4).map((p) {
                      return ActionChip(
                        label: Text(
                          '${p.name.split(' ').first} (${p.barcode})',
                          style: const TextStyle(fontSize: 10.5),
                        ),
                        onPressed: () {
                          _matchBarcode(p.barcode);
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _toggleFlashOrSwitch() {
    if (_isWindowsDesktop) {
      if (_windowsCameras.length > 1) {
        final next = (_selectedWindowsCameraIndex + 1) % _windowsCameras.length;
        _setupWindowsCamera(next);
      } else {
        _processWindowsFrame();
      }
    } else if (_mobileScannerController != null) {
      _mobileScannerController?.toggleTorch();
      setState(() => _isTorchOn = !_isTorchOn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final previewProduct = _scannedProduct;

    return Column(
      children: [
        // 1. RED TOP APP BAR (matching Reference 1 Top-Right)
        Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 4,
            left: 8,
            right: 8,
            bottom: 8,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFB30016), Color(0xFFD6001C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  widget.isKasirMode
                      ? Icons.shopping_cart_outlined
                      : Icons.arrow_back_rounded,
                  color: Colors.white,
                ),
                tooltip: widget.isKasirMode ? 'Buka Keranjang' : 'Kembali',
                onPressed: widget.onBack,
              ),
              Expanded(
                child: Text(
                  widget.isKasirMode ? 'Scan Barang (Kasir)' : 'Scan Barcode',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _isWindowsDesktop
                      ? Icons.cameraswitch_rounded
                      : (_isTorchOn ? Icons.flash_on_rounded : Icons.flash_on_outlined),
                  color: _isTorchOn ? AppColors.maduraYellowBright : Colors.white,
                ),
                tooltip: _isWindowsDesktop ? 'Ganti Webcam' : 'Lampu Flash',
                onPressed: _toggleFlashOrSwitch,
              ),
            ],
          ),
        ),

        // 2. FULL LIVE CAMERA VIEWFINDER
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Camera Layer
              if (_isWindowsDesktop)
                Positioned.fill(
                  child: _isWindowsCameraReady &&
                          _windowsCameraController != null &&
                          _windowsCameraController!.value.isInitialized
                      ? FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _windowsCameraController!.value.previewSize?.height ?? 640,
                            height: _windowsCameraController!.value.previewSize?.width ?? 480,
                            child: CameraPreview(_windowsCameraController!),
                          ),
                        )
                      : _buildCameraPlaceholder(),
                )
              else if (_isMobileCameraSupported &&
                  _isMobileCameraReady &&
                  _mobileScannerController != null)
                Positioned.fill(
                  child: MobileScanner(
                    controller: _mobileScannerController!,
                    fit: BoxFit.cover,
                    onDetect: (capture) {
                      for (final barcode in capture.barcodes) {
                        final code = barcode.displayValue ?? barcode.rawValue;
                        if (code != null && code.trim().isNotEmpty) {
                          _onBarcodeDetected(code.trim());
                          break;
                        }
                      }
                    },
                    errorBuilder: (context, error) => _buildCameraPlaceholder(
                      errorText: error.errorCode == MobileScannerErrorCode.permissionDenied
                          ? 'Izin kamera belum aktif. Izinkan kamera untuk memindai langsung.'
                          : 'Kamera belum aktif. Ketuk tombol di bawah untuk input kode.',
                    ),
                  ),
                )
              else
                Positioned.fill(child: _buildCameraPlaceholder()),

              // Subtle dark edge vignette so white brackets pop cleanly
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 0.95,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Center Scan Frame: 4 White L-Corners + Red Laser Line + Instruction Pill
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: isSmall ? 230 : 265,
                    height: isSmall ? 185 : 210,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CornerBracketPainter(
                              color: Colors.white,
                              strokeWidth: 4.0,
                              cornerLength: 28.0,
                            ),
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _animController,
                          builder: (context, _) {
                            final h = isSmall ? 185.0 : 210.0;
                            return Positioned(
                              top: 16 + (_animController.value * (h - 32)),
                              left: 10,
                              right: 10,
                              child: Container(
                                height: 2.5,
                                decoration: BoxDecoration(
                                  color: AppColors.maduraRed,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.maduraRed.withValues(alpha: 0.85),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dark Translucent Pill ("Arahkan kamera ke barcode produk")
                  GestureDetector(
                    onTap: _showManualInputSheet,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 22),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              _notFound
                                  ? 'Kode "$_lastScannedCode" belum terdaftar. Ketuk untuk cari manual'
                                  : 'Arahkan kamera ke barcode produk',
                              softWrap: true,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 3. BOTTOM WHITE RESULT BAR (matching Reference 1 Top-Right)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isSmall ? 12 : 16,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: previewProduct != null
              ? Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        color: const Color(0xFFF8F9FB),
                        child: ProductImage(
                          imageUrl: previewProduct.imageUrl,
                          width: 52,
                          height: 52,
                          fit: BoxFit.contain,
                          iconSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            previewProduct.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.format(previewProduct.sellPrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppColors.maduraRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: previewProduct.stock > 0
                          ? () {
                              pos.addToCart(previewProduct);
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${previewProduct.name} ditambahkan ke keranjang!'),
                                  backgroundColor: AppColors.maduraRed,
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                      label: Text(
                        isSmall ? 'Tambah' : 'Tambah\nKeranjang',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          height: 1.15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.maduraRed,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSmall ? 12 : 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.maduraSoftPink,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.qr_code_2_rounded, color: AppColors.maduraRed, size: 28),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Menunggu Scan Barcode...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Scan kemasan barang atau ketuk Cari Manual',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _showManualInputSheet,
                      icon: const Icon(Icons.keyboard_rounded, size: 16),
                      label: const Text(
                        'Cari Manual',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.maduraRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildCameraPlaceholder({String? errorText}) {
    return Container(
      color: const Color(0xFF1A1D21),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            errorText != null || _cameraErrorMessage != null
                ? Icons.videocam_off_rounded
                : Icons.camera_alt_rounded,
            color: Colors.white54,
            size: 46,
          ),
          const SizedBox(height: 10),
          Text(
            errorText ?? _cameraErrorMessage ?? 'Mengaktifkan kamera...',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cornerLength;

  _CornerBracketPainter({
    required this.color,
    required this.strokeWidth,
    required this.cornerLength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final len = cornerLength;

    // Top-Left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-Right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w, 0)
        ..lineTo(w, len),
      paint,
    );
    // Bottom-Left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h)
        ..lineTo(len, h),
      paint,
    );
    // Bottom-Right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w, h)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) => false;
}
