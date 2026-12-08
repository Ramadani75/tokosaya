import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/pos_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'product_image.dart';

class BarcodeScannerModal extends StatefulWidget {
  final bool showAddToCart;
  final String? initialQuery;

  const BarcodeScannerModal({
    super.key,
    this.showAddToCart = true,
    this.initialQuery,
  });

  @override
  State<BarcodeScannerModal> createState() => _BarcodeScannerModalState();
}

class _BarcodeScannerModalState extends State<BarcodeScannerModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final TextEditingController _codeCtrl = TextEditingController();

  // Mobile/Web Scanner
  MobileScannerController? _mobileScannerController;
  bool _isMobileCameraReady = false;

  // Windows Desktop Camera
  CameraController? _windowsCameraController;
  bool _isWindowsCameraReady = false;
  Timer? _windowsScanTimer;
  bool _isProcessingFrame = false;
  bool _isWindowsScanning = false;
  List<CameraDescription> _windowsCameras = [];
  int _selectedWindowsCameraIndex = 0;

  // Auto Add Direct Feature (Langsung Masuk Keranjang)
  bool _autoAddToCart = true;
  String? _lastAddedBanner;
  Timer? _bannerTimer;
  String? _lastScannedCode;

  String? _cameraErrorMessage;
  Product? _foundProduct;
  List<Product> _otherMatches = [];
  String? _scannedBarcode;
  bool _notFound = false;
  DateTime _lastScanTime = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _isWindowsDesktop => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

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

    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _codeCtrl.text = widget.initialQuery!.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchBarcode(_codeCtrl.text);
      });
    }

    if (_isWindowsDesktop) {
      _initWindowsCamera();
    } else if (_isMobileCameraSupported) {
      _initMobileCamera();
    }
  }

  // Initialize Windows Laptop Webcam with multi-camera support
  Future<void> _initWindowsCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _cameraErrorMessage = 'Tidak ada webcam terdeteksi di laptop ini.';
          });
        }
        return;
      }

      _windowsCameras = cameras;
      await _setupWindowsCamera(0);
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraErrorMessage = 'Gagal mengakses kamera laptop: $e';
        });
      }
    }
  }

  Future<void> _setupWindowsCamera(int index) async {
    try {
      _isWindowsScanning = false;
      _windowsScanTimer?.cancel();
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

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _selectedWindowsCameraIndex = index;
        _windowsCameraController = controller;
        _isWindowsCameraReady = true;
        _cameraErrorMessage = null;
      });

      _startWindowsAutoScan();
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraErrorMessage = 'Gagal membuka webcam: $e';
        });
      }
    }
  }

  void _switchWindowsCamera() {
    if (_windowsCameras.length > 1) {
      final nextIdx = (_selectedWindowsCameraIndex + 1) % _windowsCameras.length;
      _setupWindowsCamera(nextIdx);
    }
  }

  void _startWindowsAutoScan() {
    _windowsScanTimer?.cancel();
    _isWindowsScanning = true;
    _runWindowsScanLoop();
  }

  Future<void> _runWindowsScanLoop() async {
    while (_isWindowsScanning && mounted) {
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
    if (controller == null || !controller.value.isInitialized || controller.value.isTakingPicture) return;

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

      // Delete temporary file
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
      if (mounted) {
        setState(() => _isProcessingFrame = false);
      }
    }
  }

  Future<void> _captureWindowsFrameManual() async {
    final controller = _windowsCameraController;
    if (controller == null || !controller.value.isInitialized || controller.value.isTakingPicture) return;

    setState(() => _isProcessingFrame = true);
    try {
      final XFile picture = await controller.takePicture();
      final Code result = await zx.readBarcodeImagePath(
        picture,
        DecodeParams(tryHarder: true, tryRotate: true, tryInverted: true),
      );

      try {
        final file = File(picture.path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}

      if (result.isValid && result.text != null && result.text!.trim().isNotEmpty) {
        _onBarcodeDetected(result.text!.trim());
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Barcode belum terdeteksi. Posisikan barcode ± 15-25 cm dari webcam laptop agar fokus.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal scan frame: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingFrame = false);
    }
  }

  // Initialize Mobile / Web Camera
  void _initMobileCamera() {
    try {
      // Pada Web/laptop default ke kamera depan (webcam), pada smartphone default ke kamera belakang
      final initialFacing = kIsWeb ? CameraFacing.front : CameraFacing.back;
      _mobileScannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: initialFacing,
        torchEnabled: false,
        returnImage: false,
        autoStart: true,
      );
      setState(() {
        _isMobileCameraReady = true;
      });
    } catch (e) {
      setState(() {
        _cameraErrorMessage = e.toString();
        _isMobileCameraReady = false;
      });
    }
  }

  void _retrySwitchCamera() async {
    try {
      await _mobileScannerController?.switchCamera();
    } catch (_) {
      try {
        await _mobileScannerController?.stop();
        await _mobileScannerController?.start();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _isWindowsScanning = false;
    _windowsScanTimer?.cancel();
    _windowsCameraController?.dispose();
    _animController.dispose();
    _codeCtrl.dispose();
    _mobileScannerController?.dispose();
    super.dispose();
  }

  void _onBarcodeDetected(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    final now = DateTime.now();
    final isSame = _lastScannedCode == code;
    final elapsed = now.difference(_lastScanTime).inMilliseconds;

    // Untuk barcode yang sama, beri jeda 2 detik agar tidak ter-scan berulang tanpa sengaja
    // Untuk barcode berbeda, cukup 500ms agar bisa langsung scan barang berikutnya
    if (isSame && elapsed < 2000) return;
    if (!isSame && elapsed < 500) return;

    _lastScanTime = now;
    _lastScannedCode = code;

    // Audio & tactile feedback on detection
    try {
      HapticFeedback.mediumImpact();
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}

    _searchBarcode(code);
  }

  void _searchBarcode(String code) {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) return;

    final pos = Provider.of<PosProvider>(context, listen: false);
    final allProducts = pos.products;

    final searchClean = cleanCode.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final digitsOnly = cleanCode.replaceAll(RegExp(r'\D'), '');
    final digitsTrimZero = digitsOnly.replaceFirst(RegExp(r'^0+'), '');

    List<Product> matched = [];

    // 1. Exact barcode match (case-insensitive, spaces ignored)
    matched = allProducts.where((p) {
      final pBarcode = p.barcode.trim().toLowerCase();
      final pBarcodeClean = pBarcode.replaceAll(RegExp(r'\s+'), '');
      return pBarcode == cleanCode.toLowerCase() || pBarcodeClean == searchClean;
    }).toList();

    // 2. Numeric-only barcode matching (tolerates leading zeroes, spaces, dashes)
    if (matched.isEmpty && digitsOnly.isNotEmpty) {
      matched = allProducts.where((p) {
        final pbDigits = p.barcode.replaceAll(RegExp(r'\D'), '');
        if (pbDigits.isEmpty) return false;
        if (pbDigits == digitsOnly) return true;

        final pbTrimZero = pbDigits.replaceFirst(RegExp(r'^0+'), '');
        if (digitsTrimZero.isNotEmpty && pbTrimZero == digitsTrimZero) return true;

        // Substring numeric match if length >= 5
        if (digitsOnly.length >= 5 && (pbDigits.contains(digitsOnly) || digitsOnly.contains(pbDigits))) {
          return true;
        }
        return false;
      }).toList();
    }

    // 3. Product ID or SKU match
    if (matched.isEmpty) {
      matched = allProducts.where((p) {
        final pId = p.id.trim().toLowerCase();
        return pId == cleanCode.toLowerCase() || pId == searchClean;
      }).toList();
    }

    // 4. Partial barcode match (length >= 3)
    if (matched.isEmpty && searchClean.length >= 3) {
      matched = allProducts.where((p) {
        final pBarcodeClean = p.barcode.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
        return pBarcodeClean.contains(searchClean);
      }).toList();
    }

    // 5. Product Name match (length >= 2)
    if (matched.isEmpty && cleanCode.length >= 2) {
      matched = allProducts.where((p) {
        final pName = p.name.trim().toLowerCase();
        return pName.contains(cleanCode.toLowerCase());
      }).toList();
    }

    // 6. Category or Supplier match (length >= 3)
    if (matched.isEmpty && cleanCode.length >= 3) {
      matched = allProducts.where((p) {
        final pCat = p.category.trim().toLowerCase();
        final pSup = p.supplier.trim().toLowerCase();
        return pCat.contains(cleanCode.toLowerCase()) || pSup.contains(cleanCode.toLowerCase());
      }).toList();
    }

    setState(() {
      _scannedBarcode = cleanCode;
      _codeCtrl.text = cleanCode;
      if (matched.isNotEmpty) {
        final product = matched.first;
        _foundProduct = product;
        _otherMatches = matched.length > 1 ? matched.skip(1).take(6).toList() : [];
        _notFound = false;

        if (widget.showAddToCart && _autoAddToCart) {
          if (product.stock > 0) {
            pos.addToCart(product);
            _lastAddedBanner = '${product.name} dimasukkan ke keranjang (+1)';
          } else {
            _lastAddedBanner = '⚠️ Stok ${product.name} habis (0)';
          }
          _bannerTimer?.cancel();
          _bannerTimer = Timer(const Duration(milliseconds: 2500), () {
            if (mounted) setState(() => _lastAddedBanner = null);
          });
        } else if (!widget.showAddToCart) {
          // Mode selain kasir (Tambah Produk / filter Stok) -> Langsung selesai tanpa klik apapun!
          Navigator.pop(context, product.barcode);
        }
      } else {
        if (!widget.showAddToCart) {
          // Jika mode tambah produk dan barcode baru -> Langsung gunakan barcode ini!
          Navigator.pop(context, cleanCode);
        } else {
          _foundProduct = null;
          _otherMatches = [];
          _notFound = true;
          _lastAddedBanner = null;
        }
      }
    });
  }

  void _selectProduct(Product product) {
    setState(() {
      _foundProduct = product;
      _scannedBarcode = product.barcode;
      _codeCtrl.text = product.barcode;
    });
  }

  void _resetScan() {
    setState(() {
      _foundProduct = null;
      _otherMatches = [];
      _notFound = false;
      _scannedBarcode = null;
      _lastScannedCode = null;
      _lastAddedBanner = null;
      _codeCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = ResponsiveHelper.isSmallScreen(context);
    final modalPaddingH = isSmallScreen ? 12.0 : 16.0;
    final cameraBoxHeight = screenHeight < 680 ? 200.0 : (isSmallScreen ? 230.0 : 260.0);

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 14,
        left: modalPaddingH,
        right: modalPaddingH,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Header (Responsive anti-overflow)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFixed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.qr_code_scanner, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Pindai Barcode Langsung',
                                softWrap: true,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 14.5 : 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryContainerSoft,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.secondary, width: 0.6),
                                ),
                                child: Text(
                                  _isWindowsDesktop ? 'Webcam Laptop' : 'Kamera HP',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isWindowsDesktop
                                ? 'Arahkan barcode ke webcam laptop (jarak ± 15-25 cm) tanpa alat tambahan'
                                : 'Arahkan kamera HP langsung ke barcode barang tanpa alat tambahan',
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 10.5 : 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Mode Scan Langsung (Auto Masuk Keranjang)
          if (widget.showAddToCart)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: _autoAddToCart ? AppColors.secondaryContainerSoft : AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _autoAddToCart ? AppColors.secondary.withOpacity(0.5) : AppColors.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _autoAddToCart ? Icons.bolt : Icons.touch_app,
                    color: _autoAddToCart ? AppColors.secondary : AppColors.onSurfaceVariant,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _autoAddToCart
                          ? 'Scan Langsung: Otomatis masuk keranjang saat terdeteksi'
                          : 'Mode Manual: Tampilkan info barang sebelum dimasukkan',
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 10.5 : 11,
                        fontWeight: _autoAddToCart ? FontWeight.bold : FontWeight.normal,
                        color: _autoAddToCart ? AppColors.secondary : AppColors.onSurface,
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: _autoAddToCart,
                      activeColor: AppColors.secondary,
                      onChanged: (val) => setState(() => _autoAddToCart = val),
                    ),
                  ),
                ],
              ),
            ),

          // Scanner Viewport
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Camera / Viewfinder Box
                  Container(
                    height: cameraBoxHeight,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // 1. WINDOWS LAPTOP WEBCAM FEED
                        if (_isWindowsDesktop) ...[
                          if (_isWindowsCameraReady &&
                              _windowsCameraController != null &&
                              _windowsCameraController!.value.isInitialized)
                            SizedBox.expand(
                              child: FittedBox(
                                fit: BoxFit.cover,
                                child: SizedBox(
                                  width: _windowsCameraController!.value.previewSize?.height ?? 320,
                                  height: _windowsCameraController!.value.previewSize?.width ?? 240,
                                  child: CameraPreview(_windowsCameraController!),
                                ),
                              ),
                            )
                          else
                            Container(
                              color: const Color(0xFF15181C),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_cameraErrorMessage != null) ...[
                                        const Icon(Icons.videocam_off, color: Colors.amber, size: 36),
                                        const SizedBox(height: 8),
                                        Text(
                                          _cameraErrorMessage!,
                                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                                          textAlign: TextAlign.center,
                                        ),
                                      ] else ...[
                                        const SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: CircularProgressIndicator(
                                            color: AppColors.primaryContainer,
                                            strokeWidth: 2.5,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Menghubungkan ke Webcam Laptop...',
                                          style: TextStyle(color: Colors.white70, fontSize: 11),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ]
                        // 2. MOBILE / WEB CAMERA FEED (MobileScanner)
                        else if (_isMobileCameraSupported &&
                            _isMobileCameraReady &&
                            _mobileScannerController != null) ...[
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
                              errorBuilder: (context, error) {
                                final isPermission =
                                    error.errorCode == MobileScannerErrorCode.permissionDenied;
                                return Container(
                                  color: const Color(0xFF15181C),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isPermission
                                                ? Icons.no_photography
                                                : Icons.videocam_off,
                                            color: Colors.amber,
                                            size: 32,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            isPermission
                                                ? 'Izin kamera belum aktif.\nSilakan izinkan akses kamera di browser/HP Anda.'
                                                : 'Kamera belum terhubung (${error.errorCode.name}).\nTekan tombol di bawah untuk mengganti kamera.',
                                            style: const TextStyle(
                                                color: Colors.white, fontSize: 11),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 10),
                                          ElevatedButton.icon(
                                            onPressed: _retrySwitchCamera,
                                            icon: const Icon(Icons.cameraswitch, size: 13),
                                            label: const Text('Ganti / Aktifkan Kamera',
                                                style: TextStyle(fontSize: 10)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColors.primary,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ]
                        // 3. FALLBACK VIEW
                        else ...[
                          Container(
                            color: const Color(0xFF15181C),
                            child: const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.barcode_reader, color: AppColors.primaryFixedDim, size: 40),
                                  SizedBox(height: 8),
                                  Text(
                                    'Mode Scanner Barcode Siap',
                                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Gunakan Scanner USB atau Input Barcode di bawah',
                                    style: TextStyle(color: Colors.white60, fontSize: 10),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Viewfinder Frame & Corner Guides
                        Center(
                          child: Container(
                            width: (screenWidth * 0.62).clamp(180.0, 260.0),
                            height: (cameraBoxHeight * 0.54).clamp(100.0, 140.0),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _foundProduct != null
                                    ? AppColors.secondary
                                    : Colors.white.withOpacity(0.85),
                                width: 2.2,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),

                        // Animated Laser Sweep Line
                        AnimatedBuilder(
                          animation: _animController,
                          builder: (context, child) {
                            final vfHeight = (cameraBoxHeight * 0.54).clamp(100.0, 140.0);
                            final startTop = (cameraBoxHeight - vfHeight) / 2 + 6;
                            final travel = vfHeight - 12;
                            return Positioned(
                              top: startTop + (_animController.value * travel),
                              child: Container(
                                width: (screenWidth * 0.58).clamp(170.0, 240.0),
                                height: 2.5,
                                decoration: BoxDecoration(
                                  color: _foundProduct != null
                                      ? AppColors.secondary
                                      : AppColors.primaryContainer,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_foundProduct != null
                                              ? AppColors.secondary
                                              : AppColors.primaryContainer)
                                          .withOpacity(0.9),
                                      blurRadius: 8,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        // Floating Auto-Added Notification Banner (Langsung Masuk Keranjang)
                        if (_lastAddedBanner != null)
                          Positioned(
                            top: 10,
                            left: 14,
                            right: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: _lastAddedBanner!.startsWith('⚠️')
                                    ? Colors.amber.shade900
                                    : const Color(0xFF1B5E20),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _lastAddedBanner!.startsWith('⚠️')
                                        ? Icons.warning_amber_rounded
                                        : Icons.check_circle,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _lastAddedBanner!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Windows Camera Controls (Manual Snapshot & Refresh)
                        if (_isWindowsDesktop && _isWindowsCameraReady)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_windowsCameras.length > 1) ...[
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.black54,
                                    ),
                                    tooltip: 'Ganti Webcam Laptop',
                                    icon: const Icon(Icons.cameraswitch, color: Colors.white, size: 15),
                                    onPressed: _switchWindowsCamera,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                ElevatedButton.icon(
                                  onPressed: _isProcessingFrame ? null : _captureWindowsFrameManual,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                    foregroundColor: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: _isProcessingFrame
                                      ? const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      : const Icon(Icons.camera_alt, size: 14),
                                  label: const Text('Scan Sekarang', style: TextStyle(fontSize: 10)),
                                ),
                              ],
                            ),
                          ),

                        // Mobile Camera Controls (Torch & Camera Switch)
                        if (!_isWindowsDesktop && _isMobileCameraSupported && _mobileScannerController != null)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ValueListenableBuilder<MobileScannerState>(
                                  valueListenable: _mobileScannerController!,
                                  builder: (context, state, child) {
                                    final isTorchOn = state.torchState == TorchState.on;
                                    return IconButton(
                                      visualDensity: VisualDensity.compact,
                                      style: IconButton.styleFrom(
                                        backgroundColor: Colors.black45,
                                      ),
                                      icon: Icon(
                                        isTorchOn ? Icons.flash_on : Icons.flash_off,
                                        color: isTorchOn ? Colors.amber : Colors.white,
                                        size: 18,
                                      ),
                                      onPressed: () => _mobileScannerController?.toggleTorch(),
                                    );
                                  },
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                  ),
                                  tooltip: 'Ganti Kamera (Webcam / Belakang)',
                                  icon: const Icon(Icons.cameraswitch, color: Colors.white, size: 18),
                                  onPressed: () => _mobileScannerController?.switchCamera(),
                                ),
                              ],
                            ),
                          ),

                        // Instruction label at bottom of preview
                        Positioned(
                          bottom: 8,
                          left: 12,
                          right: 12,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _foundProduct != null
                                        ? Icons.check_circle
                                        : (_isProcessingFrame ? Icons.sync : Icons.center_focus_strong),
                                    color: _foundProduct != null ? AppColors.secondary : Colors.white70,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      _foundProduct != null
                                          ? 'Barcode Berhasil Terdeteksi!'
                                          : (_isProcessingFrame
                                              ? 'Sedang memproses barcode...'
                                              : (kIsWeb
                                                  ? 'Arahkan barcode ke webcam laptop / kamera HP'
                                                  : (_isWindowsDesktop
                                                      ? 'Arahkan barcode ke webcam laptop'
                                                      : 'Posisikan barcode produk tepat di dalam kotak'))),
                                      softWrap: true,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: _foundProduct != null ? Colors.white : Colors.white70,
                                        fontSize: 10,
                                        fontWeight: _foundProduct != null ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Manual Barcode Input / Hardware Barcode Gun Input
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            hintText: 'Ketik nama barang / scan barcode...',
                            hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            filled: true,
                            fillColor: AppColors.surfaceContainerLow,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            prefixIcon: const Icon(Icons.barcode_reader, size: 20, color: AppColors.onSurfaceVariant),
                            suffixIcon: _codeCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: _resetScan,
                                  )
                                : null,
                          ),
                          onChanged: (val) {
                            if (val.trim().length >= 2) {
                              _searchBarcode(val);
                            } else if (val.trim().isEmpty) {
                              _resetScan();
                            }
                          },
                          onSubmitted: _searchBarcode,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _searchBarcode(_codeCtrl.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Cari', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Quick Presets to test scanning
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      const Text(
                        'Contoh Barcode: ',
                        style: TextStyle(fontSize: 10.5, color: AppColors.textMuted, height: 2),
                      ),
                      ...pos.products.where((p) => p.barcode.trim().isNotEmpty).take(5).map((p) {
                        return ActionChip(
                          backgroundColor: AppColors.surfaceContainerLow,
                          side: const BorderSide(color: AppColors.outlineVariant, width: 0.5),
                          label: Text(
                            '${p.name.split(' ').first}: ${p.barcode}',
                            style: const TextStyle(fontSize: 10, color: AppColors.onSurface),
                          ),
                          onPressed: () {
                            _onBarcodeDetected(p.barcode);
                          },
                        );
                      }),
                    ],
                  ),

                  // FOUND PRODUCT RESULT CARD
                  if (_foundProduct != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainerSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.secondary, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, size: 12, color: Colors.white),
                                    SizedBox(width: 4),
                                    Text(
                                      'PRODUK COCOK',
                                      style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Barcode: ${_foundProduct!.barcode}',
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontFamily: 'JetBrains Mono',
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: ProductImage(
                                  imageUrl: _foundProduct!.imageUrl,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  iconSize: 28,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _foundProduct!.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: AppColors.onSurface,
                                      ),
                                      softWrap: true,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Kategori: ${_foundProduct!.category}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.5, color: AppColors.onSurfaceVariant),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          CurrencyFormatter.format(_foundProduct!.sellPrice),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: _foundProduct!.isCriticalStock
                                                ? AppColors.errorContainer
                                                : AppColors.surfaceContainerHigh,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Stok: ${_foundProduct!.stock} ${_foundProduct!.unit}',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              color: _foundProduct!.isCriticalStock
                                                  ? AppColors.onErrorContainer
                                                  : AppColors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Action Buttons
                          Row(
                            children: [
                              // Button: Apply / Show in Search
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.pop(context, _foundProduct!.barcode);
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.search, size: 15),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          isSmallScreen ? 'Pencarian' : 'Tampilkan di Pencarian',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Button: Add to Cart (if in Kasir)
                              if (widget.showAddToCart) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      pos.addToCart(_foundProduct!);
                                      Navigator.pop(context, _foundProduct!.barcode);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('${_foundProduct!.name} dimasukkan ke keranjang!'),
                                          duration: const Duration(seconds: 2),
                                          backgroundColor: AppColors.secondary,
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.secondary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.add_shopping_cart, size: 15),
                                        SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            '+ Keranjang',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_otherMatches.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.playlist_add_check, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Produk Lain yang Cocok (${_otherMatches.length}):',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 54,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _otherMatches.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (ctx, i) {
                            final p = _otherMatches[i];
                            return InkWell(
                              onTap: () => _selectProduct(p),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 220),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.outlineVariant, width: 0.8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: ProductImage(
                                        imageUrl: p.imageUrl,
                                        width: 38,
                                        height: 38,
                                        fit: BoxFit.cover,
                                        iconSize: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.onSurface,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${CurrencyFormatter.format(p.sellPrice)} • ${p.barcode}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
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
                    ],
                  ] else if (_notFound) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.error.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline, color: AppColors.onErrorContainer, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Barcode "$_scannedBarcode" belum terdaftar di katalog produk.',
                                  softWrap: true,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.onErrorContainer,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              TextButton(
                                onPressed: _resetScan,
                                child: const Text('Scan Ulang', style: TextStyle(fontSize: 11)),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context, _scannedBarcode);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                child: const Text('Gunakan Kode Ini', style: TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Live Cart Summary Bar (saat di kasir)
          if (widget.showAddToCart) ...[
            const SizedBox(height: 10),
            Container(
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 10 : 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.outlineVariant, width: 0.8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainerSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.shopping_cart, color: AppColors.secondary, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${pos.cartTotalQuantity} Barang di Keranjang',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              Text(
                                CurrencyFormatter.format(pos.cartTotalAmount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check, size: 16),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 10 : 14, vertical: 9),
                    ),
                    label: Text(
                      isSmallScreen ? 'Selesai' : 'Selesai Scan',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
