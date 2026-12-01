import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../models/umkm.dart';
import '../services/auth_service.dart';
import 'dummy_data.dart' show produkById;
import 'umkm_data.dart' show produkUmkm;

// =====================================================================
//  CHAT PEMBELI <-> PENJUAL (UMKM)
//  Firestore:
//    chat/{uid}_{umkmId}            -> ringkasan percakapan
//        uid, umkmId, namaPembeli, pesanTerakhir, waktu,
//        belumDibacaPembeli, belumDibacaPenjual, adaBalasan
//    chat/{uid}_{umkmId}/pesan/{id} -> dari ("pembeli"|"penjual"),
//        teks, waktu, otomatis, produkId
//  Balasan otomatis:
//   - pertanyaan yang cocok dengan Umkm.tanyaJawab (tombol pertanyaan
//     cepat, atau ketikan yang memuat kata kuncinya) langsung dijawab;
//   - pesan pertama yang tidak cocok dibalas sapaan Umkm.pesanOtomatis.
//  Balasan asli penjual nanti dikirim dari panel penjual.
//  Tamu: percakapan hanya disimpan selama aplikasi terbuka.
// =====================================================================

class PesanChat {
  final String dari; // "pembeli" | "penjual"
  final String teks;
  final DateTime waktu;
  final bool otomatis;
  final int? produkId;

  /// "teks" (biasa) atau kartu pesanan:
  /// "dibuat" | "dikemas" | "dikirim" | "selesai" | "batal".
  final String jenis;

  /// Judul kartu info, mis. "Pesanan WM-1234 dibatalkan".
  final String judul;

  /// Data kartu pesanan (kosong untuk pesan biasa / kartu lama).
  final String pesananId;
  final List<BarangKartu> barang;
  final int total;

  const PesanChat({
    required this.dari,
    required this.teks,
    required this.waktu,
    this.otomatis = false,
    this.produkId,
    this.jenis = 'teks',
    this.judul = '',
    this.pesananId = '',
    this.barang = const [],
    this.total = 0,
  });

  bool get infoPesanan => jenis != 'teks';

  bool get dariSaya => dari == 'pembeli';

  factory PesanChat.fromMap(Map<String, dynamic> m) => PesanChat(
    dari: '${m['dari'] ?? 'pembeli'}',
    teks: '${m['teks'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(
      (m['waktu'] as num?)?.toInt() ?? 0,
    ),
    otomatis: m['otomatis'] == true,
    produkId: (m['produkId'] as num?)?.toInt(),
    jenis: '${m['jenis'] ?? 'teks'}',
    judul: '${m['judul'] ?? ''}',
    pesananId: '${m['pesananId'] ?? ''}',
    barang: [
      for (final b in (m['barang'] as List?) ?? const [])
        if (b is Map) BarangKartu.fromMap(b),
    ],
    total: (m['total'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'dari': dari,
    'teks': teks,
    'waktu': waktu.millisecondsSinceEpoch,
    'otomatis': otomatis,
    'produkId': produkId,
    if (jenis != 'teks') 'jenis': jenis,
    if (judul.isNotEmpty) 'judul': judul,
    if (pesananId.isNotEmpty) 'pesananId': pesananId,
    if (barang.isNotEmpty) 'barang': barang.map((b) => b.toMap()).toList(),
    if (total > 0) 'total': total,
  };
}

/// Ringkasan satu barang di kartu pesanan chat (disalin saat kartu dibuat,
/// supaya tetap tampil walau produknya diubah/dihapus).
class BarangKartu {
  final int produkId;
  final String nama;
  final String varian;
  final int jumlah;
  final String gambar;

  const BarangKartu({
    required this.produkId,
    required this.nama,
    required this.varian,
    required this.jumlah,
    this.gambar = '',
  });

  Map<String, dynamic> toMap() => {
    'produkId': produkId,
    'nama': nama,
    'varian': varian,
    'jumlah': jumlah,
    'gambar': gambar,
  };

  static BarangKartu fromMap(Map m) => BarangKartu(
    produkId: (m['produkId'] as num?)?.toInt() ?? 0,
    nama: '${m['nama'] ?? ''}',
    varian: '${m['varian'] ?? ''}',
    jumlah: (m['jumlah'] as num?)?.toInt() ?? 1,
    gambar: '${m['gambar'] ?? ''}',
  );
}

class RingkasanChat {
  final String umkmId;
  final String pesanTerakhir;
  final DateTime waktu;
  final int belumDibaca;
  final bool adaBalasan;

  const RingkasanChat({
    required this.umkmId,
    required this.pesanTerakhir,
    required this.waktu,
    this.belumDibaca = 0,
    this.adaBalasan = false,
  });

