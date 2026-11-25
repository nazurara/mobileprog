import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../pages/varian_produk.dart';
import '../services/auth_service.dart';
import 'dummy_data.dart';
import 'notifikasi_data.dart';

// =====================================================================
//  DATA ULASAN & RATING PRODUK
//  Angka awal (sebaran bintang, jumlah terjual) dan ulasan contoh adalah
//  DATA CONTOH untuk demo. Ulasan contoh dibedakan per KATEGORI produk.
//  Ulasan yang ditulis pembeli yang login disimpan di Firestore
//  (koleksi "ulasan", terbaca semua orang). Ulasan tamu hanya ada
//  selama sesi.
// =====================================================================

class Ulasan {
  final int produkId;
  final String nama;
  final int bintang; // 1..5
  final String komentar;
  final DateTime waktu;
  final String? varian;

  /// Terisi kalau ulasan ditulis pembeli di aplikasi ini (bukan contoh).
  final String? noPesanan;

  /// Akun penulis ulasan (null untuk ulasan contoh dan ulasan tamu).
  final String? uid;

  /// Id dokumen di koleksi "ulasan" (kosong untuk ulasan contoh/tamu).
  final String id;

  /// Balasan penjual (Fase C).
  final String balasan;
  final DateTime? waktuBalasan;

  const Ulasan({
    required this.produkId,
    required this.nama,
    required this.bintang,
    required this.komentar,
    required this.waktu,
    this.varian,
    this.noPesanan,
    this.uid,
    this.id = '',
    this.balasan = '',
    this.waktuBalasan,
  });

  bool get sudahDibalas => balasan.isNotEmpty;

  bool get dariPengguna => noPesanan != null;
}

/// Jumlah penilaian awal per produk (kunci = id produk): [1★, 2★, 3★, 4★, 5★].
const Map<int, List<int>> _distribusiDasar = {
  1: [1, 0, 2, 6, 119], // Sanjai Balado      -> 4,9 (128)
  2: [1, 1, 3, 15, 60], // Sanjai Original
  3: [1, 2, 4, 18, 45], // Kerupuk Jangek
  4: [0, 1, 1, 6, 88], // Rendang Daging      -> 4,9 (96)
  5: [1, 1, 3, 14, 41], // Dendeng Batokok
  6: [1, 2, 6, 22, 49], // Bolu Kemojo
  7: [1, 1, 4, 16, 38], // Karak Kaliang
  8: [0, 1, 2, 8, 63], // Kawa Daun           -> 4,8 (74)
  9: [0, 0, 0, 1, 31], // Songket Pandai Sikek -> 5,0 (32)
  10: [1, 1, 5, 18, 35], // Gantungan Kunci
  12: [0, 1, 1, 7, 54], // Arai Pinang        -> 4,8 (63)
  13: [0, 0, 1, 3, 41], // Anyaman Pandan     -> 4,9 (45)
};

/// Jumlah terjual awal per produk.
const Map<int, int> _terjualDasar = {
  1: 540,
  2: 310,
  3: 190,
  4: 312,
  5: 160,
  6: 280,
  7: 150,
  8: 226,
  9: 58,
  10: 210,
  12: 184,
  13: 97,
};

class _Contoh {
  final String nama;
  final int bintang;
  final String komentar;

  const _Contoh(this.nama, this.bintang, this.komentar);
}

// ---------------------------------------------------------------------
//  ULASAN CONTOH PER KATEGORI
//  Tiap kategori berisi 12 ulasan, urut bintang 5 -> 1 (4 lima, 3 empat,
//  2 tiga, 2 dua, 1 satu). Kunci harus sama persis dengan kategori di
//  dummy_data.dart.
// ---------------------------------------------------------------------

