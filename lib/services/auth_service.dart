import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

// =====================================================================
//  AUTH SERVICE
//  - Masuk / daftar dengan email + kata sandi (Firebase Auth)
//  - Masuk dengan Google (jendela izin dari Google)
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

  /// Masuk / daftar dengan akun Google (gratis di paket Spark).
  /// Google menampilkan jendela izin (nama, email, foto profil).
  /// Hasil: true = berhasil, false = dibatalkan pengguna.
  Future<bool> masukGoogle() async {
    // Di HP Android: jendela pilih akun Google langsung di aplikasi
    // (tanpa membuka Chrome). Kalau gagal disiapkan, pakai cara lama.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        return await _masukGoogleAsli();
      } on GoogleSignInException catch (e) {
        const batal = {
          GoogleSignInExceptionCode.canceled,
          GoogleSignInExceptionCode.interrupted,
        };
        if (batal.contains(e.code)) return false;
        debugPrint('google_sign_in: ${e.code} ${e.description}');
        // lanjut ke cara lama di bawah
      }
    }

    final penyedia = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(penyedia);
      } else {
        await FirebaseAuth.instance.signInWithProvider(penyedia);
      }
      return true;
    } on FirebaseAuthException catch (e) {
      const batal = {
        'popup-closed-by-user',
        'cancelled-popup-request',
        'web-context-canceled',
        'web-context-cancelled',
        'canceled',
        'user-cancelled',
      };
      if (batal.contains(e.code)) return false;
      rethrow;
    }
  }

  bool _googleSiap = false;

  /// Masuk Google bawaan Android (Credential Manager), lalu ke Firebase.
  Future<bool> _masukGoogleAsli() async {
    final google = GoogleSignIn.instance;
    if (!_googleSiap) {
      // Client ID diambil otomatis dari android/app/google-services.json.
      await google.initialize();
      _googleSiap = true;
    }
    final akun = await google.authenticate();
    final idToken = akun.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'google-tanpa-token',
        message: 'Google tidak mengirim token. Coba lagi.',
      );
    }
    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    return true;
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
    // Kirim link verifikasi ke email (gratis). Gagal kirim tidak
    // membatalkan pendaftaran; bisa dikirim ulang dari Profil.
    try {
      await hasil.user?.sendEmailVerification();
    } catch (e) {
      debugPrint('kirim verifikasi: $e');
    }
    await hasil.user?.reload();
    _user = FirebaseAuth.instance.currentUser;
    notifyListeners();
  }

  /// Email akun sudah diverifikasi? (Akun Google otomatis terverifikasi.)
  bool get emailTerverifikasi => _user?.emailVerified ?? true;

  /// Kirim ulang link verifikasi email.
  Future<void> kirimVerifikasi() async {
    await _user?.sendEmailVerification();
  }

  /// Muat ulang status akun (setelah pengguna mengklik link di email).
  Future<bool> cekVerifikasi() async {
    await _user?.reload();
    _user = FirebaseAuth.instance.currentUser;
    notifyListeners();
    return emailTerverifikasi;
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
    // Supaya lain kali jendela pilih akun Google muncul lagi.
    if (_googleSiap) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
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
      case 'popup-blocked':
        return 'Jendela Google diblokir browser. Izinkan pop-up, lalu coba lagi.';
      case 'operation-not-allowed':
        return 'Masuk dengan Google belum diaktifkan di Firebase Console.';
      case 'unauthorized-domain':
        return 'Alamat web ini belum diizinkan di Firebase (Authorized domains).';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan cara lain. Masuk pakai email & kata sandi.';
      default:
        return 'Gagal (${e.code}). Coba lagi.';
    }
  }
}
