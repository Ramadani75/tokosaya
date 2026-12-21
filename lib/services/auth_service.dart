import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase_options.dart';
import '../models/app_user.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  CollectionReference<Map<String, dynamic>> get _usersRef =>
      FirebaseFirestore.instance.collection('users');

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  String? _cachedUid;
  String? _cachedRole;

  /// Role tersimpan di memori untuk render instan tanpa layar loading tambahan
  String? get cachedRoleForCurrentUser {
    final uid = currentUser?.uid;
    if (uid != null && uid == _cachedUid) {
      return _cachedRole;
    }
    return null;
  }

  /// Stream status autentikasi aktif secara realtime dari Firebase Auth
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Pengguna yang sedang login saat ini di Firebase
  User? get currentUser => _auth.currentUser;

  /// Cek apakah pengguna sudah memiliki sesi login aktif di Firebase
  bool get isLoggedIn => _auth.currentUser != null;

  /// Pastikan dokumen role pengguna tersimpan di Firestore collection('users')
  /// dan kembalikan role ('owner' atau 'kasir').
  /// Akun pertama yang belum punya dokumen otomatis menjadi 'owner' agar toko selalu punya pemilik.
  Future<String> ensureAndGetUserRole({String? preferredRole}) async {
    final user = currentUser;
    if (user == null) return 'kasir';

    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'user_role_${user.uid}';
    final cachedLocal = prefs.getString(cacheKey);

    try {
      final docRef = _usersRef.doc(user.uid);
      final docSnap = await docRef.get().timeout(const Duration(seconds: 4));

      if (docSnap.exists && docSnap.data() != null) {
        final data = docSnap.data()!;
        final rawRole = (data['role'] ?? 'kasir').toString().toLowerCase().trim();
        final resolvedRole = rawRole == 'owner' ? 'owner' : 'kasir';

        // Sinkronkan nama/email di latar belakang tanpa menahan login
        if ((data['nama'] ?? '').toString().trim().isEmpty ||
            (data['email'] ?? '').toString().trim().isEmpty) {
          docRef.set({
            'nama': user.displayName ??
                (user.email?.split('@').first ?? 'Pengguna'),
            'email': user.email ?? '',
            'fotoProfil': user.photoURL ?? '',
            'updatedAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true)).catchError((_) {});
        }

        _cachedUid = user.uid;
        _cachedRole = resolvedRole;
        await prefs.setString(cacheKey, resolvedRole);
        return resolvedRole;
      }

      // Dokumen user belum ada: cek apakah sudah ada Owner di koleksi 'users'
      String assignedRole = preferredRole == 'owner' ? 'owner' : 'kasir';
      if (preferredRole == null) {
        final existingOwners = await _usersRef
            .where('role', isEqualTo: 'owner')
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 4));
        assignedRole = existingOwners.docs.isEmpty ? 'owner' : 'kasir';
      }

      final appUser = AppUser(
        uid: user.uid,
        nama: user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'Pengguna'),
        email: user.email ?? '',
        fotoProfil: user.photoURL ?? '',
        role: assignedRole,
        updatedAt: DateTime.now().toIso8601String(),
      );

      _cachedUid = user.uid;
      _cachedRole = assignedRole;
      await prefs.setString(cacheKey, assignedRole);
      // Simpan ke Firestore dengan timeout singkat agar tidak pernah nge-hang
      await docRef.set(appUser.toMap()).timeout(const Duration(seconds: 4));
      return assignedRole;
    } catch (e) {
      debugPrint('ensureAndGetUserRole notice: $e');
      final fallback = (cachedLocal == 'owner' || cachedLocal == 'kasir')
          ? cachedLocal!
          : (preferredRole == 'kasir' ? 'kasir' : 'owner');
      _cachedUid = user.uid;
      _cachedRole = fallback;
      return fallback;
    }
  }

  /// Stream real-time role pengguna aktif dari Firestore collection('users')
  Stream<String> streamCurrentUserRole() async* {
    final user = currentUser;
    if (user == null) {
      yield 'kasir';
      return;
    }

    // 1. Kirim role dari memori / cache lokal seketika (0-5ms) agar layar langsung terbuka
    String? immediateRole = cachedRoleForCurrentUser;
    if (immediateRole == null) {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('user_role_${user.uid}');
      if (cached == 'owner' || cached == 'kasir') {
        immediateRole = cached;
        _cachedUid = user.uid;
        _cachedRole = cached;
      }
    }

    if (immediateRole != null) {
      yield immediateRole;
      // Sinkronkan dokumen di background tanpa menahan UI
      ensureAndGetUserRole().catchError((_) => immediateRole!);
    } else {
      final resolved = await ensureAndGetUserRole();
      yield resolved;
    }

    // 2. Pantau perubahan role secara realtime dari Firestore
    yield* _usersRef.doc(user.uid).snapshots().asyncMap((snap) async {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'user_role_${user.uid}';
      if (snap.exists && snap.data() != null) {
        final rawRole = (snap.data()!['role'] ?? immediateRole ?? 'owner')
            .toString()
            .toLowerCase()
            .trim();
        final resolved = rawRole == 'owner' ? 'owner' : 'kasir';
        _cachedUid = user.uid;
        _cachedRole = resolved;
        await prefs.setString(cacheKey, resolved);
        return resolved;
      }
      return cachedRoleForCurrentUser ??
          prefs.getString(cacheKey) ??
          immediateRole ??
          'owner';
    });
  }

  /// Stream daftar semua akun pengguna (untuk halaman kelola Owner & Kasir)
  Stream<List<AppUser>> streamAllUsers() {
    return _usersRef.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => AppUser.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) {
        if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
        return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
      });
      return list;
    });
  }

  /// Ubah role pengguna (hanya dilakukan oleh Owner)
  Future<void> updateUserRole(String uid, String newRole) async {
    final normalized = newRole.toLowerCase().trim() == 'owner' ? 'owner' : 'kasir';
    await _usersRef.doc(uid).set({
      'role': normalized,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  /// Tambah akun Kasir / Owner baru oleh Owner tanpa membuat Owner logout
  Future<void> createUserWithRoleByOwner({
    required String nama,
    required String email,
    required String password,
    required String role,
  }) async {
    const helperAppName = 'OwnerUserCreator';
    FirebaseApp? helperApp;
    try {
      try {
        final oldApp = Firebase.app(helperAppName);
        await oldApp.delete();
      } catch (_) {}

      helperApp = await Firebase.initializeApp(
        name: helperAppName,
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final secondaryAuth = FirebaseAuth.instanceFor(app: helperApp);
      final cleanEmail = email.trim().toLowerCase();
      final cleanNama = nama.trim();
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password.trim(),
      );

      final newUser = cred.user;
      if (newUser != null) {
        if (cleanNama.isNotEmpty) {
          await newUser.updateDisplayName(cleanNama);
        }
        final appUser = AppUser(
          uid: newUser.uid,
          nama: cleanNama.isNotEmpty ? cleanNama : cleanEmail.split('@').first,
          email: cleanEmail,
          fotoProfil: '',
          role: role == 'owner' ? 'owner' : 'kasir',
          updatedAt: DateTime.now().toIso8601String(),
        );
        await _usersRef.doc(newUser.uid).set(appUser.toMap());
      }

      await secondaryAuth.signOut();
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    } finally {
      if (helperApp != null) {
        try {
          await helperApp.delete();
        } catch (_) {}
      }
    }
  }

  /// 1. LOGIN / MASUK DENGAN AKUN GOOGLE ASLI
  Future<UserCredential> signInWithGoogle({String? preferredRole}) async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        // Alur Google Sign-In untuk Web via Popup Firebase
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        cred = await _auth.signInWithPopup(googleProvider);
      } else {
        // Alur Google Sign-In untuk Android / iOS
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw 'Pemilihan akun Google dibatalkan.';
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        cred = await _auth.signInWithCredential(credential);
      }
      if (preferredRole != null) {
        await ensureAndGetUserRole(preferredRole: preferredRole)
            .timeout(const Duration(seconds: 3), onTimeout: () => preferredRole);
      } else {
        // Sinkronisasi role di background agar transisi setelah login instan
        ensureAndGetUserRole().catchError((_) => 'owner');
      }
      return cred;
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
      final cred = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password.trim(),
      );
      // Sinkronisasi role di background agar login langsung masuk tanpa jeda
      ensureAndGetUserRole().catchError((_) => 'owner');
      return cred;
    } on FirebaseAuthException catch (e) {
      throw handleAuthException(e);
    }
  }

  /// 3. DAFTAR AKUN BARU DENGAN EMAIL & PASSWORD (FirebaseAuth)
  Future<UserCredential> signUpWithEmail({
    required String nama,
    required String email,
    required String password,
    String role = 'kasir',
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

      await ensureAndGetUserRole(preferredRole: role);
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
    _cachedUid = null;
    _cachedRole = null;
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
        'role': 'kasir',
      };
    }

    return {
      'uid': user.uid,
      'nama': user.displayName ?? (user.email?.split('@').first ?? 'Kasir'),
      'email': user.email ?? '',
      'fotoProfil': user.photoURL ?? '',
      'role': 'kasir',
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