const Map<String, List<_Contoh>> _contohPerKategori = {
  'Keripik': [
    _Contoh(
      'Nadia R.',
      5,
      'Renyah banget, bumbunya pas dan tidak berminyak. Sekali buka habis sendirian!',
    ),
    _Contoh(
      'Budi S.',
      5,
      'Kemasannya tebal dan rapi, kerupuknya tidak ada yang remuk.',
    ),
    _Contoh(
      'Rina M.',
      5,
      'Rasa khas Bukittinggi, mirip yang dibeli langsung di sana. Mantap!',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Gurih dan renyahnya tahan lama, cocok buat teman ngopi.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Enak dan renyah, hanya saja ada beberapa keping yang pecah.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Rasa sesuai harapan, bumbunya agak kurang pedas menurut saya.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Porsinya pas dan harganya wajar. Kemasan bisa lebih kedap udara.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Lumayan, tapi sedikit melempem saat sampai di tempat saya.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Rasanya biasa saja, kurang istimewa dibanding langganan saya.',
    ),
    _Contoh(
      'Fajar N.',
      2,
      'Banyak yang hancur jadi remahan, mungkin kurang aman saat pengiriman.',
    ),
    _Contoh(
      'Lisa H.',
      2,
      'Terlalu asin dan kemasannya sudah agak lembap waktu dibuka.',
    ),
    _Contoh(
      'Irfan G.',
      1,
      'Kecewa, kerupuknya alot dan tidak renyah sama sekali.',
    ),
  ],
  'Makanan': [
    _Contoh(
      'Nadia R.',
      5,
      'Dagingnya empuk dan bumbunya meresap sampai ke dalam. Rasanya seperti buatan ibu di kampung!',
    ),
    _Contoh(
      'Budi S.',
      5,
      'Hitam pekat dan wangi rempah. Awet dan praktis dibawa ke perantauan.',
    ),
    _Contoh(
      'Rina M.',
      5,
      'Kemasan vakum rapi dan tidak bocor sama sekali. Cocok buat oleh-oleh Lebaran.',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Pedasnya pas dan gurihnya terasa. Nasi satu piring cepat habis.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Enak dan empuk, hanya saja ukurannya sedikit lebih kecil dari bayangan saya.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Bumbunya mantap, tapi menurut saya agak terlalu berminyak.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Rasa autentik, pengiriman aman. Kemasan bisa ditambah bubble wrap.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Lumayan enak, tapi dagingnya kurang empuk dibanding yang biasa saya beli.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Rasa oke, tapi harga agak mahal untuk porsi segini.',
    ),
    _Contoh(
      'Fajar N.',
      2,
      'Kemasan penyok waktu sampai, untung isinya masih aman.',
    ),
    _Contoh(
      'Lisa H.',
      2,
      'Terlalu pedas untuk selera keluarga kami dan dagingnya agak alot.',
    ),
    _Contoh(
      'Irfan G.',
      1,
      'Kecewa, rasanya hambar dan tidak seperti yang saya harapkan.',
    ),
  ],
  'Camilan': [
    _Contoh(
      'Nadia R.',
      5,
      'Lembut dan manisnya pas, anak-anak langsung rebutan!',
    ),
    _Contoh('Budi S.', 5, 'Masih segar walau dikirim jauh. Kemasannya rapi.'),
    _Contoh(
      'Rina M.',
      5,
      'Camilan khas yang bikin kangen kampung. Cocok buat teman teh sore.',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Enak dan tidak bikin enek. Sudah beli ulang dua kali.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Enak, tapi sebagian agak gepeng karena tertindih di dalam kardus.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Rasa sesuai harapan dan isinya banyak. Sayang kemasannya kurang cantik untuk kado.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Teksturnya bagus dan tidak terlalu manis. Pengirimannya sedikit lambat.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Lumayan, tapi kurang terasa khasnya dibanding beli langsung di Sumbar.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Rasanya biasa saja dan agak keras di beberapa bagian.',
    ),
    _Contoh(
      'Fajar N.',
      2,
      'Beberapa buah sudah remuk waktu sampai, kemasan kurang kokoh.',
    ),
    _Contoh(
      'Lisa H.',
      2,
      'Terlalu manis untuk selera saya dan teksturnya agak kering.',
    ),
    _Contoh(
      'Irfan G.',
      1,
      'Kecewa, kuenya keras dan tidak seenak yang digambarkan.',
    ),
  ],
  'Minuman': [
    _Contoh(
      'Nadia R.',
      5,
      'Aromanya hangat, rempahnya terasa pas. Enak diminum saat hujan!',
    ),
    _Contoh(
      'Budi S.',
      5,
      'Kawa daun asli, wangi daun kopi dan rempahnya kuat.',
    ),
    _Contoh(
      'Rina M.',
      5,
      'Minuman khas kampung yang bikin rindu. Kemasan rapat dan wangi.',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Praktis diseduh dan rasanya nikmat. Cocok untuk oleh-oleh orang tua.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Enak dan menghangatkan, tapi menurut saya kurang manis kalau tanpa gula.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Aromanya bagus, hanya takaran seduhnya perlu dicoba beberapa kali.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Rasa sesuai harapan. Kemasan zip-nya membantu supaya tetap wangi.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Lumayan, tapi rasanya cukup asing buat saya yang biasa minum kopi.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Wanginya enak, tapi rasanya terlalu ringan dan agak hambar.',
    ),
    _Contoh(
      'Fajar N.',
      2,
      'Kemasannya sobek sedikit sehingga ada daun yang tumpah di dalam kardus.',
    ),
    _Contoh(
      'Lisa H.',
      2,
      'Rasa rempahnya terlalu kuat, kurang cocok untuk saya.',
    ),
    _Contoh(
      'Irfan G.',
      1,
      'Kecewa, saya kira ini kopi biasa. Ternyata rasanya sangat berbeda dan tidak cocok untuk saya.',
    ),
  ],
  'Kerajinan': [
    _Contoh(
      'Nadia R.',
      5,
      'Tenunannya halus dan rapi, hasilnya jauh lebih bagus dari foto.',
    ),
    _Contoh(
      'Budi S.',
      5,
      'Cocok banget untuk hadiah! Penerimanya senang sekali.',
    ),
    _Contoh(
      'Rina M.',
      5,
      'Detailnya cantik dan terasa dikerjakan dengan telaten. Sangat puas.',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Kualitas bagus dan kemasannya aman. Souvenir khas Minang yang berkesan.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Bagus dan sesuai deskripsi, warnanya sedikit berbeda dari foto.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Pengerjaannya rapi, hanya saja pengirimannya agak lama.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Cantik dan ringan. Akan lebih bagus kalau ada pilihan kemasan kado.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Lumayan untuk harganya, tapi finishing-nya kurang halus.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Bentuknya bagus, tapi ukurannya lebih kecil dari yang saya bayangkan.',
    ),
    _Contoh(
      'Fajar N.',
      2,
      'Ada bagian yang agak longgar dan warnanya sedikit luntur.',
    ),
    _Contoh(
      'Lisa H.',
      2,
      'Pengiriman terlambat, dan kemasannya tidak ada pelindung tambahan.',
    ),
    _Contoh(
      'Irfan G.',
      1,
      'Kecewa, kualitasnya tidak sebanding dengan harganya.',
    ),
  ],
  'Pakaian': [
    _Contoh(
      'Sari M.',
      5,
      'Tenunannya rapi, warna marunnya anggun bana. Dipakai untuk baralek, banyak yang bertanya.',
    ),
    _Contoh(
      'Nadia R.',
      5,
      'Benang emasnya berkilau halus, tidak norak. Sangat layak untuk harganya.',
    ),
    _Contoh(
      'Rina M.',
      5,
      'Dikirim dalam kotak rapi dengan kertas minyak. Terasa sekali dibuat dengan hati.',
    ),
    _Contoh(
      'Dedi K.',
      5,
      'Hadiah untuk Ibu, beliau sampai terharu. Motif pucuk rabuangnya cantik.',
    ),
    _Contoh(
      'Sari W.',
      4,
      'Bagus dan sesuai foto, warnanya sedikit lebih gelap di bawah lampu.',
    ),
    _Contoh(
      'Andre P.',
      4,
      'Kainnya tebal dan jatuh. Pengiriman agak lama, tapi aman.',
    ),
    _Contoh(
      'Mega L.',
      4,
      'Cantik. Semoga nanti ada pilihan ukuran yang lebih panjang.',
    ),
    _Contoh(
      'Hendra T.',
      3,
      'Bagus, tapi ada sedikit benang yang terangkat di bagian tepi.',
    ),
    _Contoh(
      'Wulan A.',
      3,
      'Warnanya agak berbeda dari foto, tapi kualitas tenunnya baik.',
    ),
    _Contoh('Fajar N.', 2, 'Kemasannya kurang tebal untuk barang semahal ini.'),
    _Contoh('Lisa H.', 2, 'Pengiriman terlambat beberapa hari tanpa kabar.'),
    _Contoh(
      'Irfan G.',
      1,
      'Ukurannya tidak sesuai kebutuhan saya. Sebaiknya ukuran ditulis lebih jelas.',
    ),
  ],
};

