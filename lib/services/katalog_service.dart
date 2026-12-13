import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/dummy_data.dart' show daftarProdukAwal;
import '../data/umkm_data.dart' show daftarUmkmAwal;
import '../models/product.dart';
import '../models/umkm.dart';
import 'pesan_global.dart';
import 'profil_service.dart';

// =====================================================================
//  KATALOG SERVICE
//  Sumber data produk & UMKM untuk seluruh aplikasi.
//
//  Firestore:
//    umkm/{umkmId}      -> nama, kota, kategori, deskripsi, ...
//    produk/{produkId}  -> umkmId, nama, varian, stok, gambar, ...
//
//  Cara kerja:
//   1. Aplikasi langsung tampil memakai DATA AWAL (dummy_data.dart &
//      umkm_data.dart), jadi tidak ada layar kosong.
//   2. Begitu data Firestore datang, tampilan otomatis berganti ke data
//      Firestore, dan ikut berubah setiap ada perubahan (real-time).
//   3. Kalau koleksi "produk" masih kosong DAN yang masuk adalah admin
//      (users/{uid}.peran == "admin"), data awal diunggah sekali.
// =====================================================================

class KatalogService extends ChangeNotifier {
  KatalogService._();
  static final KatalogService instance = KatalogService._();

  List<Umkm> _umkm = _urutUmkm(daftarUmkmAwal);
  List<Product> _produk = _urutProduk(daftarProdukAwal);

  bool _dariServer = false;
  bool? _produkServerKosong;
  bool _mengunggah = false;
  bool _sudahUnggah = false;
  String? galat;

  final Completer<void> _siap = Completer<void>();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subUmkm;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subProduk;

  // ----- Untuk dibaca halaman -----

  /// UMKM yang aktif, sudah urut.
  List<Umkm> get umkm => _umkm.where((u) => u.aktif).toList();

  /// Produk yang aktif, sudah urut.
  List<Product> get produk => _produk.where((p) => p.aktif).toList();

  /// Termasuk yang nonaktif (untuk keranjang & pesanan lama).
  List<Umkm> get semuaUmkm => List.unmodifiable(_umkm);
  List<Product> get semuaProduk => List.unmodifiable(_produk);

  /// true = data sudah dari Firestore (bukan data awal).
  bool get dariServer => _dariServer;

  /// Selesai saat data pertama dari Firestore datang (paling lama 5 detik).
  Future<void> get siap => _siap.future;

  /// true = data pertama sudah datang (atau sudah lewat 5 detik).
  /// Sebelum itu Beranda menampilkan kerangka (skeleton).
  bool get sudahSiap => _siap.isCompleted;

  // ----- Mulai mendengarkan Firestore -----

  /// Dipanggil sekali dari main() setelah Firebase siap.
  void mulai() {
    if (_subProduk != null) return;
    final db = FirebaseFirestore.instance;

    _subUmkm = db.collection('umkm').snapshots().listen((s) {
      if (s.docs.isEmpty) return;
      _umkm = _urutUmkm(
        s.docs.map((d) => _lengkapi(Umkm.fromMap(d.id, d.data()))),
      );
      notifyListeners();
    }, onError: (Object e) => debugPrint('katalog umkm: $e'));

    _subProduk = db
        .collection('produk')
        .snapshots()
        .listen(
          (s) {
            // Data dari cache lokal belum tentu lengkap: jangan disimpulkan kosong.
            if (!s.metadata.isFromCache) _produkServerKosong = s.docs.isEmpty;
            if (s.docs.isNotEmpty) {
              _produk = _urutProduk(
                s.docs.map((d) => Product.fromMap(d.id, d.data())),
              );
              _dariServer = true;
              galat = null;
              notifyListeners();
            }
            _tandaiSiap();
            _cekUnggah();
          },
          onError: (Object e) {
            debugPrint('katalog produk: $e');
            galat = 'Katalog belum bisa dimuat dari server. Memakai data awal.';
            _tandaiSiap();
            notifyListeners();
          },
        );

    // Jangan membuat aplikasi menunggu terlalu lama kalau koneksi lambat.
    Future.delayed(const Duration(seconds: 5), _tandaiSiap);
    ProfilService.instance.addListener(_cekUnggah);
  }

  /// Data UMKM di Firestore yang diunggah sebelum ada fitur tanya-jawab
  /// dan lokasi toko: kolom yang kosong diisi dari data awal.
  Umkm _lengkapi(Umkm u) {
    for (final a in daftarUmkmAwal) {
      if (a.id == u.id) return u.lengkapiDari(a);
    }
    return u;
  }

  void _tandaiSiap() {
    if (_siap.isCompleted) return;
    _siap.complete();
    notifyListeners();
  }

  // ----- Unggah data awal (sekali, oleh admin) -----

