import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import '../services/serialisasi.dart';
import 'chat_data.dart' show BarangKartu, ChatInfoService;
import 'dummy_data.dart' show produkById;
import 'notifikasi_data.dart';
import 'umkm_data.dart' show umkmById;
import 'keranjang_data.dart';

// =====================================================================
//  PESANAN (Firestore: koleksi "pesanan")
//  Satu dokumen = satu KIRIMAN dari satu UMKM. Satu checkout dengan
//  barang dari 2 UMKM menghasilkan 2 dokumen dengan "no" yang sama.
//
//  Alur status:
//    menunggu  -> pembeli belum bayar
//    dibayar   -> menunggu konfirmasi penjual (COD langsung ke sini)
//    dikemas   -> penjual mengonfirmasi (stok berkurang di sini)
//    dikirim   -> penjual mengisi no. resi
//    selesai   -> pembeli menekan "Pesanan diterima" (atau penjual/admin)
//    dibatalkan
// =====================================================================

enum StatusPesanan { menunggu, dibayar, dikemas, dikirim, selesai, dibatalkan }

String labelStatus(StatusPesanan s) => switch (s) {
  StatusPesanan.menunggu => 'Menunggu pembayaran',
  StatusPesanan.dibayar => 'Menunggu konfirmasi',
  StatusPesanan.dikemas => 'Sedang dikemas',
  StatusPesanan.dikirim => 'Dalam perjalanan',
  StatusPesanan.selesai => 'Selesai',
  StatusPesanan.dibatalkan => 'Dibatalkan',
};

/// Label singkat untuk chip filter.
String labelStatusPendek(StatusPesanan s) => switch (s) {
  StatusPesanan.menunggu => 'Belum bayar',
  StatusPesanan.dibayar => 'Perlu dikonfirmasi',
  StatusPesanan.dikemas => 'Dikemas',
  StatusPesanan.dikirim => 'Dikirim',
  StatusPesanan.selesai => 'Selesai',
  StatusPesanan.dibatalkan => 'Dibatalkan',
};

Color warnaStatus(StatusPesanan s) => switch (s) {
  StatusPesanan.menunggu => Colors.orange.shade800,
  StatusPesanan.dibayar => Colors.blue.shade700,
  StatusPesanan.dikemas => Colors.teal.shade700,
  StatusPesanan.dikirim => Colors.green.shade700,
  StatusPesanan.selesai => Colors.green.shade800,
  StatusPesanan.dibatalkan => Colors.grey,
};

/// Satu baris di perjalanan pesanan.
class RiwayatStatus {
  final StatusPesanan status;
  final DateTime waktu;
  final String ket;

  const RiwayatStatus(this.status, this.waktu, [this.ket = '']);

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'waktu': waktu.millisecondsSinceEpoch,
    'ket': ket,
  };

  static RiwayatStatus? fromMap(Map<String, dynamic> m) {
    final s = _statusDari(m['status']);
    if (s == null) return null;
    return RiwayatStatus(
      s,
      DateTime.fromMillisecondsSinceEpoch((m['waktu'] as num?)?.toInt() ?? 0),
      '${m['ket'] ?? ''}',
    );
  }
}

StatusPesanan? _statusDari(Object? v) {
  for (final s in StatusPesanan.values) {
    if (s.name == v) return s;
  }
  return null;
}

/// Pengembalian dana (simulasi) saat pesanan yang sudah dibayar dibatalkan.
class Refund {
  final int jumlah;
  final String tujuan; // metode bayar asal, mis. "BRI Virtual Account"
  final DateTime waktu;

  const Refund(this.jumlah, this.tujuan, this.waktu);

  Map<String, dynamic> toMap() => {
    'jumlah': jumlah,
    'tujuan': tujuan,
    'waktu': waktu.millisecondsSinceEpoch,
  };

