import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  /// Stream status autentikasi aktif secara realtime dari Firebase Auth
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Pengguna yang sedang login saat ini di Firebase
  User? get currentUser => _auth.currentUser;

  /// Cek apakah pengguna sudah memiliki sesi login aktif di Firebase
  bool get isLoggedIn => _auth.currentUser != null;

  /// 1. LOGIN / MASUK DENGAN AKUN GOOGLE ASLI
  Future<UserCredential> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Alur Google Sign-In untuk Web via Popup Firebase
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        return await _auth.signInWithPopup(googleProvider);
      } else {
        // Alur Google Sign-In untuk Android / iOS
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw 'Pemilihan akun Google dibatalkan.';
        }

        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        return await _auth.signInWithCredential(credential);
      }
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    } catch (e) {
      rethrow;
    }
  }

  /// 2. LOGIN DENGAN EMAIL & PASSWORD (FirebaseAuth)
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      return await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    }
  }

  /// 3. DAFTAR AKUN BARU DENGAN EMAIL & PASSWORD (FirebaseAuth)
  Future<UserCredential> signUpWithEmail({
    required String nama,
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanNama = nama.trim();

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password.trim(),
      );

      final user = userCredential.user;
      if (user != null && cleanNama.isNotEmpty) {
        await user.updateDisplayName(cleanNama);
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    }
  }

  /// 4. RESET KATA SANDI / LUPA PASSWORD
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      await _auth.sendPasswordResetEmail(email: cleanEmail);
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    }
  }

  /// 5. LOGOUT / KELUAR DARI AKUN
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  /// Data profil pengguna langsung dari Firebase Auth
  Map<String, dynamic> getCurrentUserProfile() {
    final user = currentUser;
    if (user == null) {
      return {
        'uid': '',
        'nama': 'Kasir Cak Arip',
        'email': 'kasir@tokomadura.com',
        'fotoProfil': '',
        'role': 'karyawan',
      };
    }

    return {
      'uid': user.uid,
      'nama': user.displayName ?? (user.email?.split('@').first ?? 'Kasir'),
      'email': user.email ?? '',
      'fotoProfil': user.photoURL ?? '',
      'role': 'karyawan',
    };
  }

  /// Penanganan Pesan Error FirebaseAuth yang Ramah & Menampilkan Pesan Asli Firebase
  String handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun (${e.email ?? 'email ini'}) belum terdaftar di Firebase. Silakan daftar terlebih dahulu.';
      case 'wrong-password':
        return 'Kata sandi salah. Silakan coba lagi.';
      case 'invalid-credential':
        return 'Email atau kata sandi tidak cocok, atau akun belum terdaftar di Firebase.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar di Firebase. Silakan langsung login.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Minimal 6 karakter.';
      case 'user-disabled':
        return 'Akun Firebase ini telah dinonaktifkan.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Pastikan perangkat Anda terhubung ke internet.';
      case 'popup-closed-by-user':
        return 'Proses login dengan Google dibatalkan oleh pengguna.';
      case 'operation-not-allowed':
        return 'Metode login ini belum diaktifkan di Firebase Console (Authentication > Sign-in method).';
      case 'api-key-not-valid':
        return 'API Key Firebase tidak valid. Pastikan konfigurasi di firebase_options.dart sudah sesuai.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi Firebase (${e.code}).';
    }
  }
}
