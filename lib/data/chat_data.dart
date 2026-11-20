import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../models/umkm.dart';
import '../services/auth_service.dart';

// =====================================================================
//  CHAT PEMBELI <-> PENJUAL (UMKM)
//  Firestore:
//    chat/{uid}_{umkmId}            -> ringkasan percakapan
//        uid, umkmId, namaPembeli, pesanTerakhir, waktu,
//        belumDibacaPembeli, belumDibacaPenjual, adaBalasan
//    chat/{uid}_{umkmId}/pesan/{id} -> dari ("pembeli"|"penjual"),
//        teks, waktu, otomatis, produkId
//  Pesan pertama dibalas otomatis (Umkm.pesanOtomatis). Balasan asli
//  penjual nanti dikirim dari panel penjual.
//  Tamu: percakapan hanya disimpan selama aplikasi terbuka.
// =====================================================================

class PesanChat {
  final String dari; // "pembeli" | "penjual"
  final String teks;
  final DateTime waktu;
  final bool otomatis;
  final int? produkId;

  const PesanChat({
    required this.dari,
    required this.teks,
    required this.waktu,
    this.otomatis = false,
    this.produkId,
  });

  bool get dariSaya => dari == 'pembeli';

  factory PesanChat.fromMap(Map<String, dynamic> m) => PesanChat(
    dari: '${m['dari'] ?? 'pembeli'}',
    teks: '${m['teks'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(
      (m['waktu'] as num?)?.toInt() ?? 0,
    ),
    otomatis: m['otomatis'] == true,
    produkId: (m['produkId'] as num?)?.toInt(),
  );

  Map<String, dynamic> toMap() => {
    'dari': dari,
    'teks': teks,
    'waktu': waktu.millisecondsSinceEpoch,
    'otomatis': otomatis,
    'produkId': produkId,
  };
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
  bool _mengetik = false;
  bool _dibuang = false;

  List<PesanChat> get pesan => _dok == null
      ? List.unmodifiable(ChatModel.instance._lokal[umkm.id] ?? const [])
      : List.unmodifiable(_pesan);

  /// true saat "penjual sedang mengetik" (balasan otomatis).
  bool get mengetik => _mengetik;

  bool get _sudahDibalas => pesan.any((p) => !p.dariSaya);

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

  Future<void> kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty) return;
    final perluBalasan = !_sudahDibalas;
    try {
      await _tulis(
        PesanChat(
          dari: 'pembeli',
          teks: t,
          waktu: DateTime.now(),
          produkId: produk?.id,
        ),
        dariPembeli: true,
      );
    } catch (e) {
      debugPrint('kirim chat: $e');
      rethrow;
    }

    if (!perluBalasan) return;
    _mengetik = true;
    if (!_dibuang) notifyListeners();
    await Future.delayed(const Duration(milliseconds: 1300));
    _mengetik = false;
    try {
      await _tulis(
        PesanChat(
          dari: 'penjual',
          teks: _teksOtomatis(),
          waktu: DateTime.now(),
          otomatis: true,
        ),
        dariPembeli: false,
      );
    } catch (e) {
      debugPrint('balasan otomatis: $e');
    }
    if (!_dibuang) notifyListeners();
  }

  String _teksOtomatis() {
    final p = produk;
    if (p == null) return umkm.pesanOtomatis;
    final varian = p.varian.isNotEmpty ? ' ${p.varian.first.label}' : '';
    final stok = p.habis
        ? '${p.nama} sedang habis, tapi segera kami buat lagi.'
        : '${p.nama}$varian masih tersedia, stok ${p.stok} ${p.satuanStok}.';
    return 'Salamaik datang, sanak! 👋\n\n$stok\n\n'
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