  static Refund? fromMap(Object? v) {
    if (v is! Map) return null;
    return Refund(
      (v['jumlah'] as num?)?.toInt() ?? 0,
      '${v['tujuan'] ?? ''}',
      DateTime.fromMillisecondsSinceEpoch((v['waktu'] as num?)?.toInt() ?? 0),
    );
  }
}

class Pesanan {
  /// Id dokumen Firestore.
  final String id;

  /// Nomor pesanan (sama untuk semua kiriman dari satu checkout).
  final String no;
  final String uid;
  final String namaPembeli;
  final String umkmId;
  final DateTime waktu;
  final List<CartItem> barang;
  final int subtotal;
  final int ongkir;
  final int layanan;
  final int diskon;
  final int total;
  final String metodeBayar;
  final String instruksi;
  final String? noRekening;
  final String kurir;
  final Alamat alamat;
  final String voucher;
  final StatusPesanan status;
  final String resi;
  final List<RiwayatStatus> riwayat;

  /// Diisi kalau pesanan yang sudah dibayar dibatalkan.
  final Refund? refund;

  /// true kalau stok sudah dikembalikan setelah pembatalan.
  final bool stokKembali;

  const Pesanan({
    required this.id,
    required this.no,
    required this.uid,
    required this.namaPembeli,
    required this.umkmId,
    required this.waktu,
    required this.barang,
    required this.subtotal,
    required this.ongkir,
    required this.layanan,
    required this.diskon,
    required this.total,
    required this.metodeBayar,
    required this.instruksi,
    required this.noRekening,
    required this.kurir,
    required this.alamat,
    required this.status,
    this.voucher = '',
    this.resi = '',
    this.riwayat = const [],
    this.refund,
    this.stokKembali = false,
  });

  /// Bayar di tempat?
  bool get cod => metodeBayar.contains('COD');

  /// Pembeli masih boleh membatalkan selama paket belum dikirim.
  bool get bisaDibatalkan =>
      status == StatusPesanan.menunggu ||
      status == StatusPesanan.dibayar ||
      status == StatusPesanan.dikemas;

  /// Uang sudah masuk (bukan COD) -> kalau dibatalkan, dana dikembalikan.
  bool get perluRefund =>
      !cod &&
      (status == StatusPesanan.dibayar || status == StatusPesanan.dikemas);

  /// Batas waktu bayar: 24 jam setelah pesanan dibuat.
  DateTime get batasBayar => waktu.add(const Duration(hours: 24));
  int get jumlahBarang => barang.fold(0, (s, i) => s + i.jumlah);
  bool get aktif =>
      status != StatusPesanan.selesai && status != StatusPesanan.dibatalkan;

  /// Waktu sebuah status tercapai (dari riwayat).
  DateTime? waktuStatus(StatusPesanan s) {
    for (final r in riwayat) {
      if (r.status == s) return r.waktu;
    }
    return null;
  }

  Map<String, dynamic> toMap() => {
    'no': no,
    'uid': uid,
    'namaPembeli': namaPembeli,
    'umkmId': umkmId,
    'waktu': waktu.millisecondsSinceEpoch,
    'barang': barang.map(itemKeMapLengkap).toList(),
    'subtotal': subtotal,
    'ongkir': ongkir,
    'layanan': layanan,
    'diskon': diskon,
    'total': total,
    'metode': metodeBayar,
    'instruksi': instruksi,
    'noRek': noRekening,
    'kurir': kurir,
    'alamat': alamatKeMap(alamat),
    'voucher': voucher,
    'status': status.name,
    'resi': resi,
    'riwayat': riwayat.map((r) => r.toMap()).toList(),
    if (refund != null) 'refund': refund!.toMap(),
    'stokKembali': stokKembali,
  };

