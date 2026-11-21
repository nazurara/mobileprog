import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/keranjang_data.dart' show Alamat;
import 'auth_service.dart';
import 'serialisasi.dart';

// =====================================================================
//  PROFIL SERVICE
//  Data profil per akun di Firestore:
//    users/{uid} -> telepon, alamat (daftar), alamatUtama (nomor urut),
//                   peran ("pembeli" | "penjual" | "admin"), umkmId
//  peran & umkmId HANYA diatur admin (lewat Firebase Console / panel
//  admin nanti). Aturan Firestore mencegah pengguna mengubahnya sendiri.
//  Nama disimpan di Firebase Auth (lihat AuthService.ubahNama).
//  Tamu tidak punya data tersimpan.
// =====================================================================

class ProfilService extends ChangeNotifier {
  ProfilService._() {
    AuthService.instance.addListener(_authBerubah);
    _authBerubah();
  }

  static final ProfilService instance = ProfilService._();

  String? _uid;
  bool _memuat = false;
  String _telepon = '';
  List<Alamat> _alamat = [];
  int _utama = 0;
  String _peran = 'pembeli';
  String? _umkmId;

  /// Pesan galat saat memuat data (null kalau aman).
  String? galat;

  bool get memuat => _memuat;
  String get telepon => _telepon;
  List<Alamat> get alamat => List.unmodifiable(_alamat);
  int get indexUtama => _utama;
  int get jumlahAlamat => _alamat.length;
  Alamat? get alamatUtama => _alamat.isEmpty ? null : _alamat[_utama];

  /// "pembeli", "penjual", atau "admin".
  String get peran => _peran;
  bool get adalahAdmin => _peran == 'admin';
  bool get adalahPenjual => _peran == 'penjual';

  /// UMKM yang dikelola akun ini (khusus penjual).
  String? get umkmId => _umkmId;

  DocumentReference<Map<String, dynamic>> _dok(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  // ----- Ikuti status login -----

  void _authBerubah() {
    final uid = AuthService.instance.uid;
    if (uid == _uid) return;
    _uid = uid;
    _telepon = '';
    _alamat = [];
    _utama = 0;
    _peran = 'pembeli';
    _umkmId = null;
    galat = null;
    _memuat = false;
    notifyListeners();
    if (uid != null) _muat(uid);
  }

  Future<void> muatUlang() async {
    final uid = _uid;
    if (uid != null) await _muat(uid);
  }

  Future<void> _muat(String uid) async {
    _memuat = true;
    galat = null;
    notifyListeners();
    try {
      final d = (await _dok(uid).get()).data();
      if (_uid != uid) return; // akun sudah berganti
      if (d != null) {
        _telepon = '${d['telepon'] ?? ''}';
        _alamat = daftarMap(d['alamat']).map(alamatDariMap).toList();
        final u = d['alamatUtama'];
        _utama = (u is int && u >= 0 && u < _alamat.length) ? u : 0;
        final p = '${d['peran'] ?? 'pembeli'}';
        _peran = const ['pembeli', 'penjual', 'admin'].contains(p)
            ? p
            : 'pembeli';
        final id = '${d['umkmId'] ?? ''}';
        _umkmId = id.isEmpty ? null : id;
      }
      // Catat nama & email supaya admin bisa menemukan akun ini
      // di halaman Kelola akun.
      final auth = AuthService.instance;
      _dok(uid)
          .set({
            'nama': auth.namaTampil,
            'email': auth.user?.email ?? '',
            'terakhirMasuk': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .catchError((Object e) => debugPrint('profil: $e'));
    } catch (_) {
      if (_uid == uid) galat = 'Gagal memuat data profil.';
    }
    if (_uid == uid) {
      _memuat = false;
      notifyListeners();
    }
  }

  // ----- Simpan -----

  Future<void> _simpan() async {
    final uid = _uid;
    if (uid == null) throw StateError('Belum masuk');
    await _dok(uid).set({
      'telepon': _telepon,
      'alamat': _alamat.map(alamatKeMap).toList(),
      'alamatUtama': _utama,
      'diperbarui': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Menjalankan perubahan, menyimpannya, dan membatalkannya kalau gagal.
  Future<void> _ubah(void Function() aksi) async {
    final tel = _telepon;
    final al = List<Alamat>.from(_alamat);
    final ut = _utama;
    aksi();
    try {
      await _simpan();
    } catch (_) {
      _telepon = tel;
      _alamat = al;
      _utama = ut;
      rethrow;
    }
    notifyListeners();
  }

  Future<void> simpanTelepon(String t) => _ubah(() => _telepon = t.trim());

  Future<void> tambahAlamat(Alamat a) => _ubah(() {
    _alamat.add(a);
    if (_alamat.length == 1) _utama = 0;
  });

  Future<void> ubahAlamat(int i, Alamat a) => _ubah(() => _alamat[i] = a);

  Future<void> hapusAlamat(int i) => _ubah(() {
    _alamat.removeAt(i);
    if (_alamat.isEmpty || i == _utama) {
      _utama = 0;
    } else if (i < _utama) {
      _utama--;
    }
  });

  Future<void> jadikanUtama(int i) => _ubah(() => _utama = i);

  /// Dipakai checkout: alamat yang diisi saat checkout ikut tersimpan
  /// (hanya untuk akun yang sudah login).
  Future<void> simpanDariCheckout(Alamat a) async {
    if (_uid == null) return;
    try {
      await (_alamat.isEmpty ? tambahAlamat(a) : ubahAlamat(_utama, a));
    } catch (_) {
      // Gagal menyimpan tidak boleh mengganggu proses checkout.
    }
  }
}
