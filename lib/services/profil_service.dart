import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../pages/keranjang_page.dart' show Alamat;
import 'auth_service.dart';

// =====================================================================
//  PROFIL SERVICE
//  Menyimpan data profil per akun di Cloud Firestore:
//    users/{uid} -> telepon, alamat (daftar), alamatUtama (nomor urut)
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

  /// Pesan galat saat memuat data (null kalau aman).
  String? galat;

  bool get memuat => _memuat;
  String get telepon => _telepon;
  List<Alamat> get alamat => List.unmodifiable(_alamat);
  int get indexUtama => _utama;
  int get jumlahAlamat => _alamat.length;
  Alamat? get alamatUtama => _alamat.isEmpty ? null : _alamat[_utama];

  // ----- Ikuti status login -----

  void _authBerubah() {
    final uid = AuthService.instance.user?.uid;
    if (uid == _uid) return;
    _uid = uid;
    _telepon = '';
    _alamat = [];
    _utama = 0;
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
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (_uid != uid) return; // akun sudah berganti
      final d = snap.data();
      if (d != null) {
        _telepon = '${d['telepon'] ?? ''}';
        final daftar = (d['alamat'] as List?) ?? const [];
        _alamat = daftar
            .whereType<Map>()
            .map((m) => _dariMap(Map<String, dynamic>.from(m)))
            .toList();
        final u = d['alamatUtama'];
        _utama = (u is int && u >= 0 && u < _alamat.length) ? u : 0;
      }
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
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'telepon': _telepon,
      'alamat': _alamat.map(_keMap).toList(),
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

  /// Dipakai halaman checkout: alamat yang diisi saat checkout ikut tersimpan
  /// (hanya untuk akun yang sudah login).
  Future<void> simpanDariCheckout(Alamat a) async {
    if (_uid == null) return;
    try {
      if (_alamat.isEmpty) {
        await tambahAlamat(a);
      } else {
        await ubahAlamat(_utama, a);
      }
    } catch (_) {
      // Gagal menyimpan tidak boleh mengganggu proses checkout.
    }
  }

  // ----- Konversi Alamat <-> Map -----

  Map<String, dynamic> _keMap(Alamat a) => {
    'nama': a.nama,
    'telp': a.telp,
    'provinsi': a.provinsi,
    'kota': a.kota,
    'kecamatan': a.kecamatan,
    'kodePos': a.kodePos,
    'jalan': a.jalan,
    'detail': a.detail,
    'label': a.label,
  };

  Alamat _dariMap(Map<String, dynamic> m) {
    String s(String k) => '${m[k] ?? ''}';
    return Alamat(
      nama: s('nama'),
      telp: s('telp'),
      provinsi: s('provinsi'),
      kota: s('kota'),
      kecamatan: s('kecamatan'),
      kodePos: s('kodePos'),
      jalan: s('jalan'),
      detail: s('detail'),
      label: s('label').isEmpty ? 'Rumah' : s('label'),
    );
  }
}