  static Pesanan? fromMap(String id, Map<String, dynamic> m) {
    final barang = daftarMap(m['barang'])
        .map(itemDariMapLengkap)
        .nonNulls
        .toList();
    if (barang.isEmpty) return null;
    int n(String k) => (m[k] as num?)?.toInt() ?? 0;
    return Pesanan(
      id: id,
      no: '${m['no'] ?? id}',
      uid: '${m['uid'] ?? ''}',
      namaPembeli: '${m['namaPembeli'] ?? ''}',
      umkmId: '${m['umkmId'] ?? barang.first.umkmId}',
      waktu: DateTime.fromMillisecondsSinceEpoch(n('waktu')),
      barang: barang,
      subtotal: n('subtotal'),
      ongkir: n('ongkir'),
      layanan: n('layanan'),
      diskon: n('diskon'),
      total: n('total'),
      metodeBayar: '${m['metode'] ?? ''}',
      instruksi: '${m['instruksi'] ?? ''}',
      noRekening: m['noRek'] as String?,
      kurir: '${m['kurir'] ?? 'Reguler'}',
      alamat: alamatDariMap(
        Map<String, dynamic>.from((m['alamat'] as Map?) ?? const {}),
      ),
      voucher: '${m['voucher'] ?? ''}',
      status: _statusDari(m['status']) ?? StatusPesanan.dibayar,
      resi: '${m['resi'] ?? ''}',
      riwayat:
          daftarMap(m['riwayat']).map(RiwayatStatus.fromMap).nonNulls.toList()
            ..sort((a, b) => a.waktu.compareTo(b.waktu)),
      refund: Refund.fromMap(m['refund']),
      stokKembali: m['stokKembali'] == true,
    );
  }
}

/// Barang pesanan disimpan lengkap (nama, foto, ...) supaya pesanan lama
/// tetap terbaca walau produknya kelak dihapus penjual.
Map<String, dynamic> itemKeMapLengkap(CartItem i) => {
  ...itemKeMap(i),
  'nama': i.produk.nama,
  'gambar': i.produk.gambar,
  'umkmId': i.produk.umkmId,
  'kategori': i.produk.kategori,
  'satuanStok': i.produk.satuanStok,
};

CartItem? itemDariMapLengkap(Map<String, dynamic> m) {
  final ada = itemDariMap(m);
  if (ada != null) return ada;
  final id = (m['id'] as num?)?.toInt();
  if (id == null) return null;
  final harga = (m['harga'] as num?)?.toInt() ?? 0;
  return CartItem(
    produk: Product(
      id: id,
      nama: '${m['nama'] ?? 'Produk'}',
      harga: harga,
      kategori: '${m['kategori'] ?? ''}',
      deskripsi: '',
      umkmId: '${m['umkmId'] ?? ''}',
      gambar: '${m['gambar'] ?? ''}',
      satuanStok: '${m['satuanStok'] ?? 'buah'}',
      aktif: false,
    ),
    varian: Varian('${m['varian'] ?? 'Standar'}', harga),
    jumlah: (m['jumlah'] as num?)?.toInt() ?? 1,
  );
}

// =====================================================================
//  LAYANAN PESANAN (dipakai pembeli, penjual, admin)
// =====================================================================

class PesananService {
  PesananService._();

  static CollectionReference<Map<String, dynamic>> get koleksi =>
      FirebaseFirestore.instance.collection('pesanan');