/// Dipakai kalau ada produk dengan kategori baru yang belum punya ulasan khusus.
const List<_Contoh> _contohUmum = [
  _Contoh(
    'Nadia R.',
    5,
    'Sesuai deskripsi dan kemasannya rapi. Pasti beli lagi!',
  ),
  _Contoh('Budi S.', 5, 'Kualitasnya bagus. Penjual ramah.'),
  _Contoh(
    'Rina M.',
    5,
    'Cocok banget buat oleh-oleh keluarga di perantauan. Terima kasih!',
  ),
  _Contoh(
    'Dedi K.',
    5,
    'Pengiriman cepat dan barang dalam kondisi baik. Recommended.',
  ),
  _Contoh('Sari W.', 4, 'Bagus, hanya pengirimannya agak lama dari estimasi.'),
  _Contoh(
    'Andre P.',
    4,
    'Kualitas oke, harga sebanding. Kemasan bisa lebih tebal.',
  ),
  _Contoh('Mega L.', 4, 'Sesuai harapan dan tidak mengecewakan.'),
  _Contoh('Hendra T.', 3, 'Lumayan. Sesuai harga, tapi tidak istimewa.'),
  _Contoh(
    'Wulan A.',
    3,
    'Barang sampai dengan baik, namun kurang sesuai ekspektasi saya.',
  ),
  _Contoh(
    'Fajar N.',
    2,
    'Kemasan sedikit penyok saat sampai, isinya masih aman.',
  ),
  _Contoh(
    'Lisa H.',
    2,
    'Pengiriman terlambat beberapa hari dan tidak ada kabar.',
  ),
  _Contoh('Irfan G.', 1, 'Kecewa, barang tidak sesuai ekspektasi.'),
];

