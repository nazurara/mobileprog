import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

// =====================================================================
//  AUTH SERVICE
//  - Masuk / daftar dengan email + kata sandi (Firebase Auth)
//  - Ubah nama dan ganti kata sandi
//  - Mode tamu: tidak membuat akun, data tidak disimpan
// =====================================================================

class AuthService extends ChangeNotifier {
  AuthService._() {
    _user = FirebaseAuth.instance.currentUser;
    FirebaseAuth.instance.userChanges().listen((u) {
      _user = u;
      if (u != null) _tamu = false;
      notifyListeners();
    });
  }

  static final AuthService instance = AuthService._();

  User? _user;
  bool _tamu = false;

  User? get user => _user;

  /// ID unik akun (null kalau belum login).
  String? get uid => _user?.uid;

  /// Sudah punya akun dan sedang masuk.
  bool get sudahLogin => _user != null;

  /// Sedang memakai mode tamu.
  bool get tamu => _tamu && !sudahLogin;

  /// Boleh masuk ke area toko (login atau tamu).
  bool get punyaAkses => sudahLogin || _tamu;

  /// Nama untuk ditampilkan: nama akun, atau bagian depan email.
  String get namaTampil {
    final nama = _user?.displayName?.trim() ?? '';
    if (nama.isNotEmpty) return nama;
    final email = _user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'Pengguna';
  }

  void lanjutSebagaiTamu() {
    _tamu = true;
    notifyListeners();
  }

  Future<void> masuk(String email, String sandi) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: sandi,
    );
  }

  Future<void> daftar({
    required String nama,
    required String email,
    required String sandi,
  }) async {
    final hasil = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: sandi,
    );
    await hasil.user?.updateDisplayName(nama.trim());
    await hasil.user?.reload();
    _user = FirebaseAuth.instance.currentUser;
    notifyListeners();
  }

  /// Ubah nama tampilan akun.
  Future<void> ubahNama(String nama) async {
    final u = _user;
    if (u == null) return;
    await u.updateDisplayName(nama.trim());
    await u.reload();
    _user = FirebaseAuth.instance.currentUser;
    notifyListeners();
  }

  /// Ganti kata sandi. Kata sandi lama dicek dulu (verifikasi ulang).
  Future<void> gantiSandi({required String lama, required String baru}) async {
    final u = _user;
    final email = u?.email;
    if (u == null || email == null) return;
    final kredensial = EmailAuthProvider.credential(
      email: email,
      password: lama,
    );
    await u.reauthenticateWithCredential(kredensial);
    await u.updatePassword(baru);
  }

  Future<void> kirimResetSandi(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());

  Future<void> keluar() async {
    await FirebaseAuth.instance.signOut();
    _tamu = false;
    notifyListeners();
  }

  /// Pesan galat berbahasa Indonesia.
  static String pesanGalat(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah.';
      case 'requires-recent-login':
        return 'Sesi sudah terlalu lama. Keluar lalu masuk lagi, kemudian coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      default:
        return 'Gagal (${e.code}). Coba lagi.';
    }
  }
}
