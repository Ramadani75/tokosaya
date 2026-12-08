import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../../widgets/product_image.dart';
import '../receipt/receipt_screen.dart';
import '../stok/stok_screen.dart' show TokoMaduraBottomWavePainter;

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _cashController = TextEditingController();
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    final pos = Provider.of<PosProvider>(context, listen: false);
    final initialCash = pos.cashPaid >= pos.cartTotalAmount
        ? pos.cashPaid
        : pos.cartTotalAmount;
    if (pos.cashPaid < pos.cartTotalAmount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          pos.setCashPaid(initialCash);
        }
      });
    }
    _cashController.text = initialCash.toInt().toString();
  }

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  String _formatRpSpaced(double amount) {
    final isNeg = amount < 0;
    return '${isNeg ? '-' : ''}Rp ${CurrencyFormatter.formatShortNumber(amount.abs().round())}';
  }

  void _confirmClearCart(BuildContext context, PosProvider pos) {
    if (pos.cart.isEmpty) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Hapus Semua Barang?',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Semua barang di transaksi ini akan dihapus dari keranjang.',
          style: GoogleFonts.poppins(fontSize: 13, color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              pos.clearCart();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD01119),
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
  }

  void _showVoucherPicker(BuildContext context, PosProvider pos) {
    final vouchers = [
      {
        'code': 'HEMAT5K',
        'title': 'Potongan Belanja Rp 5.000',
        'desc': 'Minimal belanja Rp 25.000 di Toko Madura',
      },
      {
        'code': 'ONGKIRGRATIS',
        'title': 'Gratis Biaya Layanan & Kemasan',
        'desc': 'Bebas biaya kantong kemasan warung',
      },
      {
        'code': 'MADURA10',
        'title': 'Promo Member Setia 10%',
        'desc': 'Khusus pelanggan Toko Madura',
      },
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
                const Icon(Icons.local_offer_rounded, color: Color(0xFFD01119)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pilih Voucher Toko Madura',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...vouchers.map((v) {
              final active = pos.activeVoucherCode == v['code'];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFFFF1F2) : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active ? const Color(0xFFD01119) : const Color(0xFFFDE68A),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v['title']!,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            v['desc']!,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        pos.setActiveVoucherCode(active ? null : v['code']);
                        if (v['code'] == 'ONGKIRGRATIS') {
                          pos.togglePlastic(active);
                        }
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: active ? Colors.grey : const Color(0xFFD01119),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        active ? 'Lepas' : 'Pakai',
                        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _finalizeTransaction(BuildContext parentContext, PosProvider pos) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      final trx = await pos.completeTransaction();
      if (parentContext.mounted) {
        Navigator.pushReplacement(
          parentContext,
          MaterialPageRoute(
            builder: (_) => ReceiptScreen(transaction: trx),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCompleting = false);
        ScaffoldMessenger.of(parentContext).showSnackBar(
          SnackBar(
            content: Text('GAGAL CHECKOUT FIRESTORE: $e'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _openPaymentConfirmationSheet(BuildContext parentContext, PosProvider pos) {
    final total = pos.cartTotalAmount;
    if (pos.selectedPaymentMethod == 'Tunai' && pos.cashPaid < total) {
      pos.setCashPaid(total);
      _cashController.text = total.toInt().toString();
    } else {
      _cashController.text = pos.cashPaid.toInt().toString();
    }

    showModalBottomSheet(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Consumer<PosProvider>(
            builder: (context, provider, _) {
              final method = provider.selectedPaymentMethod;
              final currTotal = provider.cartTotalAmount;
              final change = provider.changeAmount;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SingleChildScrollView(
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
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                method == 'Tunai'
                                    ? Icons.payments_rounded
                                    : method == 'QRIS'
                                        ? Icons.qr_code_2_rounded
                                        : method == 'Transfer'
                                            ? Icons.account_balance_rounded
                                            : Icons.account_balance_wallet_rounded,
                                color: const Color(0xFFD01119),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pembayaran $method',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    'Total Tagihan: ${_formatRpSpaced(currTotal)}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFD01119),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(sheetCtx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (method == 'Tunai') ...[
                          Text(
                            'Uang Diterima Pelanggan',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Rp',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFD01119),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _cashController,
                                    keyboardType: TextInputType.number,
                                    style: GoogleFonts.poppins(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onChanged: (val) {
                                      provider.setCashPaid(double.tryParse(val) ?? 0.0);
                                    },
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.backspace_outlined, size: 18),
                                  onPressed: () {
                                    _cashController.text = '0';
                                    provider.setCashPaid(0);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildCashChip(
                                'Uang Pas',
                                currTotal,
                                provider.cashPaid == currTotal,
                                () {
                                  provider.setCashPaid(currTotal);
                                  _cashController.text = currTotal.toInt().toString();
                                },
                              ),
                              _buildCashChip(
                                'Rp 50.000',
                                50000,
                                provider.cashPaid == 50000,
                                () {
                                  provider.setCashPaid(50000);
                                  _cashController.text = '50000';
                                },
                              ),
                              _buildCashChip(
                                'Rp 100.000',
                                100000,
                                provider.cashPaid == 100000,
                                () {
                                  provider.setCashPaid(100000);
                                  _cashController.text = '100000';
                                },
                              ),
                              _buildCashChip(
                                'Rp 200.000',
                                200000,
                                provider.cashPaid == 200000,
                                () {
                                  provider.setCashPaid(200000);
                                  _cashController.text = '200000';
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: change >= 0
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        change >= 0 ? 'Kembalian Kasir' : 'Uang Kurang!',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: change >= 0
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFFB91C1C),
                                        ),
                                      ),
                                      Text(
                                        CurrencyFormatter.getChangeBreakdownHint(change),
                                        style: GoogleFonts.poppins(
                                          fontSize: 10.5,
                                          color: const Color(0xFF334155),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _formatRpSpaced(change),
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: change >= 0
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFB91C1C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (method == 'QRIS') ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: QrImageView(
                                data:
                                    '00020101021226670016ID.CO.MADURA.POS01189360000201100425204581253033605802ID5916WARUNG CAK ARIP6007JAKARTA62070703A0154${currTotal.toInt()}6304',
                                version: QrVersions.auto,
                                size: 170.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Pindai QRIS Standar BI menggunakan aplikasi m-Banking atau e-Wallet pembeli.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ] else if (method == 'Transfer') ...[
                          _buildBankTile(context, 'Bank BCA', '8820-1928-33', 'A.N. TOKO MADURA'),
                          const SizedBox(height: 8),
                          _buildBankTile(context, 'Bank Mandiri', '1370-0091-8822', 'A.N. TOKO MADURA'),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'DANA • OVO • GoPay • ShopeePay',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'No. HP Tujuan: ${provider.storeProfile.phone}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFD01119),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: (method == 'Tunai' && change < 0) || _isCompleting
                                ? null
                                : () async {
                                    Navigator.pop(sheetCtx);
                                    await _finalizeTransaction(parentContext, provider);
                                  },
                            icon: _isCompleting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(
                              'Konfirmasi & Cetak Struk',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFC80C16),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCashChip(
    String label,
    double amount,
    bool active,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: active ? Colors.white : const Color(0xFF1E293B),
        ),
      ),
      selected: active,
      selectedColor: const Color(0xFFD01119),
      backgroundColor: const Color(0xFFF1F5F9),
      side: BorderSide.none,
      onSelected: (_) => onTap(),
    );
  }

  Widget _buildBankTile(
    BuildContext context,
    String bank,
    String account,
    String holder,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bank,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  account,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFD01119),
                  ),
                ),
                Text(
                  holder,
                  style: GoogleFonts.poppins(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFFD01119)),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: account));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Nomor rekening $bank disalin!'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final topPad = MediaQuery.of(context).padding.top;

    final subtotal = pos.cartSubtotal;
    final plasticFee = pos.includePlastic ? pos.plasticFee : 0.0;
    final total = pos.cartTotalAmount;
    final totalQty = pos.cartTotalQuantity;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F9),
      body: Stack(
        children: [
          // Top curved Red + Yellow header backdrop
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topPad + 112,
            child: const CustomPaint(painter: _CheckoutHeaderBgPainter()),
          ),

          // Decorative wave ribbon at very bottom
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 36,
            child: IgnorePointer(
              child: CustomPaint(painter: TokoMaduraBottomWavePainter()),
            ),
          ),

          Column(
            children: [
              // 1. HEADER TOP BAR: Back button + TOKO MADURA + Hapus Semua pill
              Padding(
                padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 12),
                child: Row(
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
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.white,
                                    height: 0.95,
                                  ),
                                ),
                                Text(
                                  'MADURA',
                                  style: GoogleFonts.poppins(
                                    fontSize: isSmall ? 15.5 : 17.5,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    color: const Color(0xFFFFEA00),
                                    height: 0.96,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                SizedBox(
                                  width: isSmall ? 72 : 82,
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
                    GestureDetector(
                      onTap: () => _confirmClearCart(context, pos),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Hapus Semua',
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. BODY CONTENT
              Expanded(
                child: pos.cart.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 62,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Keranjang Belanja Kosong',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Tambahkan barang terlebih dahulu untuk melanjutkan transaksi.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFD01119),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: Text(
                                    'Kembali Belanja',
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 46),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // CARD 1: DETAIL TRANSAKSI
                            Container(
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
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
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFEBEB),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFFFECACA),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.receipt_long_rounded,
                                          color: Color(0xFFD01119),
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Detail Transaksi',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ...pos.cart.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final item = entry.value;
                                    return Column(
                                      children: [
                                        if (idx > 0)
                                          Divider(
                                            height: 1,
                                            color: Colors.grey.shade100,
                                          ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              Container(
                                                width: isSmall ? 46 : 54,
                                                height: isSmall ? 46 : 54,
                                                padding: const EdgeInsets.all(3),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF8FAFC),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius: BorderRadius.circular(8),
                                                  child: ProductImage(
                                                    imageUrl: item.product.imageUrl,
                                                    fit: BoxFit.contain,
                                                    iconSize: 22,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.product.name,
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: isSmall ? 12 : 12.8,
                                                        fontWeight: FontWeight.bold,
                                                        color: const Color(0xFF0F172A),
                                                        height: 1.2,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      _formatRpSpaced(
                                                        item.product.sellPrice,
                                                      ),
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 11.2,
                                                        color: const Color(0xFF475569),
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              // Pill Stepper (- qty +)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF4F6F9),
                                                  borderRadius: BorderRadius.circular(18),
                                                  border: Border.all(
                                                    color: const Color(0xFFE2E8F0),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    GestureDetector(
                                                      onTap: () => pos.decrementCartItem(
                                                        item.product.id,
                                                      ),
                                                      child: Container(
                                                        width: 22,
                                                        height: 22,
                                                        decoration: const BoxDecoration(
                                                          color: Colors.white,
                                                          shape: BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons.remove,
                                                          size: 13,
                                                          color: Color(0xFF475569),
                                                        ),
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                      ),
                                                      child: Text(
                                                        '${item.quantity}',
                                                        style: GoogleFonts.poppins(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.bold,
                                                          color: const Color(0xFF0F172A),
                                                        ),
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      onTap: () =>
                                                          pos.addToCart(item.product),
                                                      child: Container(
                                                        width: 22,
                                                        height: 22,
                                                        decoration: const BoxDecoration(
                                                          color: Colors.white,
                                                          shape: BoxShape.circle,
                                                        ),
                                                        child: const Icon(
                                                          Icons.add,
                                                          size: 13,
                                                          color: Color(0xFFD01119),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    _formatRpSpaced(item.subtotal),
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w800,
                                                      color: const Color(0xFFD01119),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  GestureDetector(
                                                    onTap: () => pos.removeFromCart(
                                                      item.product.id,
                                                    ),
                                                    child: const Padding(
                                                      padding: EdgeInsets.all(2),
                                                      child: Icon(
                                                        Icons.delete_outline_rounded,
                                                        size: 16,
                                                        color: Color(0xFF64748B),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // CARD 2: GUNAKAN VOUCHER PILL
                            InkWell(
                              onTap: () => _showVoucherPicker(context, pos),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFFECDD3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFD01119),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.percent_rounded,
                                        color: Colors.white,
                                        size: 17,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            pos.activeVoucherCode != null
                                                ? 'Voucher Aktif: ${pos.activeVoucherCode}'
                                                : 'Gunakan Voucher',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                          Text(
                                            pos.activeVoucherCode != null
                                                ? 'Ketuk untuk ganti atau lepas voucher'
                                                : 'Pilih voucher untuk potongan harga',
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
                            const SizedBox(height: 10),

                            // CARD 3: RINGKASAN BELANJA
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.045),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD01119),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.calculate_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Ringkasan Belanja',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _buildSummaryRow(
                                    label: 'Total Harga ($totalQty Barang)',
                                    value: _formatRpSpaced(subtotal),
                                    valueWeight: FontWeight.bold,
                                  ),
                                  const SizedBox(height: 6),
                                  _buildSummaryRow(
                                    label: 'Diskon',
                                    value: '- Rp 0',
                                    valueColor: const Color(0xFFD01119),
                                    valueWeight: FontWeight.bold,
                                  ),
                                  const SizedBox(height: 6),
                                  InkWell(
                                    onTap: () => pos.togglePlastic(!pos.includePlastic),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Biaya Layanan',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12.2,
                                                color: const Color(0xFF334155),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: pos.includePlastic
                                                    ? const Color(0xFFDCFCE7)
                                                    : const Color(0xFFF1F5F9),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                pos.includePlastic ? 'Kantong On' : 'Off',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: pos.includePlastic
                                                      ? const Color(0xFF15803D)
                                                      : const Color(0xFF64748B),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          _formatRpSpaced(plasticFee),
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 18, color: Color(0xFFE2E8F0)),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total Pembayaran',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _formatRpSpaced(total),
                                          style: GoogleFonts.poppins(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            color: const Color(0xFFC80C16),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // CARD 4: METODE PEMBAYARAN (4 TILES)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.045),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD01119),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.credit_card_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Metode Pembayaran',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildPaymentTile(
                                          label: 'Tunai',
                                          icon: Icons.payments_rounded,
                                          isSelected: pos.selectedPaymentMethod == 'Tunai',
                                          onTap: () => pos.setPaymentMethod('Tunai'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildPaymentTile(
                                          label: 'QRIS',
                                          icon: Icons.qr_code_2_rounded,
                                          isSelected: pos.selectedPaymentMethod == 'QRIS',
                                          onTap: () => pos.setPaymentMethod('QRIS'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildPaymentTile(
                                          label: 'Transfer Bank',
                                          icon: Icons.account_balance_rounded,
                                          isSelected:
                                              pos.selectedPaymentMethod == 'Transfer',
                                          onTap: () => pos.setPaymentMethod('Transfer'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildPaymentTile(
                                          label: 'E-Wallet',
                                          icon: Icons.account_balance_wallet_rounded,
                                          isSelected:
                                              pos.selectedPaymentMethod == 'E-Wallet',
                                          onTap: () => pos.setPaymentMethod('E-Wallet'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 5. BAYAR SEKARANG > BUTTON
                            SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isCompleting
                                    ? null
                                    : () => _openPaymentConfirmationSheet(context, pos),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC80C16),
                                  foregroundColor: Colors.white,
                                  elevation: 3,
                                  shadowColor:
                                      const Color(0xFFC80C16).withValues(alpha: 0.35),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                ),
                                child: _isCompleting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        children: [
                                          const Spacer(),
                                          const Icon(
                                            Icons.account_balance_wallet_rounded,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Bayar Sekarang',
                                            style: GoogleFonts.poppins(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const Spacer(),
                                          const Icon(Icons.chevron_right_rounded, size: 22),
                                        ],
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
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    Color valueColor = const Color(0xFF0F172A),
    FontWeight valueWeight = FontWeight.w600,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12.2,
            color: const Color(0xFF334155),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: valueWeight,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentTile({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 68,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFFFF8F8) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFFD01119)
                    : const Color(0xFFE2E8F0),
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected
                      ? const Color(0xFFD01119)
                      : const Color(0xFF334155),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 10.2,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected
                          ? const Color(0xFFD01119)
                          : const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isSelected)
            Positioned(
              top: -5,
              right: -4,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFFD01119),
                  size: 18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckoutHeaderBgPainter extends CustomPainter {
  const _CheckoutHeaderBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final yellowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD600), Color(0xFFFFEA00)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final yellowPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.72)
      ..quadraticBezierTo(w * 0.55, h * 0.96, 0, h * 0.90)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    final redPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBA0C16), Color(0xFFE31B23)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final redPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.66)
      ..quadraticBezierTo(w * 0.52, h * 0.90, 0, h * 0.84)
      ..close();
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant _CheckoutHeaderBgPainter oldDelegate) => false;
}