  /// Menyimpan pesanan baru (beberapa kiriman sekaligus).
  static Future<void> simpanBaru(List<Pesanan> daftar) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final p in daftar) {
      batch.set(koleksi.doc(p.id), p.toMap());
    }
    if (daftar.isNotEmpty) {
      final p = daftar.first;
      final bayar = p.status == StatusPesanan.menunggu;
      NotifikasiService.tambahKeBatch(
        batch,
        p.uid,
        Notifikasi(
          jenis: JenisNotifikasi.pesanan,
          judul: bayar ? 'Selesaikan pembayaran' : 'Pesanan dibuat',
          isi: bayar
              ? 'Pesanan ${p.no} menunggu pembayaran sebelum ${formatTanggal(p.batasBayar)}.'
              : 'Pesanan ${p.no} diteruskan ke ${daftar.length} UMKM.',
          waktu: DateTime.now(),
          pesananId: p.id,
        ),
      );
    }
    await batch.commit();
    // Kartu "Pesanan baru" di chat tiap toko.
    for (final p in daftar) {
      kirimKartuChat(
        p,
        'dibuat',
        catatan: [
          p.status == StatusPesanan.menunggu
              ? 'Menunggu pembayaran'
              : 'Siap diproses penjual',
        ],
      );
    }
  }

  /// Mengubah status + mencatat riwayat. [resi] diisi saat dikirim.
  static Future<void> ubahStatus(
    Pesanan p,
    StatusPesanan baru, {
    String ket = '',
    String? resi,
  }) async {
    final r = RiwayatStatus(baru, DateTime.now(), ket);
    final batch = FirebaseFirestore.instance.batch();
    batch.update(koleksi.doc(p.id), {
      'status': baru.name,
      'riwayat': [...p.riwayat.map((x) => x.toMap()), r.toMap()],
      'diperbarui': DateTime.now().millisecondsSinceEpoch,
      'resi': ?resi,
    });
    _kabariPembeli(batch, p, baru, ket: ket, resi: resi);
    await batch.commit();
    if (baru == StatusPesanan.dikirim) {
      kirimKartuChat(
        p,
        'dikirim',
        catatan: [
          'Kurir: ${p.kurir}',
          if (resi != null && resi.isNotEmpty) 'No. resi: $resi',
        ],
      );
    } else if (baru == StatusPesanan.selesai) {
      kirimKartuChat(
        p,
        'selesai',
        catatan: ['Terima kasih sudah berbelanja, sanak!'],
      );
    }
  }

  /// Notifikasi untuk pembeli kalau statusnya diubah orang lain
  /// (penjual/admin). Perubahan oleh pembeli sendiri tidak dikabarkan.
  static void _kabariPembeli(
    WriteBatch batch,
    Pesanan p,
    StatusPesanan s, {
    String ket = '',
    String? resi,
    Refund? refund,
  }) {
    if (AuthService.instance.uid == p.uid) return;
    final toko = umkmById(p.umkmId).nama;
    final (judul, isi) = switch (s) {
      StatusPesanan.dibayar => (
        'Pembayaran diterima',
        'Pesanan ${p.no} dari $toko sudah lunas.',
      ),
      StatusPesanan.dikemas => (
        'Pesanan sedang dikemas',
        '$toko sudah mengonfirmasi pesanan ${p.no}.',
      ),
      StatusPesanan.dikirim => (
        'Pesanan dalam perjalanan',
        'Dikirim lewat ${p.kurir}${resi == null || resi.isEmpty ? '' : ', resi $resi'}.',
      ),
      StatusPesanan.selesai => (
        'Pesanan sudah sampai',
        'Kiriman dari $toko sudah tiba. Jangan lupa beri ulasan, ya.',
      ),
      StatusPesanan.dibatalkan => (
        'Pesanan dibatalkan',
        '${ket.isEmpty ? '$toko membatalkan pesanan ${p.no}' : '$toko: $ket'}.'
            '${refund == null ? '' : ' Dana ${rupiah(refund.jumlah)} dikembalikan ke ${refund.tujuan}.'}',
      ),
      StatusPesanan.menunggu => ('', ''),
    };
    if (judul.isEmpty) return;
    NotifikasiService.tambahKeBatch(
      batch,
      p.uid,
      Notifikasi(
        jenis: JenisNotifikasi.pesanan,
        judul: judul,
        isi: isi,
        waktu: DateTime.now(),
        pesananId: p.id,
        umkmId: p.umkmId,
      ),
    );
  }

  /// Mengambil satu kiriman dari Firestore (dipakai tombol di kartu chat).
  static Future<Pesanan?> ambil(String id) async {
    final d = await koleksi.doc(id).get();
    final m = d.data();
    return m == null ? null : Pesanan.fromMap(d.id, m);
  }

  /// Mengirim kartu pesanan (dengan foto barang) ke chat pembeli <-> toko.
  /// [jenis]: dibuat | dikemas | dikirim | selesai | batal.
  /// Gagal pun tidak mengganggu proses pesanan.
  static Future<void> kirimKartuChat(
    Pesanan p,
    String jenis, {
    List<String> catatan = const [],
  }) async {
    try {
      final judul = switch (jenis) {
        'dibuat' => 'Konfirmasi pesanan',
        'dikemas' => 'Pesanan ${p.no} sedang dikemas',
        'dikirim' => 'Pesanan ${p.no} dikirim',
        'selesai' => 'Pesanan ${p.no} sudah diterima',
        _ => 'Pesanan ${p.no} dibatalkan',
      };
      final barang = [
        for (final b in p.barang)
          BarangKartu(
            produkId: b.produk.id,
            nama: b.produk.nama,
            varian: b.varian.label,
            jumlah: b.jumlah,
            gambar: b.produk.gambar,
          ),
      ];
      // Teks cadangan (ringkasan & versi lama aplikasi).
      final isi = [
        for (final b in barang) '• ${b.nama} (${b.varian}) × ${b.jumlah}',
        'Total ${rupiah(p.total)} • ${p.metodeBayar}',
        ...catatan,
      ].join('\n');
      await ChatInfoService.kirim(
        uidPembeli: p.uid,
        namaPembeli: p.namaPembeli.isEmpty ? p.alamat.nama : p.namaPembeli,
        umkmId: p.umkmId,
        olehPembeli: AuthService.instance.uid == p.uid,
        jenis: jenis,
        judul: judul,
        isi: isi,
        pesananId: p.id,
        barang: barang,
        total: p.total,
        telp: jenis == 'dibuat' ? p.alamat.telp : '',
        alamat: jenis == 'dibuat' ? p.alamat.lengkap : '',
      );
    } catch (e) {
      debugPrint('kartu chat $jenis: $e');
    }
  }

  /// Menyusun perubahan stok untuk [batch]: [tanda] -1 = kurangi, +1 = kembalikan.
  /// Kalau stok dipisah per varian, stok varian yang diubah.
  static void _ubahStok(WriteBatch batch, Pesanan p, int tanda) {
    final db = FirebaseFirestore.instance;
    final perProduk = <int, List<CartItem>>{};
    for (final b in p.barang) {
      perProduk.putIfAbsent(b.produk.id, () => []).add(b);
    }
    for (final e in perProduk.entries) {
      final produk = produkById(e.key);
      if (produk == null) continue;
      final ref = db.collection('produk').doc('${e.key}');
      int aman(int n) => n < 0 ? 0 : n;
      // Konfirmasi (-1) menambah "terjual"; pembatalan (+1) menguranginya.
      final jumlahBarang = e.value.fold<int>(0, (s, b) => s + b.jumlah);
      final terjual = FieldValue.increment(-tanda * jumlahBarang);
      if (produk.stokPerVarian) {
        final ubah = <String, int>{};
        for (final b in e.value) {
          ubah[b.varian.label] = (ubah[b.varian.label] ?? 0) + b.jumlah;
        }
        final varianBaru = [
          for (final v in produk.varian)
            v.denganStok(aman((v.stok ?? 0) + tanda * (ubah[v.label] ?? 0))),
        ];
        batch.update(ref, {
          'varian': varianBaru.map((v) => v.toMap()).toList(),
          'stok': varianBaru.fold<int>(0, (s, v) => s + (v.stok ?? 0)),
          'terjual': terjual,
        });
      } else {
        batch.update(ref, {
          'stok': aman(produk.stok + tanda * jumlahBarang),
          'terjual': terjual,
        });
      }
    }
    // Total terjual toko (tampil di profil UMKM untuk semua pembeli).
    final semua = p.barang.fold<int>(0, (s, b) => s + b.jumlah);
    batch.update(db.collection('umkm').doc(p.umkmId), {
      'terjual': FieldValue.increment(-tanda * semua),
    });
  }

  /// Membatalkan pesanan (oleh pembeli, penjual, atau admin).
  /// Kalau sudah dibayar (bukan COD), dana dicatat dikembalikan (simulasi).
  static Future<Refund?> batalkan(Pesanan p, {required String ket}) async {
    final refund = p.perluRefund
        ? Refund(p.total, p.metodeBayar, DateTime.now())
        : null;
    final r = RiwayatStatus(
      StatusPesanan.dibatalkan,
      DateTime.now(),
      refund == null
          ? ket
          : '$ket • Dana ${rupiah(refund.jumlah)} dikembalikan',
    );
    final batch = FirebaseFirestore.instance.batch();
    batch.update(koleksi.doc(p.id), {
      'status': StatusPesanan.dibatalkan.name,
      'riwayat': [...p.riwayat.map((x) => x.toMap()), r.toMap()],
      'diperbarui': DateTime.now().millisecondsSinceEpoch,
      if (refund != null) 'refund': refund.toMap(),
    });
    _kabariPembeli(
      batch,
      p,
      StatusPesanan.dibatalkan,
      ket: ket,
      refund: refund,
    );
    await batch.commit();
    // Kartu di chat pembeli <-> toko (gagal pun pembatalan tetap sah).
    final olehPembeli = AuthService.instance.uid == p.uid;
    kirimKartuChat(
      p,
      'batal',
      catatan: [
        'Dibatalkan oleh ${olehPembeli ? 'pembeli' : 'penjual'}',
        'Alasan: ${ket.trim().isEmpty ? '-' : ket.trim()}',
        if (refund != null)
          'Dana ${rupiah(refund.jumlah)} dikembalikan ke ${refund.tujuan} dalam 1-3 hari kerja.',
      ],
    );
    return refund;
  }

  /// Pesanan yang dibatalkan SETELAH dikemas: stoknya sudah berkurang,
  /// jadi dikembalikan. Dijalankan otomatis dari panel penjual/admin
  /// (pembeli tidak punya izin mengubah stok).
  static Future<void> kembalikanStok(Pesanan p) async {
    if (p.status != StatusPesanan.dibatalkan || p.stokKembali) return;
    if (p.waktuStatus(StatusPesanan.dikemas) == null) return;
    final batch = FirebaseFirestore.instance.batch();
    _ubahStok(batch, p, 1);
    batch.update(koleksi.doc(p.id), {'stokKembali': true});
    await batch.commit();
  }

  /// Penjual mengonfirmasi pesanan: status "dikemas" + stok berkurang.
  static Future<void> konfirmasi(Pesanan p) async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final r = RiwayatStatus(
      StatusPesanan.dikemas,
      DateTime.now(),
      'Pesanan dikonfirmasi penjual',
    );
    batch.update(koleksi.doc(p.id), {
      'status': StatusPesanan.dikemas.name,
      'riwayat': [...p.riwayat.map((x) => x.toMap()), r.toMap()],
      'diperbarui': DateTime.now().millisecondsSinceEpoch,
    });

    // Kurangi stok (tidak sampai minus), per varian kalau dipisah.
    _ubahStok(batch, p, -1);
    _kabariPembeli(batch, p, StatusPesanan.dikemas);
    await batch.commit();
    kirimKartuChat(
      p,
      'dikemas',
      catatan: ['Penjual sedang menyiapkan paketmu.'],
    );
  }
}

