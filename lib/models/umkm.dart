// =====================================================================
//  MODEL UMKM
//  Satu UMKM = satu toko mitra yang dagangannya terpilih (dikurasi)
//  untuk dijual di Warung Minang. Ada 6 UMKM, satu per kategori.
// =====================================================================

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

  /// Pertanyaan cepat di halaman chat, mis. "Tahan berapa lama?".
  final List<String> pertanyaanCepat;

  /// false = toko disembunyikan dari aplikasi (diatur admin).
  final bool aktif;

  /// Urutan tampil (kecil = lebih dulu).
  final int urutan;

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
    this.pertanyaanCepat = const ['Stok masih ada?', 'Kapan dikirim?'],
    this.aktif = true,
    this.urutan = 0,
  });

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
    pertanyaanCepat: ((m['pertanyaanCepat'] as List?) ?? const [])
        .map((e) => '$e')
        .toList(),
    aktif: m['aktif'] != false,
    urutan: (m['urutan'] as num?)?.toInt() ?? 0,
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
    'pertanyaanCepat': pertanyaanCepat,
    'aktif': aktif,
    'urutan': urutan,
  };
}