/// Kategori produk dari daftar produk di dummy_data.dart.
String _kategoriDari(int id) {
  for (final p in daftarProduk) {
    if (p.id == id) return p.kategori;
  }
  return '';
}

/// Varian yang "dibeli" pengulas contoh, dipilih bergantian dari varian
/// yang memang ada di produk itu (lihat varian_produk.dart).
String? _varianContoh(int id, int urutan) {
  for (final p in daftarProduk) {
    if (p.id == id) {
      final daftar = daftarVarian(p);
      return daftar[(urutan + id) % daftar.length].label;
    }
  }
  return null;
}

/// Ulasan dari dokumen Firestore (null kalau datanya tidak lengkap).
Ulasan? _dariMap(String id, Map<String, dynamic> m) {
  final w = m['waktu'];
  final wb = m['waktuBalasan'];
  if (m['produkId'] is! num || m['bintang'] is! num || w is! num) return null;
  return Ulasan(
    produkId: (m['produkId'] as num).toInt(),
    nama: '${m['nama']}',
    bintang: (m['bintang'] as num).toInt(),
    komentar: '${m['komentar'] ?? ''}',
    waktu: DateTime.fromMillisecondsSinceEpoch(w.toInt()),
    varian: m['varian'] as String?,
    noPesanan: m['noPesanan'] as String?,
    uid: m['uid'] as String?,
    id: id,
    balasan: '${m['balasan'] ?? ''}',
    waktuBalasan: wb is num
        ? DateTime.fromMillisecondsSinceEpoch(wb.toInt())
        : null,
  );
}

