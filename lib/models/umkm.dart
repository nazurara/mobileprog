// =====================================================================
//  MODEL UMKM
//  Satu UMKM = satu toko mitra yang dagangannya terpilih (dikurasi)
//  untuk dijual di Warung Minang. Ada 6 UMKM, satu per kategori.
// =====================================================================

/// Satu pasangan tanya-jawab untuk balasan otomatis di chat.
/// [kunci]: kata yang memicu jawaban ini saat pembeli mengetik sendiri
/// (mis. "awet" atau "kedaluwarsa" untuk "Tahan berapa lama?").
/// Di [jawab], tulisan {stok} diganti otomatis dengan stok terbaru.
class TanyaJawab {
  final String tanya;
  final String jawab;
  final List<String> kunci;

  const TanyaJawab(this.tanya, this.jawab, {this.kunci = const []});

  factory TanyaJawab.fromMap(Map<String, dynamic> m) => TanyaJawab(
    '${m['tanya'] ?? ''}',
    '${m['jawab'] ?? ''}',
    kunci: ((m['kunci'] as List?) ?? const []).map((e) => '$e').toList(),
  );

  Map<String, dynamic> toMap() => {
    'tanya': tanya,
    'jawab': jawab,
    'kunci': kunci,
  };

  /// Cocok kalau teks sama persis dengan pertanyaan, atau memuat kata kunci.
  bool cocok(String teks) {
    String bersih(String t) =>
        t.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
    final t = bersih(teks);
    if (t == bersih(tanya)) return true;
    final kata = t.split(RegExp(r'\s+')).toSet();
    return kunci.any((k) => k.contains(' ') ? t.contains(k) : kata.contains(k));
  }
}

class Umkm {
  final String id;
  final String nama;
  final String kota;
  final String kategori;
  final String deskripsi;

  /// Foto toko/produk unggulan (asset). Boleh kosong.
  final String foto;
  final String pemilik;
  final int tahunBerdiri;
  final bool terverifikasi;

  /// Balasan otomatis saat pembeli mengirim pesan pertama.
  final String pesanOtomatis;

  /// Pertanyaan cepat + jawaban otomatisnya (tampil sebagai tombol di chat).
  final List<TanyaJawab> tanyaJawab;

  /// Teks tombol pertanyaan cepat.
  List<String> get pertanyaanCepat => tanyaJawab.map((t) => t.tanya).toList();

  /// Jawaban otomatis untuk teks pembeli (null kalau tidak ada yang cocok).
  TanyaJawab? cariJawaban(String teks) {
    for (final t in tanyaJawab) {
      if (t.cocok(teks)) return t;
    }
    return null;
  }

  /// false = toko disembunyikan dari aplikasi (diatur admin).
  final bool aktif;

  /// Urutan tampil (kecil = lebih dulu).
  final int urutan;

  /// Foto profil/logo toko (bulat). Boleh kosong.
  final String logo;

  /// Toko offline: alamat lengkap, jam buka, dan titik peta.
  final String alamatToko;
  final String jamBuka;
  final double? lat;
  final double? lng;

  /// Jumlah barang terjual lewat aplikasi (ditambah saat penjual
  /// mengonfirmasi pesanan, dikurangi kalau pesanan dikemas lalu batal).
  final int terjual;

  bool get punyaLokasi => lat != null && lng != null;

  /// (Cadangan, belum dipakai) saklar balasan asisten.
  final bool balasAI;

  const Umkm({
    required this.id,
    required this.nama,
    required this.kota,
    required this.kategori,
    this.deskripsi = '',
    this.foto = '',
    this.pemilik = '',
    this.tahunBerdiri = 0,
    this.terverifikasi = true,
    this.pesanOtomatis =
        'Salamaik datang, sanak! Tinggalkan pertanyaan di sini, ya.',
    this.tanyaJawab = const [],
    this.aktif = true,
    this.urutan = 0,
    this.logo = '',
    this.alamatToko = '',
    this.jamBuka = '',
    this.lat,
    this.lng,
    this.terjual = 0,
    this.balasAI = true,
  });

  /// Data Firestore lama belum punya beberapa kolom (tanya-jawab, lokasi):
  /// isi yang kosong dengan milik data awal [a].
  Umkm lengkapiDari(Umkm a) => Umkm(
    id: id,
    nama: nama,
    kota: kota,
    kategori: kategori,
    deskripsi: deskripsi,
    foto: foto,
    pemilik: pemilik,
    tahunBerdiri: tahunBerdiri,
    terverifikasi: terverifikasi,
    pesanOtomatis: pesanOtomatis,
    tanyaJawab: tanyaJawab.isNotEmpty ? tanyaJawab : a.tanyaJawab,
    aktif: aktif,
    urutan: urutan,
    logo: logo,
    alamatToko: alamatToko.isNotEmpty ? alamatToko : a.alamatToko,
    jamBuka: jamBuka.isNotEmpty ? jamBuka : a.jamBuka,
    lat: lat ?? a.lat,
    lng: lng ?? a.lng,
    terjual: terjual,
    balasAI: balasAI,
  );

  /// "Bukittinggi • UMKM terkurasi"
  String get keterangan =>
      '$kota • ${terverifikasi ? 'UMKM terkurasi' : 'UMKM mitra'}';

  factory Umkm.fromMap(String id, Map<String, dynamic> m) => Umkm(
    id: id,
    nama: '${m['nama'] ?? ''}',
    kota: '${m['kota'] ?? ''}',
    kategori: '${m['kategori'] ?? ''}',
    deskripsi: '${m['deskripsi'] ?? ''}',
    foto: '${m['foto'] ?? ''}',
    pemilik: '${m['pemilik'] ?? ''}',
    tahunBerdiri: (m['tahunBerdiri'] as num?)?.toInt() ?? 0,
    terverifikasi: m['terverifikasi'] != false,
    pesanOtomatis: '${m['pesanOtomatis'] ?? ''}',
    tanyaJawab: ((m['tanyaJawab'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => TanyaJawab.fromMap(Map<String, dynamic>.from(e)))
        .where((t) => t.tanya.isNotEmpty)
        .toList(),
    aktif: m['aktif'] != false,
    urutan: (m['urutan'] as num?)?.toInt() ?? 0,
    logo: '${m['logo'] ?? ''}',
    alamatToko: '${m['alamatToko'] ?? ''}',
    jamBuka: '${m['jamBuka'] ?? ''}',
    lat: (m['lat'] as num?)?.toDouble(),
    lng: (m['lng'] as num?)?.toDouble(),
    terjual: (m['terjual'] as num?)?.toInt() ?? 0,
    balasAI: m['balasAI'] != false,
  );

  Map<String, dynamic> toMap() => {
    'nama': nama,
    'kota': kota,
    'kategori': kategori,
    'deskripsi': deskripsi,
    'foto': foto,
    'pemilik': pemilik,
    'tahunBerdiri': tahunBerdiri,
    'terverifikasi': terverifikasi,
    'pesanOtomatis': pesanOtomatis,
    'tanyaJawab': tanyaJawab.map((t) => t.toMap()).toList(),
    'aktif': aktif,
    'urutan': urutan,
    'logo': logo,
    'alamatToko': alamatToko,
    'jamBuka': jamBuka,
    'lat': ?lat,
    'lng': ?lng,
    'terjual': terjual,
    'balasAI': balasAI,
  };
}
