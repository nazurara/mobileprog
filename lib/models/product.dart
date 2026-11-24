import 'package:flutter/material.dart';

// =====================================================================
//  MODEL PRODUK & VARIAN
//  Data produk sekarang disimpan di Firestore (koleksi "produk",
//  id dokumen = id produk). Setiap produk milik satu UMKM (umkmId),
//  jadi nanti penjual hanya bisa mengubah produk tokonya sendiri.
// =====================================================================

/// Satu pilihan ukuran/warna lengkap dengan harganya.
/// [stok] null = varian ini memakai stok produk (stok bersama).
class Varian {
  final String label;
  final int harga;
  final int? stok;

  const Varian(this.label, this.harga, {this.stok});

  Varian denganStok(int? baru) => Varian(label, harga, stok: baru);

  Map<String, dynamic> toMap() => {
    'label': label,
    'harga': harga,
    'stok': ?stok,
  };
}

class Product {
  final int id;
  final String nama;

  /// Harga mulai (varian termurah).
  final int harga;
  final String kategori;
  final String deskripsi;

  /// Path asset ("assets/images/...") atau URL foto ("https://...").
  final String gambar;

  /// Id UMKM pemilik produk (koleksi "umkm").
  final String umkmId;

  /// Pilihan ukuran/warna. Kosong = satu pilihan "Standar".
  final List<Varian> varian;

  /// Satuan jual: "250 g", "helai", "buah". Ditampilkan "/ 250 g".
  final String satuan;

  /// Satuan stok: "bungkus", "helai", "buah".
  final String satuanStok;
  final int stok;

  /// Label kecil di atas foto detail, mis. "Resep turun-temurun".
  final String label;

  /// Judul pendek di detail, mis. "Renyahnya bikin pulang kampung."
  final String tagline;

  /// Baris kecil: komposisi/bahan dan cara simpan.
  final String komposisi;
  final String catatan;

  /// false = disembunyikan dari katalog (diatur admin/penjual).
  final bool aktif;

  /// true = tampil di "Paling dirindukan" (Beranda).
  final bool unggulan;

  /// Urutan tampil (kecil = lebih dulu).
  final int urutan;

  /// Terjual lewat aplikasi (semua pembeli), ditambah saat penjual
  /// mengonfirmasi pesanan.
  final int terjual;

  const Product({
    required this.id,
    required this.nama,
    required this.harga,
    required this.kategori,
    required this.deskripsi,
    required this.umkmId,
    this.gambar = '',
    this.varian = const [],
    this.satuan = '',
    this.satuanStok = 'bungkus',
    this.stok = 0,
    this.label = '',
    this.tagline = '',
    this.komposisi = '',
    this.catatan = '',
    this.aktif = true,
    this.unggulan = false,
    this.urutan = 0,
    this.terjual = 0,
  });

  /// Contoh: 38000 -> "Rp38.000" (tanpa spasi, sesuai desain).
  String get hargaRupiah => rupiah(harga);

  bool get habis => stok <= 0;

  /// true kalau setiap varian punya stok sendiri.
  bool get stokPerVarian =>
      varian.isNotEmpty && varian.every((v) => v.stok != null);

  /// Stok untuk satu varian (dicari dari labelnya). Kalau stok tidak
  /// dipisah per varian, yang dipakai stok produk.
  int stokVarian(Varian v) {
    if (!stokPerVarian) return stok;
    for (final x in varian) {
      if (x.label == v.label) return x.stok ?? 0;
    }
    return 0;
  }

  bool habisVarian(Varian v) => stokVarian(v) <= 0;

  IconData get ikon => ikonKategori(kategori);

  // ----- Firestore -----

  factory Product.fromMap(String docId, Map<String, dynamic> m) {
    String s(String k, [String bawaan = '']) => '${m[k] ?? bawaan}';
    int n(String k) => (m[k] as num?)?.toInt() ?? 0;

    final varian = ((m['varian'] as List?) ?? const [])
        .whereType<Map>()
        .map(
          (v) => Varian(
            '${v['label'] ?? ''}',
            (v['harga'] as num?)?.toInt() ?? 0,
            stok: (v['stok'] as num?)?.toInt(),
          ),
        )
        .where((v) => v.label.isNotEmpty)
        .toList();

    // Stok per varian -> stok produk = jumlah semua varian.
    final perVarian = varian.isNotEmpty && varian.every((v) => v.stok != null);
    final totalStok = perVarian
        ? varian.fold<int>(0, (s, v) => s + (v.stok ?? 0))
        : n('stok');

    // Harga mulai = varian termurah (kalau ada varian).
    var harga = n('harga');
    for (final v in varian) {
      if (harga == 0 || v.harga < harga) harga = v.harga;
    }

    return Product(
      id: int.tryParse(docId) ?? n('id'),
      nama: s('nama'),
      harga: harga,
      kategori: s('kategori'),
      deskripsi: s('deskripsi'),
      umkmId: s('umkmId'),
      gambar: s('gambar'),
      varian: varian,
      satuan: s('satuan'),
      satuanStok: s('satuanStok', 'bungkus'),
      stok: totalStok,
      label: s('label'),
      tagline: s('tagline'),
      komposisi: s('komposisi'),
      catatan: s('catatan'),
      aktif: m['aktif'] != false,
      unggulan: m['unggulan'] == true,
      urutan: n('urutan'),
      terjual: n('terjual'),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'kategori': kategori,
    'deskripsi': deskripsi,
    'umkmId': umkmId,
    'gambar': gambar,
    'varian': varian.map((v) => v.toMap()).toList(),
    'satuan': satuan,
    'satuanStok': satuanStok,
    'stok': stok,
    'label': label,
    'tagline': tagline,
    'komposisi': komposisi,
    'catatan': catatan,
    'aktif': aktif,
    'unggulan': unggulan,
    'urutan': urutan,
    'terjual': terjual,
  };
}

/// Format rupiah tanpa spasi: 38000 -> "Rp38.000".
String rupiah(int angka) {
  final teks = angka.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => '.',
  );
  return 'Rp$teks';
}

IconData ikonKategori(String kategori) {
  switch (kategori) {
    case 'Keripik':
      return Icons.cookie_outlined;
    case 'Makanan':
      return Icons.rice_bowl_outlined;
    case 'Minuman':
      return Icons.local_cafe_outlined;
    case 'Camilan':
      return Icons.bakery_dining_outlined;
    case 'Pakaian':
      return Icons.checkroom_outlined;
    case 'Kerajinan':
      return Icons.shopping_basket_outlined;
    default:
      return Icons.shopping_bag_outlined;
  }
}