  factory RingkasanChat.fromMap(Map<String, dynamic> m) => RingkasanChat(
    umkmId: '${m['umkmId'] ?? ''}',
    pesanTerakhir: '${m['pesanTerakhir'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(
      (m['waktu'] as num?)?.toInt() ?? 0,
    ),
    belumDibaca: (m['belumDibacaPembeli'] as num?)?.toInt() ?? 0,
    adaBalasan: m['adaBalasan'] == true,
  );
}

/// Daftar percakapan milik akun yang sedang masuk.
class ChatModel extends ChangeNotifier {
  ChatModel._() {
    AuthService.instance.addListener(_akunBerubah);
    _akunBerubah();
  }
  static final ChatModel instance = ChatModel._();

  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  final Map<String, RingkasanChat> _ringkasan = {};

  /// Tamu: pesan disimpan di memori per UMKM.
  final Map<String, List<PesanChat>> _lokal = {};

  RingkasanChat? ringkasan(String umkmId) => _ringkasan[umkmId];
  int get totalBelumDibaca =>
      _ringkasan.values.fold(0, (s, r) => s + r.belumDibaca);

  static String idChat(String uid, String umkmId) => '${uid}_$umkmId';

  void _akunBerubah() {
    final uid = AuthService.instance.uid;
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    _ringkasan.clear();
    _lokal.clear();
    notifyListeners();
    if (uid == null) return;
    _sub = FirebaseFirestore.instance
        .collection('chat')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .listen((s) {
          _ringkasan.clear();
          for (final d in s.docs) {
            final r = RingkasanChat.fromMap(d.data());
            _ringkasan[r.umkmId] = r;
          }
          notifyListeners();
        }, onError: (Object e) => debugPrint('chat: $e'));
  }

  // ----- Dipakai Percakapan -----

  void _simpanLokal(String umkmId, PesanChat p) {
    final daftar = _lokal.putIfAbsent(umkmId, () => []);
    daftar.add(p);
    _ringkasan[umkmId] = RingkasanChat(
      umkmId: umkmId,
      pesanTerakhir: p.teks,
      waktu: p.waktu,
      adaBalasan: daftar.any((x) => !x.dariSaya),
    );
    notifyListeners();
  }
}

/// Satu percakapan (dipakai halaman chat).
class Percakapan extends ChangeNotifier {
  final Umkm umkm;
  final Product? produk;

  Percakapan({required this.umkm, this.produk}) {
    final uid = AuthService.instance.uid;
    if (uid == null) {
      ChatModel.instance.addListener(notifyListeners);
      return;
    }
    _dok = FirebaseFirestore.instance
        .collection('chat')
        .doc(ChatModel.idChat(uid, umkm.id));
    _sub = _dok!.collection('pesan').orderBy('waktu').snapshots().listen((s) {
      _pesan = s.docs.map((d) => PesanChat.fromMap(d.data())).toList();
      notifyListeners();
    }, onError: (Object e) => debugPrint('pesan chat: $e'));
    _tandaiDibaca();
  }

  DocumentReference<Map<String, dynamic>>? _dok;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<PesanChat> _pesan = [];
  bool _dibuang = false;

  List<PesanChat> get pesan => _dok == null
      ? List.unmodifiable(ChatModel.instance._lokal[umkm.id] ?? const [])
      : List.unmodifiable(_pesan);

  /// true saat "penjual sedang mengetik" (balasan otomatis).
  bool get mengetik => _mengetik > 0;
  int _mengetik = 0;

  /// Penanda di memori supaya sapaan tidak terkirim dua kali walau
  /// pembeli mengetuk beberapa pertanyaan dengan cepat.
  bool _sudahDisapa = false;

  bool get _pernahDibalasOtomatis =>
      _sudahDisapa ||
      pesan.any((p) => p.otomatis) ||
      (ChatModel.instance.ringkasan(umkm.id)?.adaBalasan ?? false);

  /// Pertanyaan cepat yang belum ditanyakan di percakapan ini.
  List<String> get pertanyaanTersisa {
    final sudah = pesan
        .where((p) => p.dariSaya)
        .map((p) => p.teks.trim().toLowerCase())
        .toSet();
    return umkm.pertanyaanCepat
        .where((q) => !sudah.contains(q.trim().toLowerCase()))
        .toList();
  }

  Future<void> _tandaiDibaca() async {
    try {
      await _dok?.update({'belumDibacaPembeli': 0});
    } catch (_) {
      // dokumen belum ada (belum pernah chat) - abaikan
    }
  }

  Future<void> _tulis(PesanChat p, {required bool dariPembeli}) async {
    final dok = _dok;
    if (dok == null) {
      ChatModel.instance._simpanLokal(umkm.id, p);
      return;
    }
    final auth = AuthService.instance;
    // Ringkasan dulu (supaya aturan keamanan bisa membaca pemiliknya).
    await dok.set({
      'uid': auth.uid,
      'umkmId': umkm.id,
      'namaPembeli': auth.namaTampil,
      'pesanTerakhir': p.teks,
      'waktu': p.waktu.millisecondsSinceEpoch,
      if (dariPembeli) 'belumDibacaPenjual': FieldValue.increment(1),
      if (!dariPembeli) 'adaBalasan': true,
    }, SetOptions(merge: true));
    await dok.collection('pesan').add(p.toMap());
  }

