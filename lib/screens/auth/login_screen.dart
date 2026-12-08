import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/google_logo.dart';
import '../home/home_catalog_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = true;

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(text: _emailController.text.trim());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset, color: AppColors.maduraRed),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Lupa Password?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alamat email akun Anda. Kami akan mengirimkan tautan untuk mengatur ulang kata sandi melalui Firebase.',
              style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant, height: 1.3),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Alamat Email',
                hintText: 'nama@email.com',
                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan email yang valid!'),
                    backgroundColor: AppColors.error,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await AuthService().sendPasswordResetEmail(email);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Tautan reset kata sandi telah dikirim ke $email'),
                      backgroundColor: AppColors.secondary,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal mengirim reset email: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maduraRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Kirim Link'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.maduraRed),
                SizedBox(width: 16),
                Text(
                  'Memproses...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _hideLoadingDialog() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  void _showNotRegisteredDialog({required String email, String? name}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_off_rounded, color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Belum Mempunyai Akun',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              email.isNotEmpty
                  ? 'Akun ($email) belum terdaftar di database sistem Toko Madura.'
                  : 'Akun Anda belum terdaftar di database sistem Toko Madura.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.onSurface),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: AppColors.error, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pengguna yang belum mendaftarkan akun tidak dapat masuk. Silakan mendaftar akun baru terlebih dahulu.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF991B1B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RegisterScreen(
                    prefillEmail: email,
                    prefillName: name,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.person_add_alt_1, size: 16),
            label: const Text('Daftar Sekarang'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maduraRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    _showLoadingDialog();

    try {
      await AuthService().signInWithGoogle();

      _hideLoadingDialog();
      setState(() => _isLoading = false);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeCatalogScreen()),
        );
      }
    } catch (e) {
      _hideLoadingDialog();
      setState(() => _isLoading = false);
      if (mounted) {
        _showErrorSnackBar(e.toString());
      }
    }
  }

  Future<void> _handleEmailLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);
    _showLoadingDialog();

    try {
      await AuthService().signInWithEmail(
        email: email,
        password: password,
      );

      _hideLoadingDialog();
      setState(() => _isLoading = false);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeCatalogScreen()),
        );
      }
    } catch (e) {
      _hideLoadingDialog();
      setState(() => _isLoading = false);
      if (mounted) {
        final errorMsg = e.toString();
        if (errorMsg.contains('belum terdaftar')) {
          _showNotRegisteredDialog(email: email);
        } else {
          _showErrorSnackBar(errorMsg);
        }
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final topPad = mediaQuery.padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ==========================================
                    // 1. TOP RED TOKO MADURA HERO HEADER
                    // ==========================================
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFB30016), Color(0xFFD6001C), Color(0xFFE30B24)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Yellow + Crimson curved decorative accent top-right
                          Positioned(
                            top: -28,
                            right: -32,
                            child: Container(
                              width: 170,
                              height: 110,
                              decoration: BoxDecoration(
                                color: AppColors.maduraYellowBright,
                                borderRadius: BorderRadius.circular(80),
                              ),
                            ),
                          ),
                          Positioned(
                            top: -42,
                            right: -20,
                            child: Container(
                              width: 165,
                              height: 105,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5001E),
                                borderRadius: BorderRadius.circular(80),
                              ),
                            ),
                          ),

                          // Storefront Photo on right side alongside "Selamat Datang!"
                          Positioned(
                            right: 0,
                            bottom: 14,
                            child: _LoginStorefrontGraphic(
                              width: isSmall ? 172 : 205,
                              height: isSmall ? 130 : 155,
                            ),
                          ),

                          // Left Column: Brand + Selamat Datang! + Subtitle
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              isSmall ? 16 : 20,
                              topPad + 14,
                              isSmall ? 155 : 185,
                              38,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // TOKO MADURA Speed Cart Logo + Yellow Swoosh ("sles kuning")
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    _MaduraSpeedCartLogo(
                                      width: isSmall ? 46 : 52,
                                      height: isSmall ? 36 : 40,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'TOKO',
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: isSmall ? 10 : 11,
                                              fontWeight: FontWeight.w700,
                                              fontStyle: FontStyle.italic,
                                              letterSpacing: 1.0,
                                              height: 1.0,
                                            ),
                                          ),
                                          Text(
                                            'MADURA',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              color: AppColors.maduraYellowBright,
                                              fontSize: isSmall ? 18 : 21,
                                              fontWeight: FontWeight.w800,
                                              fontStyle: FontStyle.italic,
                                              letterSpacing: 0.3,
                                              height: 1.0,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          // Sles / Garis Lengkungan Kuning di bawah MADURA
                                          SizedBox(
                                            width: isSmall ? 92 : 108,
                                            height: 5,
                                            child: CustomPaint(
                                              painter: _YellowSwooshUnderlinePainter(),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Murah • Lengkap • Dekat',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // "Selamat Datang!" with yellow sparkle
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selamat',
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: isSmall ? 24 : 28,
                                              fontWeight: FontWeight.bold,
                                              fontStyle: FontStyle.italic,
                                              height: 1.05,
                                            ),
                                          ),
                                          Text(
                                            'Datang!',
                                            style: GoogleFonts.poppins(
                                              color: AppColors.maduraYellowBright,
                                              fontSize: isSmall ? 26 : 30,
                                              fontWeight: FontWeight.w800,
                                              fontStyle: FontStyle.italic,
                                              height: 1.05,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.auto_awesome,
                                      color: AppColors.maduraYellowBright,
                                      size: 20,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Subtitle
                                Text(
                                  'Belanja lebih mudah\ndi Toko Madura',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    fontSize: isSmall ? 12 : 13.5,
                                    fontWeight: FontWeight.w400,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ==========================================
                    // 2. CURVED WHITE BODY SHEET
                    // ==========================================
                    Expanded(
                      child: Transform.translate(
                        offset: const Offset(0, -22),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            isSmall ? 18 : 24,
                            18,
                            isSmall ? 18 : 24,
                            16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Center Phone + Yellow Shopping Bag Illustration
                              const Center(child: _LoginCenterIllustration()),
                              const SizedBox(height: 12),

                              // "Login ke Akun Anda" + subtitle
                              Text(
                                'Login ke Akun Anda',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: isSmall ? 18.5 : 21,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF191C1E),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Nikmati pengalaman belanja yang lebih praktis\ndi Toko Madura',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: const Color(0xFF64748B),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Form (Email/HP & Password)
                              Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Email / Nomor Handphone Pill Input
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF191C1E),
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Email / Nomor Handphone',
                                        hintStyle: GoogleFonts.poppins(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFEDEFF2),
                                        prefixIcon: const Icon(
                                          Icons.smartphone_rounded,
                                          color: Color(0xFF64748B),
                                          size: 20,
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 15,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                            color: AppColors.maduraRed,
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return 'Email wajib diisi!';
                                        }
                                        if (!v.contains('@')) {
                                          return 'Masukkan email terdaftar (cth: nama@email.com)';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),

                                    // Password Pill Input
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF191C1E),
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Password',
                                        hintStyle: GoogleFonts.poppins(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFEDEFF2),
                                        prefixIcon: const Icon(
                                          Icons.lock_rounded,
                                          color: Color(0xFF64748B),
                                          size: 20,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off_rounded
                                                : Icons.visibility_rounded,
                                            color: const Color(0xFF64748B),
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              setState(() => _obscurePassword = !_obscurePassword),
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 15,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: const BorderSide(
                                            color: AppColors.maduraRed,
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.isEmpty) {
                                          return 'Password wajib diisi!';
                                        }
                                        if (v.length < 6) {
                                          return 'Minimal 6 karakter!';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 10),

                                    // Remember Me (Red Checkbox) & Lupa Password?
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        InkWell(
                                          onTap: () =>
                                              setState(() => _rememberMe = !_rememberMe),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 22,
                                                height: 22,
                                                child: Checkbox(
                                                  value: _rememberMe,
                                                  activeColor: AppColors.maduraRed,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(5),
                                                  ),
                                                  onChanged: (val) =>
                                                      setState(() => _rememberMe = val ?? true),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Text(
                                                'Ingat Saya',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: Color(0xFF334155),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: _showForgotPasswordDialog,
                                          style: TextButton.styleFrom(
                                            visualDensity: VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                          ),
                                          child: const Text(
                                            'Lupa Password?',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.maduraRed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),

                                    // Red Gradient Pill Login Button ("Login ->")
                                    GestureDetector(
                                      onTap: _isLoading ? null : _handleEmailLogin,
                                      child: Container(
                                        height: 50,
                                        padding: const EdgeInsets.symmetric(horizontal: 20),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFB30016), Color(0xFFDF0822)],
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight,
                                          ),
                                          borderRadius: BorderRadius.circular(28),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.maduraRed.withValues(alpha: 0.32),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            const SizedBox(width: 20),
                                            Expanded(
                                              child: Text(
                                                'Login',
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Divider "atau login dengan"
                              Row(
                                children: [
                                  Expanded(child: Divider(color: Colors.grey.shade300, height: 1)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'atau login dengan',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: Colors.grey.shade300, height: 1)),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // 2 Side-by-Side Buttons: Google & Apple
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: _isLoading ? null : _handleGoogleSignIn,
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: AppColors.onSurface,
                                        side: BorderSide(color: Colors.grey.shade300),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(24),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          GoogleLogo(size: 18),
                                          SizedBox(width: 8),
                                          Text(
                                            'Google',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Gunakan login Google atau Email untuk masuk ke Toko Madura.',
                                            ),
                                            backgroundColor: AppColors.maduraRed,
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        side: BorderSide(color: Colors.grey.shade300),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(24),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.apple, size: 20, color: Colors.black),
                                          SizedBox(width: 6),
                                          Text(
                                            'Apple',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // "Belum punya akun? Daftar Sekarang ->"
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Belum punya akun? ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const RegisterScreen(),
                                        ),
                                      );
                                    },
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Daftar Sekarang',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.maduraRed,
                                          ),
                                        ),
                                        SizedBox(width: 3),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          color: AppColors.maduraRed,
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ==========================================
                    // 3. BOTTOM DEGRADASI WARNA MERAH & KUNING KHAS TOKO MADURA
                    // ==========================================
                    SizedBox(
                      height: 58 + mediaQuery.padding.bottom,
                      width: screenWidth,
                      child: CustomPaint(
                        painter: _BottomRibbonPainter(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Foto Toko Madura asli di sisi kanan header Login samping "Selamat Datang!"
class _LoginStorefrontGraphic extends StatelessWidget {
  final double width;
  final double height;

  const _LoginStorefrontGraphic({
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipPath(
        clipper: _StorefrontSlantClipper(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/toko_madura_store.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFD6001C),
                alignment: Alignment.center,
                child: const _MaduraSpeedCartLogo(width: 48, height: 38),
              ),
            ),
            // Soft red blend on left & top edge so it melts seamlessly into the red hero header
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFC80019).withValues(alpha: 0.72),
                      const Color(0xFFD6001C).withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.24, 0.50],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorefrontSlantClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(size.width * 0.14, size.height * 0.22)
      ..quadraticBezierTo(size.width * 0.45, size.height * 0.04, size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.02,
        size.height * 0.45,
        size.width * 0.14,
        size.height * 0.22,
      )
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _StorefrontSlantClipper oldClipper) => false;
}

/// Ilustrasi Tengah HP Berawning & Tas Belanja Kuning (di atas "Login ke Akun Anda")
class _LoginCenterIllustration extends StatelessWidget {
  const _LoginCenterIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 102,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft pink blob backdrop
          Container(
            width: 175,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xFFFCE7EA),
              borderRadius: BorderRadius.circular(40),
            ),
          ),
          // 3 small red ray accents top-left
          Positioned(
            top: 8,
            left: 16,
            child: Transform.rotate(
              angle: -0.4,
              child: const Icon(
                Icons.wifi_rounded,
                color: AppColors.maduraRed,
                size: 16,
              ),
            ),
          ),
          // Red Smartphone with Awning
          Positioned(
            left: 44,
            top: 6,
            child: Transform.rotate(
              angle: -0.05,
              child: Container(
                width: 62,
                height: 92,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(3),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE0122B), Color(0xFFB30016)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    children: [
                      // Mini Red & White Awning on top of phone
                      Row(
                        children: List.generate(5, (i) {
                          return Expanded(
                            child: Container(
                              height: 9,
                              decoration: BoxDecoration(
                                color: i.isEven ? AppColors.maduraRed : Colors.white,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(3),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const Expanded(
                        child: Center(
                          child: _MaduraSpeedCartLogo(
                            width: 38,
                            height: 30,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Yellow Shopping Bag
          Positioned(
            right: 36,
            bottom: 4,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Bag handle
                Container(
                  width: 22,
                  height: 10,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFEAB308), width: 2.5),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                  ),
                ),
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFEA00), Color(0xFFFACC15)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: _MaduraSpeedCartLogo(
                      width: 32,
                      height: 26,
                      cartColor: AppColors.maduraRedDark,
                      streakColor: AppColors.maduraRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gelombang degradasi warna merah-kuning khas Toko Madura di bawah keterangan belum punya akun
class _BottomRibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 1. Soft white-to-warm fade at the top edge of the wave container
    final topFadePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.white, Color(0xFFFFF8E8)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(rect);
    canvas.drawRect(rect, topFadePaint);

    // 2. Degradasi Pita Kuning Emas (Belakang)
    final yellowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFEA00),
          Color(0xFFFFD000),
          Color(0xFFFFA800),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(rect);

    final yellowPath = Path()
      ..moveTo(0, size.height * 0.28)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.14,
        size.width * 0.48,
        size.height * 0.72,
        size.width * 0.78,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.90,
        size.height * 0.26,
        size.width,
        size.height * 0.08,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    // 3. Degradasi Gelombang Merah Utama (Tengah)
    final redPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFDF0822),
          Color(0xFFC80019),
          Color(0xFF9E0012),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    final redPath = Path()
      ..moveTo(0, size.height * 0.56)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.34,
        size.width * 0.52,
        size.height * 0.86,
        size.width * 0.80,
        size.height * 0.44,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.20,
        size.width,
        size.height * 0.14,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // 4. Lapisan Degradasi Merah Gelap di sisi kanan bawah untuk kedalaman visual
    final darkRedPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFD6001C),
          Color(0xFF9B0012),
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(rect);

    final darkRedPath = Path()
      ..moveTo(size.width * 0.42, size.height)
      ..quadraticBezierTo(
        size.width * 0.74,
        size.height * 0.74,
        size.width,
        size.height * 0.28,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(darkRedPath, darkRedPaint);
  }

  @override
  bool shouldRepaint(covariant _BottomRibbonPainter oldDelegate) => false;
}

/// Logo Keranjang Belanja Cepat khas Toko Madura (keranjang kotak-kotak + 3 garis kecepatan kuning)
class _MaduraSpeedCartLogo extends StatelessWidget {
  final double width;
  final double height;
  final Color cartColor;
  final Color streakColor;

  const _MaduraSpeedCartLogo({
    this.width = 48,
    this.height = 38,
    this.cartColor = Colors.white,
    this.streakColor = AppColors.maduraYellowBright,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _MaduraSpeedCartPainter(
          cartColor: cartColor,
          streakColor: streakColor,
        ),
      ),
    );
  }
}

class _MaduraSpeedCartPainter extends CustomPainter {
  final Color cartColor;
  final Color streakColor;

  const _MaduraSpeedCartPainter({
    required this.cartColor,
    required this.streakColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. 3 Garis Kecepatan Kuning di sebelah kiri keranjang
    final streakPaint = Paint()
      ..color = streakColor
      ..strokeWidth = (h * 0.085).clamp(1.6, 3.2)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.04, h * 0.29),
      Offset(w * 0.25, h * 0.29),
      streakPaint,
    );
    canvas.drawLine(
      Offset(w * 0.0, h * 0.43),
      Offset(w * 0.28, h * 0.43),
      streakPaint,
    );
    canvas.drawLine(
      Offset(w * 0.10, h * 0.57),
      Offset(w * 0.31, h * 0.57),
      streakPaint,
    );

    // 2. Keranjang Belanja Putih dengan jaring kotak-kotak
    final cartStroke = Paint()
      ..color = cartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.08).clamp(1.6, 3.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final gridStroke = Paint()
      ..color = cartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (h * 0.055).clamp(1.1, 2.2)
      ..strokeCap = StrokeCap.round;

    // Gagang + Rangka Utama Keranjang
    final framePath = Path()
      ..moveTo(w * 0.21, h * 0.14)
      ..lineTo(w * 0.33, h * 0.14)
      ..lineTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.84, h * 0.62)
      ..lineTo(w * 0.94, h * 0.26)
      ..lineTo(w * 0.36, h * 0.26);
    canvas.drawPath(framePath, cartStroke);

    // Rangka bawah tempat roda
    final chassisPath = Path()
      ..moveTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.40, h * 0.73)
      ..lineTo(w * 0.85, h * 0.73);
    canvas.drawPath(chassisPath, cartStroke);

    // Garis horizontal jaring keranjang (2 baris agar jadi kotak-kotak rapi)
    canvas.drawLine(
      Offset(w * 0.385, h * 0.38),
      Offset(w * 0.905, h * 0.38),
      gridStroke,
    );
    canvas.drawLine(
      Offset(w * 0.415, h * 0.50),
      Offset(w * 0.875, h * 0.50),
      gridStroke,
    );

    // Garis vertikal jaring keranjang (3 sekat)
    canvas.drawLine(
      Offset(w * 0.50, h * 0.26),
      Offset(w * 0.54, h * 0.62),
      gridStroke,
    );
    canvas.drawLine(
      Offset(w * 0.65, h * 0.26),
      Offset(w * 0.66, h * 0.62),
      gridStroke,
    );
    canvas.drawLine(
      Offset(w * 0.80, h * 0.26),
      Offset(w * 0.76, h * 0.62),
      gridStroke,
    );

    // 2 Roda Keranjang
    final wheelRadius = (h * 0.085).clamp(1.8, 3.6);
    final wheelPaint = Paint()
      ..color = cartColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.48, h * 0.86), wheelRadius, wheelPaint);
    canvas.drawCircle(Offset(w * 0.79, h * 0.86), wheelRadius, wheelPaint);
  }

  @override
  bool shouldRepaint(covariant _MaduraSpeedCartPainter oldDelegate) =>
      oldDelegate.cartColor != cartColor || oldDelegate.streakColor != streakColor;
}

/// Garis lengkung kuning ("sles kuning") tepat di bawah tulisan MADURA
class _YellowSwooshUnderlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFEA00),
          Color(0xFFFFD000),
          Color(0xFFFFB300),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.45, 0, size.width, size.height * 0.35)
      ..quadraticBezierTo(size.width * 0.48, size.height * 0.55, 0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _YellowSwooshUnderlinePainter oldDelegate) => false;
}