class UlasanModel extends ChangeNotifier {
  UlasanModel._() {
    // Ulasan semua pembeli, diperbarui otomatis saat ada yang baru.
    FirebaseFirestore.instance.collection('ulasan').snapshots().listen((s) {
      _jauh
        ..clear()
        ..addAll(s.docs.map((d) => _dariMap(d.id, d.data())).nonNulls);
      notifyListeners();
    }, onError: (e) => debugPrint('ulasan: $e'));
  }
  static final UlasanModel instance = UlasanModel._();

  final List<Ulasan> _jauh = []; // ulasan pembeli di Firebase
  final List<Ulasan> _lokal = []; // ulasan tamu, hanya selama sesi
  List<Ulasan> get _baru => [..._jauh, ..._lokal];

  /// Dipanggil saat akun berganti: ulasan sesi tamu dibuang.
  void gantiAkun() {
    _lokal.clear();
    notifyListeners();
  }

  /// Ulasan contoh untuk satu produk (7 buah, bervariasi positif-negatif),
  /// diambil dari kumpulan ulasan kategori produk itu.
  List<Ulasan> _contoh(int id) {
    final pool = _contohPerKategori[_kategoriDari(id)] ?? _contohUmum;

    // Semua ulasan negatif (indeks 7 sampai 11) selalu ikut, sedangkan dua
    // ulasan positif (indeks 0 sampai 6) dibuang secara bergantian per produk
    // supaya isinya tidak sama persis antar produk satu kategori.
    final buang1 = (id * 3) % 7;
    final buang2 = (buang1 + 3 + (id % 3)) % 7;

    final hasil = <Ulasan>[];
    for (var i = 0; i < pool.length; i++) {
      if (i == buang1 || i == buang2) continue;
      final c = pool[i];
      hasil.add(
        Ulasan(
          produkId: id,
          nama: c.nama,
          bintang: c.bintang,
          komentar: c.komentar,
          varian: _varianContoh(id, i),
          waktu: DateTime(2026, 11, 8).subtract(Duration(days: i * 3 + id)),
        ),
      );
    }
    return hasil;
  }

  /// Sebaran bintang [1★..5★] termasuk ulasan dari pembeli.
  List<int> distribusi(int id) {
    final d = List<int>.from(_distribusiDasar[id] ?? const [0, 0, 0, 0, 0]);
    for (final u in _baru) {
      if (u.produkId == id) d[u.bintang - 1]++;
    }
    return d;
  }

  int jumlah(int id) => distribusi(id).fold(0, (a, b) => a + b);

  double rata(int id) {
    final d = distribusi(id);
    final n = d.fold(0, (a, b) => a + b);
    if (n == 0) return 0;
    var total = 0;
    for (var i = 0; i < 5; i++) {
      total += d[i] * (i + 1);
    }
    return total / n;
  }

  int terjualDasar(int id) => _terjualDasar[id] ?? 0;

  /// Semua ulasan teks, urut dari bintang tertinggi (positif) ke terendah.
  List<Ulasan> daftar(int id) {
    final semua = <Ulasan>[
      ..._baru.where((u) => u.produkId == id),
      ..._contoh(id),
    ];
    semua.sort((a, b) {
      final c = b.bintang.compareTo(a.bintang);
      return c != 0 ? c : b.waktu.compareTo(a.waktu);
    });
    return semua;
  }

  /// Ulasan pembeli untuk satu produk di satu pesanan (null kalau belum).
  Ulasan? ulasanDari(String noPesanan, int produkId) {
    for (final u in _baru) {
      if (u.noPesanan == noPesanan && u.produkId == produkId) return u;
    }
    return null;
  }

