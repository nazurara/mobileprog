import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/chat_data.dart';
import '../data/notifikasi_data.dart';
import '../data/pesanan_data.dart';
import '../data/umkm_data.dart' show umkmById;

// =====================================================================
//  DATA UNTUK PANEL PENJUAL & ADMIN
//   - PanelPesanan : pesanan satu UMKM (penjual) atau semua (admin)
//   - PanelChat    : daftar chat yang masuk ke satu UMKM
//   - DaftarAkun   : semua akun (khusus admin)
//  Dibuat saat panel dibuka dan dihentikan (dispose) saat ditutup.
// =====================================================================

class PanelPesanan extends ChangeNotifier {
  /// null = semua UMKM (admin).
  final String? umkmId;

  PanelPesanan(this.umkmId) {
    final q = umkmId == null
        ? PesananService.koleksi
        : PesananService.koleksi.where('umkmId', isEqualTo: umkmId);
    _sub = q.snapshots().listen(
      (s) {
        _daftar =
            s.docs.map((d) => Pesanan.fromMap(d.id, d.data())).nonNulls.toList()
              ..sort((a, b) => b.waktu.compareTo(a.waktu));
        memuat = false;
        galat = null;
        notifyListeners();
        // Kembalikan stok pesanan yang dibatalkan setelah dikemas.
        for (final p in _daftar) {
          if (p.status == StatusPesanan.dibatalkan &&
              !p.stokKembali &&
              p.waktuStatus(StatusPesanan.dikemas) != null &&
              _sedangDiurus.add(p.id)) {
            PesananService.kembalikanStok(p)
                .catchError((Object e) => debugPrint('stok kembali: $e'));
          }
        }
      },
      onError: (Object e) {
        debugPrint('panel pesanan: $e');
        memuat = false;
        galat = 'Pesanan belum bisa dimuat. Periksa Firestore Rules dan peran akun.';
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _sub;
  List<Pesanan> _daftar = [];
  final Set<String> _sedangDiurus = {};
  bool memuat = true;
  String? galat;

  List<Pesanan> get daftar => List.unmodifiable(_daftar);

  int hitung(StatusPesanan s) => _daftar.where((p) => p.status == s).length;

  /// Pendapatan (total pesanan yang tidak menunggu/dibatalkan).
  /// Pemasukan, sama dengan aturan Laporan: non-COD dihitung setelah
  /// penjual mengonfirmasi (dikemas/dikirim/selesai), COD saat selesai.
  /// [toko] = true: pendapatan toko (penjualan + ongkir - voucher, tanpa
  /// biaya layanan aplikasi). false: total dibayar pembeli (admin).
  int pendapatan({DateTime? sejak, bool toko = false}) => _daftar
      .where(
        (p) =>
            (p.cod
                ? p.status == StatusPesanan.selesai
                : p.status == StatusPesanan.dikemas ||
                      p.status == StatusPesanan.dikirim ||
                      p.status == StatusPesanan.selesai) &&
            (sejak == null || !p.waktu.isBefore(sejak)),
      )
      .fold(
        0,
        (s, p) => s + (toko ? p.subtotal + p.ongkir - p.diskon : p.total),
      );

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Ringkasan satu percakapan dari sisi penjual.
class ChatMasuk {
  final String id;
  final String uid;
  final String umkmId;
  final String namaPembeli;
  final String pesanTerakhir;
  final DateTime waktu;
  final int belumDibaca;

  const ChatMasuk({
    required this.id,
    required this.uid,
    required this.umkmId,
    required this.namaPembeli,
    required this.pesanTerakhir,
    required this.waktu,
    required this.belumDibaca,
  });

  factory ChatMasuk.fromMap(String id, Map<String, dynamic> m) => ChatMasuk(
    id: id,
    uid: '${m['uid'] ?? ''}',
    umkmId: '${m['umkmId'] ?? ''}',
    namaPembeli: '${m['namaPembeli'] ?? 'Pembeli'}',
    pesanTerakhir: '${m['pesanTerakhir'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(
      (m['waktu'] as num?)?.toInt() ?? 0,
    ),
    belumDibaca: (m['belumDibacaPenjual'] as num?)?.toInt() ?? 0,
  );
}

class PanelChat extends ChangeNotifier {
  final String umkmId;

  PanelChat(this.umkmId) {
    _sub = FirebaseFirestore.instance
        .collection('chat')
        .where('umkmId', isEqualTo: umkmId)
        .snapshots()
        .listen((s) {
          _daftar =
              s.docs.map((d) => ChatMasuk.fromMap(d.id, d.data())).toList()
                ..sort((a, b) => b.waktu.compareTo(a.waktu));
          notifyListeners();
        }, onError: (Object e) => debugPrint('panel chat: $e'));
  }

  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _sub;
  List<ChatMasuk> _daftar = [];

  List<ChatMasuk> get daftar => List.unmodifiable(_daftar);
  int get totalBelumDibaca => _daftar.fold(0, (s, c) => s + c.belumDibaca);

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Percakapan dari sisi penjual: pesan penjual tampil di kanan.
class PercakapanToko extends ChangeNotifier {
  final ChatMasuk chat;

  PercakapanToko(this.chat) {
    _dok = FirebaseFirestore.instance.collection('chat').doc(chat.id);
    _sub = _dok.collection('pesan').orderBy('waktu').snapshots().listen((s) {
      _pesan = s.docs.map((d) => PesanChat.fromMap(d.data())).toList();
      notifyListeners();
    }, onError: (Object e) => debugPrint('percakapan toko: $e'));
    _dok
        .get()
        .then((d) {
          ada = d.exists;
          notifyListeners();
          if (d.exists) {
            _dok.update({'belumDibacaPenjual': 0}).catchError((Object _) {});
          }
        })
        .catchError((Object _) {
          ada = false;
          notifyListeners();
        });
  }

  /// null = sedang dicek. false = pembeli belum pernah memulai chat
  /// (penjual baru bisa membalas setelah pembeli menyapa lebih dulu).
  bool? ada;

  late final DocumentReference<Map<String, dynamic>> _dok;
  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _sub;
  List<PesanChat> _pesan = [];

  List<PesanChat> get pesan => List.unmodifiable(_pesan);

  Future<void> kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty) return;
    final p = PesanChat(dari: 'penjual', teks: t, waktu: DateTime.now());
    // Kabari pembeli sekali per rangkaian balasan (bukan tiap pesan).
    final balasanPertama = _pesan.isEmpty || _pesan.last.dari != 'penjual';
    await _dok.update({
      'pesanTerakhir': t,
      'waktu': p.waktu.millisecondsSinceEpoch,
      'belumDibacaPembeli': FieldValue.increment(1),
      'belumDibacaPenjual': 0,
      'adaBalasan': true,
    });
    await _dok.collection('pesan').add(p.toMap());
    if (balasanPertama) {
      await NotifikasiService.kirim(
        chat.uid,
        Notifikasi(
          jenis: JenisNotifikasi.chat,
          judul: 'Balasan dari ${umkmById(chat.umkmId).nama}',
          isi: t.length > 90 ? '${t.substring(0, 90)}…' : t,
          waktu: p.waktu,
          umkmId: chat.umkmId,
        ),
      );
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Satu akun di halaman Kelola akun.
class InfoAkun {
  final String uid;
  final String nama;
  final String email;
  final String peran;
  final String umkmId;

  const InfoAkun({
    required this.uid,
    required this.nama,
    required this.email,
    required this.peran,
    required this.umkmId,
  });

  factory InfoAkun.fromMap(String uid, Map<String, dynamic> m) => InfoAkun(
    uid: uid,
    nama: '${m['nama'] ?? ''}',
    email: '${m['email'] ?? ''}',
    peran: '${m['peran'] ?? 'pembeli'}',
    umkmId: '${m['umkmId'] ?? ''}',
  );
}

class DaftarAkun extends ChangeNotifier {
  DaftarAkun() {
    _sub = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen(
          (s) {
            _daftar =
                s.docs.map((d) => InfoAkun.fromMap(d.id, d.data())).toList()
                  ..sort((a, b) {
                    const urut = {'admin': 0, 'penjual': 1, 'pembeli': 2};
                    final c = (urut[a.peran] ?? 3).compareTo(
                      urut[b.peran] ?? 3,
                    );
                    return c != 0
                        ? c
                        : a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
                  });
            memuat = false;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('daftar akun: $e');
            memuat = false;
            notifyListeners();
          },
        );
  }

  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _sub;
  List<InfoAkun> _daftar = [];
  bool memuat = true;

  List<InfoAkun> get daftar => List.unmodifiable(_daftar);

  /// Mengatur peran akun. [umkmId] wajib untuk penjual.
  static Future<void> aturPeran(String uid, String peran, {String? umkmId}) {
    return FirebaseFirestore.instance.collection('users').doc(uid).set({
      'peran': peran,
      'umkmId': peran == 'penjual' ? (umkmId ?? '') : FieldValue.delete(),
    }, SetOptions(merge: true));
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
