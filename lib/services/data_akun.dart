import '../data/notifikasi_data.dart';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/favorit_data.dart';
import '../data/ulasan_data.dart';
import '../data/keranjang_data.dart';
import 'auth_service.dart';
import 'katalog_service.dart';

// =====================================================================
//  DATA PER AKUN
//  Keranjang, favorit, dan pesanan disimpan di Firestore:
//    users/{uid}/data/{keranjang | favorit | pesanan}
//  Saat akun berganti, data di memori dikosongkan lalu dimuat ulang,
//  jadi akun yang berbeda tidak pernah melihat data satu sama lain.
//  Tamu tidak menyimpan apa pun ke Firebase.
// =====================================================================

class AkunDb {
  AkunDb._();

  static final Map<String, Timer> _tunda = {};

  static DocumentReference<Map<String, dynamic>>? _dok(String nama) {
    final uid = AuthService.instance.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('data')
        .doc(nama);
  }

  static Future<Map<String, dynamic>?> baca(String nama) async {
    try {
      return (await _dok(nama)?.get())?.data();
    } catch (e) {
      debugPrint('AkunDb.baca($nama): $e');
      return null;
    }
  }

  /// Menyimpan dengan jeda singkat supaya perubahan beruntun jadi satu tulis.
  static void simpan(String nama, Map<String, dynamic> data) {
    final dok = _dok(nama);
    if (dok == null) return;
    _tunda[dok.path]?.cancel();
    _tunda[dok.path] = Timer(const Duration(milliseconds: 400), () {
      dok.set(data).catchError((e) => debugPrint('AkunDb.simpan: $e'));
    });
  }
}

/// Dipasang pada model (ChangeNotifier) yang isinya milik satu akun.
/// Setiap notifyListeners() otomatis menyimpan ke Firebase.
mixin DataAkun on ChangeNotifier {
  String get namaDok;
  Map<String, dynamic> keMap();
  void dariMap(Map<String, dynamic> d);
  void kosongkan();

  bool _memuat = false;
  int _versi = 0;

  /// Ada perubahan dari pengguna saat data masih dimuat
  /// (mis. langsung menambah ke keranjang setelah masuk).
  bool _tertunda = false;

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (_memuat) {
      _tertunda = true;
    } else {
      AkunDb.simpan(namaDok, keMap());
    }
  }

  /// Dipanggil saat akun berganti (uid null = keluar/tamu).
  Future<void> ganti(String? uid) async {
    final v = ++_versi;
    _memuat = true;
    kosongkan();
    notifyListeners();
    _tertunda = false;
    if (uid != null) {
      // Tunggu katalog Firestore dulu, supaya produk baru buatan penjual
      // di keranjang/pesanan tersimpan bisa dikenali.
      await KatalogService.instance.siap;
      final d = await AkunDb.baca(namaDok);
      final adaUbahan = _tertunda;
      if (v == _versi && d != null) {
        dariMap(d);
        notifyListeners();
      }
      if (v == _versi) {
        _memuat = false;
        // Simpan perubahan yang terjadi selagi memuat supaya tidak hilang.
        if (adaUbahan) notifyListeners();
      }
      return;
    }
    if (v == _versi) _memuat = false;
  }
}

/// Dipanggil sekali dari main(): memantau login dan mengganti data.
void pasangDataAkun() {
  String? terakhir;

  void cek() {
    final uid = AuthService.instance.uid;
    if (uid == terakhir) return;
    terakhir = uid;
    CartModel.instance.ganti(uid);
    FavoritModel.instance.ganti(uid);
    PesananModel.instance.ganti(uid);
    NotifikasiModel.instance.ganti(uid);
    UlasanModel.instance.gantiAkun();
    bersihkanAlamatSesi();
  }

  AuthService.instance.addListener(cek);
  cek();
}
