import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

// =====================================================================
//  NOTIFIKASI (Fase C)
//  Tersimpan di users/{uid}/notifikasi/{id}.
//  Dibuat otomatis saat:
//   - pembeli membuat pesanan (untuk dirinya sendiri)
//   - penjual/admin mengubah status pesanan (dikemas, dikirim, sampai,
//     dibatalkan + refund)
//   - penjual membalas chat atau ulasan
// =====================================================================

enum JenisNotifikasi { pesanan, chat, ulasan, info }

class Notifikasi {
  final String id;
  final JenisNotifikasi jenis;
  final String judul;
  final String isi;
  final DateTime waktu;
  final bool dibaca;

  /// Id kiriman (koleksi "pesanan") untuk membuka Lacak pesanan.
  final String? pesananId;

  /// Id UMKM untuk membuka chat.
  final String? umkmId;

  const Notifikasi({
    this.id = '',
    required this.jenis,
    required this.judul,
    required this.isi,
    required this.waktu,
    this.dibaca = false,
    this.pesananId,
    this.umkmId,
  });

  IconData get ikon => switch (jenis) {
    JenisNotifikasi.pesanan => Icons.local_shipping_outlined,
    JenisNotifikasi.chat => Icons.chat_bubble_outline_rounded,
    JenisNotifikasi.ulasan => Icons.rate_review_outlined,
    JenisNotifikasi.info => Icons.campaign_outlined,
  };

  Map<String, dynamic> toMap() => {
    'jenis': jenis.name,
    'judul': judul,
    'isi': isi,
    'waktu': waktu.millisecondsSinceEpoch,
    'dibaca': dibaca,
    'pesananId': ?pesananId,
    'umkmId': ?umkmId,
  };

  static Notifikasi fromMap(String id, Map<String, dynamic> m) => Notifikasi(
    id: id,
    jenis: JenisNotifikasi.values.firstWhere(
      (j) => j.name == m['jenis'],
      orElse: () => JenisNotifikasi.info,
    ),
    judul: '${m['judul'] ?? ''}',
    isi: '${m['isi'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(
      (m['waktu'] as num?)?.toInt() ?? 0,
    ),
    dibaca: m['dibaca'] == true,
    pesananId: m['pesananId'] as String?,
    umkmId: m['umkmId'] as String?,
  );
}

class NotifikasiService {
  NotifikasiService._();

  static CollectionReference<Map<String, dynamic>> koleksi(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifikasi');

  /// Menambahkan notifikasi ke [batch] (ikut tersimpan bersama perubahan lain).
  static void tambahKeBatch(WriteBatch batch, String uid, Notifikasi n) {
    if (uid.isEmpty) return;
    batch.set(koleksi(uid).doc(), n.toMap());
  }

  /// Mengirim satu notifikasi. Gagal pun tidak mengganggu proses utama.
  static Future<void> kirim(String uid, Notifikasi n) async {
    if (uid.isEmpty) return;
    try {
      await koleksi(uid).add(n.toMap());
    } catch (e) {
      debugPrint('notifikasi: $e');
    }
  }
}

/// Notifikasi milik akun yang sedang masuk (real-time).
class NotifikasiModel extends ChangeNotifier {
  NotifikasiModel._();
  static final NotifikasiModel instance = NotifikasiModel._();

  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<Notifikasi> _daftar = [];
  bool _memuat = false;

  List<Notifikasi> get daftar => List.unmodifiable(_daftar);
  bool get memuat => _memuat;
  int get belumDibaca => _daftar.where((n) => !n.dibaca).length;

  /// Dipanggil saat akun berganti (lihat data_akun.dart).
  Future<void> ganti(String? uid) async {
    if (uid == _uid) return;
    _uid = uid;
    await _sub?.cancel();
    _sub = null;
    _daftar = [];
    _memuat = uid != null;
    notifyListeners();
    if (uid == null) return;

    _sub = NotifikasiService.koleksi(uid)
        .orderBy('waktu', descending: true)
        .limit(60)
        .snapshots()
        .listen(
          (s) {
            _daftar = s.docs
                .map((d) => Notifikasi.fromMap(d.id, d.data()))
                .toList();
            _memuat = false;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('notifikasi: $e');
            _memuat = false;
            notifyListeners();
          },
        );
  }

  Future<void> tandaiDibaca(Notifikasi n) async {
    final uid = AuthService.instance.uid;
    if (uid == null || n.dibaca) return;
    try {
      await NotifikasiService.koleksi(uid).doc(n.id).update({'dibaca': true});
    } catch (e) {
      debugPrint('notifikasi: $e');
    }
  }

  Future<void> tandaiSemua() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    final batch = FirebaseFirestore.instance.batch();
    var ada = false;
    for (final n in _daftar.where((n) => !n.dibaca)) {
      batch.update(NotifikasiService.koleksi(uid).doc(n.id), {'dibaca': true});
      ada = true;
    }
    if (ada) await batch.commit();
  }

  Future<void> hapus(Notifikasi n) async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    _daftar = _daftar.where((x) => x.id != n.id).toList();
    notifyListeners();
    try {
      await NotifikasiService.koleksi(uid).doc(n.id).delete();
    } catch (e) {
      debugPrint('notifikasi: $e');
    }
  }
}