  /// Kirim pesan pembeli, lalu balas otomatis kalau:
  ///  - pesannya cocok dengan salah satu tanya-jawab UMKM, atau
  ///  - ini pesan pertama (sapaan selamat datang).
  Future<void> kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty) return;

    final tj = umkm.cariJawaban(t);
    final perluSapa = !_pernahDibalasOtomatis;
    String? balasan;
    if (tj != null) {
      final isi = _isiJawaban(tj.jawab);
      balasan = perluSapa ? 'Salamaik datang, sanak! 👋\n\n$isi' : isi;
    } else if (perluSapa) {
      balasan = _teksSapaan();
    }
    if (balasan != null) _sudahDisapa = true;

    await _tulis(
      PesanChat(
        dari: 'pembeli',
        teks: t,
        waktu: DateTime.now(),
        produkId: produk?.id,
      ),
      dariPembeli: true,
    );
    if (balasan == null) return;

    // "Sedang mengetik..." sebentar, sebanding panjang jawaban.
    _mengetik++;
    notifyListeners();
    final jeda = 700 + (balasan.length * 6).clamp(0, 1300);
    await Future.delayed(Duration(milliseconds: jeda));
    _mengetik--;
    try {
      await _tulis(
        PesanChat(
          dari: 'penjual',
          teks: balasan,
          waktu: DateTime.now(),
          otomatis: true,
        ),
        dariPembeli: false,
      );
    } catch (e) {
      debugPrint('balasan otomatis: $e');
    }
    notifyListeners();
  }

  /// Info stok terbaru: produk yang ditanyakan, atau semua produk UMKM.
  String _teksStok() {
    final p = produk == null ? null : produkById(produk!.id);
    if (p != null && p.umkmId == umkm.id) {
      final varian = p.varian.isNotEmpty ? ' ${p.varian.first.label}' : '';
      return p.habis
          ? '${p.nama} sedang habis, tapi segera kami buat lagi.'
          : '${p.nama}$varian masih tersedia, stok ${p.stok} ${p.satuanStok}.';
    }
    final daftar = produkUmkm(umkm.id);
    if (daftar.isEmpty) return 'Stok sedang kami perbarui, sanak.';
    return 'Stok saat ini:\n${daftar.map((x) => x.habis ? '• ${x.nama}: habis' : '• ${x.nama}: ${x.stok} ${x.satuanStok}').join('\n')}';
  }

  String _isiJawaban(String jawab) => jawab.replaceAll('{stok}', _teksStok());

  String _teksSapaan() {
    if (produk == null) return umkm.pesanOtomatis;
    return 'Salamaik datang, sanak! 👋\n\n${_teksStok()}\n\n'
        'Tinggalkan pertanyaan di sini, ya. ${umkm.nama} akan membalas '
        'saat kembali.';
  }

  @override
  void dispose() {
    _dibuang = true;
    _sub?.cancel();
    ChatModel.instance.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_dibuang) super.notifyListeners();
  }
}

/// Mengirim kartu info ke chat pembeli <-> UMKM tanpa membuka halaman chat.
/// Dipakai saat pesanan dibatalkan (oleh pembeli, penjual, atau admin).
class ChatInfoService {
  ChatInfoService._();

  static Future<void> kirim({
    required String uidPembeli,
    required String namaPembeli,
    required String umkmId,
    required bool olehPembeli,
    required String jenis,
    required String judul,
    required String isi,
    String pesananId = '',
    List<BarangKartu> barang = const [],
    int total = 0,
  }) async {
    final dok = FirebaseFirestore.instance
        .collection('chat')
        .doc('${uidPembeli}_$umkmId');
    final p = PesanChat(
      dari: olehPembeli ? 'pembeli' : 'penjual',
      teks: isi,
      waktu: DateTime.now(),
      otomatis: true,
      jenis: jenis,
      judul: judul,
      pesananId: pesananId,
      barang: barang,
      total: total,
    );
    await dok.set({
      'uid': uidPembeli,
      'umkmId': umkmId,
      if (namaPembeli.isNotEmpty) 'namaPembeli': namaPembeli,
      'pesanTerakhir': judul,
      'waktu': p.waktu.millisecondsSinceEpoch,
      if (olehPembeli) 'belumDibacaPenjual': FieldValue.increment(1),
      if (!olehPembeli) 'belumDibacaPembeli': FieldValue.increment(1),
      if (!olehPembeli) 'adaBalasan': true,
    }, SetOptions(merge: true));
    await dok.collection('pesan').add(p.toMap());
  }
}
