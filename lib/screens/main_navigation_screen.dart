import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/pos_provider.dart';
import '../theme/app_theme.dart';
import 'akun/akun_screen.dart';
import 'beranda/beranda_screen.dart';
import 'kategori/kategori_screen.dart';
import 'keranjang/keranjang_screen.dart';
import 'scan/scan_barcode_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final VoidCallback? onProfileTap;
  final String? userPhotoUrl;
  final String? userName;
  final String? userEmail;
  final String userRole; // 'owner' | 'kasir'

  const MainNavigationScreen({
    super.key,
    this.onProfileTap,
    this.userPhotoUrl,
    this.userName,
    this.userEmail,
    this.userRole = 'owner',
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  int _previousIndex = 0;

  bool get _isOwner => widget.userRole.toLowerCase().trim() == 'owner';

  @override
  void initState() {
    super.initState();
    // Kasir hanya bisa scan barang -> langsung masuk tab Scan (index 0 pada mode Kasir)
    _currentIndex = 0;
    _previousIndex = 0;
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() {
      final scanIdx = _isOwner ? 2 : 0;
      if (_currentIndex != scanIdx) {
        _previousIndex = _currentIndex;
      }
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final cartCount = pos.cartTotalQuantity;

    // MODE KASIR: Hanya Scan Barang (+ Keranjang hasil scan & Akun)
    if (!_isOwner) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _currentIndex.clamp(0, 2),
          children: [
            ScanBarcodeScreen(
              isActive: _currentIndex == 0,
              isKasirMode: true,
              onBack: () => _onTabTapped(1),
            ),
            KeranjangScreen(
              isKasirMode: true,
              onBackToHome: () => _onTabTapped(0),
              onOpenScan: () => _onTabTapped(0),
            ),
            AkunScreen(
              userName: widget.userName,
              userEmail: widget.userEmail,
              userPhotoUrl: widget.userPhotoUrl,
              userRole: 'kasir',
            ),
          ],
        ),
        bottomNavigationBar: _buildKasirBottomNav(context, cartCount),
      );
    }

    // MODE OWNER: Akses penuh 5 tab & kelola toko
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          BerandaScreen(
            onNavigateTab: _onTabTapped,
            onSelectCategory: (catName) {
              pos.setCategory(catName);
              _onTabTapped(1);
            },
          ),
          KategoriScreen(
            onBackToHome: () => _onTabTapped(0),
            onOpenCart: () => _onTabTapped(3),
          ),
          ScanBarcodeScreen(
            isActive: _currentIndex == 2,
            isKasirMode: false,
            onBack: () => _onTabTapped(_previousIndex == 2 ? 0 : _previousIndex),
          ),
          KeranjangScreen(
            isKasirMode: false,
            onBackToHome: () => _onTabTapped(0),
            onOpenScan: () => _onTabTapped(2),
          ),
          AkunScreen(
            userName: widget.userName,
            userEmail: widget.userEmail,
            userPhotoUrl: widget.userPhotoUrl,
            userRole: 'owner',
          ),
        ],
      ),
      bottomNavigationBar: _buildOwnerBottomNav(context, cartCount),
    );
  }

  Widget _buildKasirBottomNav(BuildContext context, int cartCount) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      height: 64 + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildNavItem(
            index: 0,
            icon: Icons.qr_code_scanner_outlined,
            activeIcon: Icons.qr_code_scanner_rounded,
            label: 'Scan Barang',
          ),
          _buildNavItem(
            index: 1,
            icon: Icons.shopping_cart_outlined,
            activeIcon: Icons.shopping_cart_rounded,
            label: 'Keranjang',
            badgeCount: cartCount,
          ),
          _buildNavItem(
            index: 2,
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Akun',
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerBottomNav(BuildContext context, int cartCount) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      height: 64 + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Beranda',
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view_rounded,
                label: 'Kategori',
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _onTabTapped(2),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const SizedBox(height: 36),
                      Text(
                        'Scan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: _currentIndex == 2 ? FontWeight.bold : FontWeight.w500,
                          color: _currentIndex == 2
                              ? AppColors.maduraRed
                              : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
              _buildNavItem(
                index: 3,
                icon: Icons.shopping_cart_outlined,
                activeIcon: Icons.shopping_cart_rounded,
                label: 'Keranjang',
                badgeCount: cartCount,
              ),
              _buildNavItem(
                index: 4,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Akun',
              ),
            ],
          ),
          Positioned(
            top: -18,
            child: GestureDetector(
              onTap: () => _onTabTapped(2),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.maduraRed, AppColors.maduraRedDark],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  border: Border.all(color: Colors.white, width: 3.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.maduraRed.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? AppColors.maduraRed : const Color(0xFF64748B);

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTabTapped(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  color: color,
                  size: 23,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.maduraRed,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