// =====================================================================
//  PESANAN MILIK PEMBELI YANG SEDANG MASUK
// =====================================================================

class PesananModel extends ChangeNotifier {
  PesananModel._();
  static final PesananModel instance = PesananModel._();

  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<Pesanan> _daftar = [];
  bool _memuat = false;

  /// Semua kiriman milik akun ini, terbaru di atas.
  List<Pesanan> get daftar => List.unmodifiable(_daftar);
  bool get memuat => _memuat;

  /// Jumlah kiriman yang masih menunggu pembayaran (untuk badge).
  int get perluBayar =>
      _daftar.where((p) => p.status == StatusPesanan.menunggu).length;

  /// Semua kiriman dengan nomor pesanan yang sama.
  List<Pesanan> grup(String no) => _daftar.where((p) => p.no == no).toList();

  /// Versi terbaru sebuah kiriman (status bisa berubah oleh penjual).
  Pesanan? terbaru(String id) {
    for (final p in _daftar) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Dipanggil saat akun berganti (lihat data_akun.dart).
  Future<void> ganti(String? uid) async {
    if (uid == _uid) return;
    _uid = uid;
    await _sub?.cancel();
    _sub = null;
    _daftar = [];
    notifyListeners();
    if (uid == null) return;

    _memuat = true;
    await KatalogService.instance.siap;
    if (_uid != uid) return;
    await _pindahkanPesananLama(uid);
    if (_uid != uid) return;

    _sub = PesananService.koleksi
        .where('uid', isEqualTo: uid)
        .snapshots()
        .listen(
          (s) {
            _daftar =
                s.docs
                    .map((d) => Pesanan.fromMap(d.id, d.data()))
                    .nonNulls
                    .toList()
                  ..sort((a, b) => b.waktu.compareTo(a.waktu));
            _memuat = false;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('pesanan: $e');
            _memuat = false;
            notifyListeners();
          },
        );
  }

  /// Pesanan dari versi sebelumnya tersimpan di users/{uid}/data/pesanan.
  /// Sekali saja dipindah ke koleksi "pesanan" (dipecah per UMKM).
  Future<void> _pindahkanPesananLama(String uid) async {
    final dok = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('data')
        .doc('pesanan');
    try {
      final d = (await dok.get()).data();
      final lama = daftarMap(d?['daftar']).toList();
      if (lama.isEmpty) return;

      final baru = <Pesanan>[];
      for (final m in lama) {
        final status = '${m['status']}';
        if (status == 'dibatalkan') continue;
        final barang = daftarMap(m['barang'])
            .map(itemDariMap)
            .nonNulls
            .toList();
        if (barang.isEmpty) continue;
        final waktu = DateTime.fromMillisecondsSinceEpoch(
          (m['waktu'] as num?)?.toInt() ?? 0,
        );
        final s = status == 'menungguPembayaran'
            ? StatusPesanan.menunggu
            : StatusPesanan.dibayar;
        final perToko = kelompokPerUmkm(barang);
        int n(String k) => (m[k] as num?)?.toInt() ?? 0;
        var i = 0;
        for (final e in perToko.entries) {
          i++;
          final sub = e.value.fold(0, (a, b) => a + b.subtotal);
          // Ongkir, layanan, dan diskon lama dicatat di kiriman pertama.
          final pertama = i == 1;
          baru.add(
            Pesanan(
              id: '${m['no']}-$i',
              no: '${m['no']}',
              uid: uid,
              namaPembeli: AuthService.instance.namaTampil,
              umkmId: e.key,
              waktu: waktu,
              barang: e.value,
              subtotal: sub,
              ongkir: pertama ? n('ongkir') : 0,
              layanan: pertama ? n('layanan') : 0,
              diskon: pertama ? n('diskon') : 0,
              total:
                  sub +
                  (pertama ? n('ongkir') + n('layanan') - n('diskon') : 0),
              metodeBayar: '${m['metode'] ?? ''}',
              instruksi: '${m['instruksi'] ?? ''}',
              noRekening: m['noRek'] as String?,
              kurir: '${m['kurir'] ?? 'Reguler'}',
              alamat: alamatDariMap(
                Map<String, dynamic>.from((m['alamat'] as Map?) ?? const {}),
              ),
              status: s,
              riwayat: [RiwayatStatus(s, waktu, 'Dipindahkan dari versi lama')],
            ),
          );
        }
      }
      if (baru.isNotEmpty) await PesananService.simpanBaru(baru);
      await dok.set({'daftar': <Object>[], 'dipindahkan': true});
    } catch (e) {
      debugPrint('pindah pesanan lama: $e');
    }
  }
}