  void _cekUnggah() {
    _cekVarian();
    if (_mengunggah || _sudahUnggah) return;
    if (_produkServerKosong != true) return;
    if (!ProfilService.instance.adalahAdmin) return;
    _sudahUnggah = true;
    unggahDataAwal();
  }

  // ----- Lengkapi pilihan varian (sekali per sesi, oleh admin) -----

  bool _sudahCekVarian = false;

  void _cekVarian() {
    if (_sudahCekVarian) return;
    // Cukup produk sudah termuat (cache atau server); fungsi di bawah
    // tetap membaca langsung dari server sebelum menulis.
    if (!_dariServer) return;
    if (!ProfilService.instance.adalahAdmin) return;
    _sudahCekVarian = true;
    lengkapiVarian();
  }

  /// Menambahkan pilihan varian baru dari data awal (mis. 1 kg, 2 kg,
  /// 5 kg) ke produk di Firestore. Varian & harga yang sudah ada (termasuk
  /// yang diubah penjual) TIDAK diubah; hanya label yang belum ada yang
  /// ditambahkan. Aman dipanggil berulang.
  Future<int> lengkapiVarian() async {
    try {
      final db = FirebaseFirestore.instance;
      final snap = await db
          .collection('produk')
          .get(const GetOptions(source: Source.server));
      final batch = db.batch();
      var diubah = 0;
      for (final awal in daftarProdukAwal) {
        final doc = snap.docs.where((d) => d.id == '${awal.id}').firstOrNull;
        if (doc == null) continue;
        final lama = [
          for (final v in (doc.data()['varian'] as List? ?? const []))
            if (v is Map) Map<String, dynamic>.from(v),
        ];
        final labelLama = {for (final v in lama) v['label']};
        final baru = awal.varian
            .where((v) => !labelLama.contains(v.label))
            .toList();
        if (baru.isEmpty) continue;
        // Kalau stok diatur per varian, varian baru diberi stok awal.
        final perVarian =
            lama.isNotEmpty && lama.every((v) => v['stok'] != null);
        final gabung = [
          ...lama,
          for (final v in baru)
            {'label': v.label, 'harga': v.harga, if (perVarian) 'stok': 10},
        ];
        final termurah = gabung
            .map((v) => (v['harga'] as num).toInt())
            .reduce((a, b) => a < b ? a : b);
        batch.update(db.collection('produk').doc(doc.id), {
          'varian': gabung,
          'harga': termurah,
          'diperbarui': FieldValue.serverTimestamp(),
        });
        diubah++;
      }
      if (diubah > 0) {
        await batch.commit();
        tampilPesan('Pilihan varian baru ditambahkan ke $diubah produk.');
      }
      return diubah;
    } catch (e) {
      debugPrint('lengkapi varian: $e');
      _sudahCekVarian = false;
      return 0;
    }
  }

  /// Mengisi koleksi "umkm" dan "produk" dengan data awal.
  /// Aman dipanggil berulang: tidak menimpa kalau produk sudah ada.
  Future<bool> unggahDataAwal() async {
    if (_mengunggah) return false;
    _mengunggah = true;
    try {
      final db = FirebaseFirestore.instance;

      // Cek langsung ke server supaya data penjual tidak tertimpa.
      final cek = await db
          .collection('produk')
          .limit(1)
          .get(const GetOptions(source: Source.server));
      if (cek.docs.isNotEmpty) return false;

      final batch = db.batch();
      for (final u in daftarUmkmAwal) {
        batch.set(db.collection('umkm').doc(u.id), {
          ...u.toMap(),
          'diperbarui': FieldValue.serverTimestamp(),
        });
      }
      for (final p in daftarProdukAwal) {
        batch.set(db.collection('produk').doc('${p.id}'), {
          ...p.toMap(),
          'diperbarui': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      tampilPesan(
        'Katalog awal (${daftarUmkmAwal.length} UMKM, '
        '${daftarProdukAwal.length} produk) diunggah ke Firestore.',
      );
      return true;
    } catch (e) {
      debugPrint('unggah katalog: $e');
      tampilPesan('Gagal mengunggah katalog: periksa Firestore Rules.');
      _sudahUnggah = false;
      return false;
    } finally {
      _mengunggah = false;
    }
  }

  @override
  void dispose() {
    _subUmkm?.cancel();
    _subProduk?.cancel();
    ProfilService.instance.removeListener(_cekUnggah);
    super.dispose();
  }
}

List<Umkm> _urutUmkm(Iterable<Umkm> d) =>
    d.toList()..sort((a, b) => a.urutan.compareTo(b.urutan));

List<Product> _urutProduk(Iterable<Product> d) => d.toList()
  ..sort((a, b) {
    final c = a.urutan.compareTo(b.urutan);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