  /// Akun yang login: disimpan ke Firebase (langsung tampil lewat listener).
  /// Tamu: disimpan di memori selama sesi.
  void tambah(Ulasan u) {
    final no = u.noPesanan;
    if (no != null && ulasanDari(no, u.produkId) != null) return;

    final uid = AuthService.instance.uid;
    if (uid == null) {
      _lokal.add(u);
      notifyListeners();
      return;
    }

    FirebaseFirestore.instance
        .collection('ulasan')
        .doc('${no ?? u.waktu.millisecondsSinceEpoch}_${u.produkId}')
        .set({
          'uid': uid,
          'produkId': u.produkId,
          'nama': u.nama,
          'bintang': u.bintang,
          'komentar': u.komentar,
          'waktu': u.waktu.millisecondsSinceEpoch,
          'varian': u.varian,
          'noPesanan': no,
          // Untuk balasan penjual (Fase C).
          'umkmId': produkById(u.produkId)?.umkmId ?? '',
        })
        .catchError((e) => debugPrint('ulasan: $e'));
  }

  /// Pembeli mengubah bintang/komentar ulasannya sendiri.
  Future<void> ubah(
    Ulasan u, {
    required int bintang,
    required String komentar,
  }) async {
    if (u.id.isEmpty) {
      // Ulasan tamu (hanya di memori).
      final i = _lokal.indexOf(u);
      if (i != -1) {
        _lokal[i] = Ulasan(
          produkId: u.produkId,
          nama: u.nama,
          bintang: bintang,
          komentar: komentar.trim(),
          waktu: u.waktu,
          varian: u.varian,
          noPesanan: u.noPesanan,
        );
        notifyListeners();
      }
      return;
    }
    await FirebaseFirestore.instance.collection('ulasan').doc(u.id).update({
      'bintang': bintang,
      'komentar': komentar.trim(),
      'diubah': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Menghapus ulasan (pemiliknya sendiri atau admin).
  Future<void> hapus(Ulasan u) async {
    if (u.id.isEmpty) {
      _lokal.remove(u);
      notifyListeners();
      return;
    }
    await FirebaseFirestore.instance.collection('ulasan').doc(u.id).delete();
  }

  /// Penjual menghapus balasannya.
  Future<void> hapusBalasan(Ulasan u) async {
    if (u.id.isEmpty) return;
    await FirebaseFirestore.instance.collection('ulasan').doc(u.id).update({
      'balasan': '',
      'waktuBalasan': null,
    });
  }

  /// Ulasan asli pembeli untuk produk-produk satu UMKM (terbaru di atas).
  List<Ulasan> ulasanToko(String umkmId) {
    final hasil = _jauh
        .where((u) => produkById(u.produkId)?.umkmId == umkmId)
        .toList();
    hasil.sort((a, b) => b.waktu.compareTo(a.waktu));
    return hasil;
  }

  /// Penjual membalas ulasan. Pembeli dapat notifikasi.
  Future<void> balas(Ulasan u, String teks) async {
    final t = teks.trim();
    if (u.id.isEmpty) return;
    final sekarang = DateTime.now();
    await FirebaseFirestore.instance.collection('ulasan').doc(u.id).update({
      'balasan': t,
      'waktuBalasan': sekarang.millisecondsSinceEpoch,
    });
    final uid = u.uid;
    if (uid != null && t.isNotEmpty) {
      final p = produkById(u.produkId);
      await NotifikasiService.kirim(
        uid,
        Notifikasi(
          jenis: JenisNotifikasi.ulasan,
          judul: 'Ulasanmu dibalas',
          isi:
              '${p?.nama ?? 'Penjual'}: ${t.length > 90 ? '${t.substring(0, 90)}…' : t}',
          waktu: sekarang,
          umkmId: p?.umkmId,
        ),
      );
    }
  }
}
