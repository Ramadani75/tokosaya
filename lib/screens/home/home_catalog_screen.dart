import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import '../main_navigation_screen.dart';

class HomeCatalogScreen extends StatefulWidget {
  const HomeCatalogScreen({super.key});

  @override
  State<HomeCatalogScreen> createState() => _HomeCatalogScreenState();
}

class _HomeCatalogScreenState extends State<HomeCatalogScreen> {
  Map<String, String?> _userData = {};
  late final Stream<String> _roleStream;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _roleStream = AuthService().streamCurrentUserRole();
  }

  Future<void> _loadUserInfo() async {
    final auth = AuthService();
    final profile = auth.getCurrentUserProfile();
    final firebaseUser = auth.currentUser;

    if (mounted) {
      setState(() {
        _userData = {
          'uid': firebaseUser?.uid ?? profile['uid'] ?? '',
          'name': profile['nama'] ?? firebaseUser?.displayName ?? 'Kasir Cak Arip',
          'email': firebaseUser?.email ?? profile['email'] ?? 'kasir@tokomadura.com',
          'photo': profile['fotoProfil'] ?? firebaseUser?.photoURL,
        };
      });
    }
  }

  void _showUserAccountSheet(String userRole) {
    final isOwner = userRole == 'owner';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.primary,
                backgroundImage: _userData['photo'] != null && _userData['photo']!.isNotEmpty
                    ? NetworkImage(_userData['photo']!)
                    : null,
                child: _userData['photo'] == null || _userData['photo']!.isEmpty
                    ? Text(
                        (_userData['name'] != null && _userData['name']!.trim().isNotEmpty)
                            ? _userData['name']!.trim().substring(0, 1).toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.0,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 14),
              Text(
                _userData['name'] ?? (isOwner ? 'Owner' : 'Kasir'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _userData['email'] ?? '',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOwner
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isOwner ? 'Owner • Pengelola Toko' : 'Kasir • Scan Barang',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOwner ? AppColors.primary : const Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await AuthService().signOut();
                    if (mounted) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                  label: const Text('Keluar dari Akun (Logout)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cachedRole = AuthService().cachedRoleForCurrentUser;
    return StreamBuilder<String>(
      stream: _roleStream,
      initialData: cachedRole,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Color(0xFFC80C16),
            body: Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        final userRole = snapshot.data == 'owner' ? 'owner' : 'kasir';

        return MainNavigationScreen(
          key: ValueKey('nav_$userRole'),
          userRole: userRole,
          onProfileTap: () => _showUserAccountSheet(userRole),
          userPhotoUrl: _userData['photo'],
          userName: _userData['name'],
          userEmail: _userData['email'],
        );
      },
    );
  }
}
