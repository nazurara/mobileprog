import 'package:flutter/material.dart';

// =====================================================================
//  MODEL PRODUK
//  Setiap produk sekarang milik satu UMKM (lihat umkmId dan
//  data/umkm_data.dart). Id tetap angka supaya keranjang, favorit,
//  pesanan, dan ulasan yang sudah tersimpan di Firebase tetap terbaca.
// =====================================================================

class Product {
  final int id;
  final String nama;

  /// Harga mulai (varian termurah). Harga per varian ada di varian_produk.dart.
  final int harga;
  final String kategori;
  final String deskripsi;

  /// Path gambar asset. Kalau kosong, tampil ikon kategori.
  final String gambar;

  /// Id UMKM pemilik produk (lihat data/umkm_data.dart).
  final String umkmId;

  /// Satuan jual: "250 g", "helai", "buah", dst. Ditampilkan "/ 250 g".
  final String satuan;

  /// Satuan stok: "bungkus", "helai", "buah".
  final String satuanStok;
  final int stok;

  /// Label kecil di atas foto detail, mis. "Resep turun-temurun".
  final String label;

  /// Judul pendek di halaman detail, mis. "Renyahnya bikin pulang kampung."
  final String tagline;

  /// Baris kecil: komposisi/bahan dan cara simpan.
  final String komposisi;
  final String catatan;

  const Product({
    required this.id,
    required this.nama,
    required this.harga,
    required this.kategori,
    required this.deskripsi,
    required this.umkmId,
    this.gambar = '',
    this.satuan = '',
    this.satuanStok = 'bungkus',
    this.stok = 0,
    this.label = '',
    this.tagline = '',
    this.komposisi = '',
    this.catatan = '',
  });

  /// Contoh: 35000 -> "Rp38.000" (tanpa spasi, sesuai desain).
  String get hargaRupiah => rupiah(harga);

  bool get habis => stok <= 0;

  IconData get ikon => ikonKategori(kategori);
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
