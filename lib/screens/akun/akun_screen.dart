import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/pos_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../auth/login_screen.dart';
import '../laporan/laporan_screen.dart';
import '../pengaturan/pengaturan_screen.dart';
import '../stok/stok_screen.dart';
import 'role_management_screen.dart';

class AkunScreen extends StatelessWidget {
  final String? userName;
  final String? userEmail;
  final String? userPhotoUrl;
  final String userRole; // 'owner' | 'kasir'

  const AkunScreen({
    super.key,
    this.userName,
    this.userEmail,
    this.userPhotoUrl,
    this.userRole = 'owner',
  });

  bool get _isOwner => userRole.toLowerCase().trim() == 'owner';

  void _openRoleManagement(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RoleManagementScreen(),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MaduraSubScreenScaffold(
          title: 'Pengaturan Warung & Printer',
          body: PengaturanScreen(),
        ),
      ),
    );
  }

  void _openLaporan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LaporanScreen(),
      ),
    );
  }

  void _openStok(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StokScreen(),
      ),
    );
  }

  void _showAddressDialog(BuildContext context, PosProvider pos) {
    final ctrl = TextEditingController(text: pos.storeProfile.address);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Alamat Toko', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Alamat Lengkap',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final profile = pos.storeProfile;
              profile.address = ctrl.text.trim().isEmpty ? 'Jl. Raya Madura No.12' : ctrl.text.trim();
              pos.saveStoreProfile(profile);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maduraRed, foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text(content, style: const TextStyle(fontSize: 13, height: 1.4)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maduraRed, foregroundColor: Colors.white),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignOut(BuildContext context) async {
    await AuthService().signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final displayName = (userName != null && userName!.trim().isNotEmpty)
        ? userName!.trim()
        : 'Pelanggan';
    final displayEmail = (userEmail != null && userEmail!.trim().isNotEmpty)
        ? userEmail!.trim()
        : 'Akun Aktif Warung Madura';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. CURVED RED TOP HEADER (matching Reference 1 Bottom-Right)
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFB30016), Color(0xFFD6001C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.elliptical(340, 28)),
            ),
            child: Stack(
              children: [
                // Subtle storefront illustration on bottom-right
                const Positioned(
                  right: -6,
                  bottom: 0,
                  child: Opacity(
                    opacity: 0.92,
                    child: MaduraStorefrontGraphic(width: 112, height: 86),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 16,
                    right: 12,
                    bottom: 24,
                  ),
                  child: Column(
                    children: [
                      // Settings gear top-right (khusus Owner)
                      if (_isOwner)
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _openSettings(context),
                            icon: const Icon(Icons.settings_outlined, color: Colors.white, size: 24),
                            tooltip: 'Pengaturan Warung',
                          ),
                        )
                      else
                        const SizedBox(height: 12),
                      Row(
                        children: [
                          // Avatar Circle
                          Container(
                            width: isSmall ? 64 : 74,
                            height: isSmall ? 64 : 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: userPhotoUrl != null && userPhotoUrl!.trim().isNotEmpty
                                ? Image.network(
                                    userPhotoUrl!.trim(),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.person_rounded,
                                      size: 42,
                                      color: AppColors.maduraRed,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_rounded,
                                    size: 44,
                                    color: AppColors.maduraRed,
                                  ),
                          ),
                          const SizedBox(width: 14),

                          // Name, Subtitle, Pill Button
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Halo, $displayName!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmall ? 16 : 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isOwner
                                        ? const Color(0xFFFFD600)
                                        : Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isOwner
                                            ? Icons.verified_user_rounded
                                            : Icons.qr_code_scanner_rounded,
                                        size: 12,
                                        color: _isOwner
                                            ? const Color(0xFF7C2D12)
                                            : Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          _isOwner
                                              ? 'Role: Owner (Kelola Toko)'
                                              : 'Role: Kasir (Scan Barang)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _isOwner
                                                ? const Color(0xFF7C2D12)
                                                : Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () => _handleSignOut(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Ganti Akun / Keluar',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppColors.maduraRedDark,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: AppColors.maduraRedDark,
                                          size: 16,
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
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. MENU LIST SECTION (Warung Admin Tools & Pengaturan)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  if (_isOwner) ...[
                    _buildMenuItem(
                      icon: Icons.manage_accounts_rounded,
                      title: 'Kelola Owner & Kasir',
                      subtitle: 'Atur hak akses akun Owner & Kasir',
                      onTap: () => _openRoleManagement(context),
                    ),
                    const Divider(height: 1, indent: 52),
                    _buildMenuItem(
                      icon: Icons.location_on_outlined,
                      title: 'Alamat Toko',
                      subtitle: pos.storeProfile.address,
                      onTap: () => _showAddressDialog(context, pos),
                    ),
                    const Divider(height: 1, indent: 52),
                    _buildMenuItem(
                      icon: Icons.inventory_2_outlined,
                      title: 'Kelola Stok & Tambah Produk',
                      subtitle: '${pos.products.length} produk terdaftar di warung',
                      onTap: () => _openStok(context),
                    ),
                    const Divider(height: 1, indent: 52),
                    _buildMenuItem(
                      icon: Icons.bar_chart_rounded,
                      title: 'Laporan Omset & Keuangan',
                      subtitle: 'Hari ini: ${CurrencyFormatter.format(pos.todayOmset)}',
                      onTap: () => _openLaporan(context),
                    ),
                    const Divider(height: 1, indent: 52),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.qr_code_scanner_rounded,
                              color: Color(0xFF2563EB),
                              size: 22,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Mode Kasir: Anda hanya memiliki akses untuk scan barang dan memproses transaksi kasir.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF1E3A8A),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Bantuan & Pusat Layanan',
                    onTap: () => _showInfoDialog(
                      context,
                      'Bantuan & Pusat Layanan',
                      'Butuh bantuan scan barcode, printer bluetooth, atau transaksi kasir?\n\n'
                      '• Hubungi Admin Toko Madura Cak Arip\n'
                      '• Telp/WA: ${pos.storeProfile.phone}\n'
                      '• Jam Operasional: Buka 24 Jam Nonstop',
                    ),
                  ),
                  const Divider(height: 1, indent: 52),
                  _buildMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang Toko Madura',
                    onTap: () => _showInfoDialog(
                      context,
                      'Tentang ${pos.storeProfile.name}',
                      '${pos.storeProfile.name}\n'
                      '"${pos.storeProfile.slogan}"\n\n'
                      'Alamat: ${pos.storeProfile.address}\n'
                      'Aplikasi POS & Belanja Cepat Warung Madura Modern dengan sinkronisasi cloud real-time dan scanner barcode kamera.',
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

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: const Color(0xFF475569), size: 22),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            )
          : null,
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
    );
  }
}
