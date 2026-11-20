import '../models/product.dart';
import '../models/umkm.dart';
import '../services/katalog_service.dart';
import 'dummy_data.dart';

// =====================================================================
//  DATA 6 UMKM MITRA (satu per kategori)
//  Mau ganti nama toko, kota, atau balasan otomatis? Ubah di sini.
//  Id UMKM dipakai oleh produk (Product.umkmId) di dummy_data.dart.
// =====================================================================

/// DATA AWAL 6 UMKM. Diunggah otomatis ke Firestore (koleksi "umkm")
/// saat admin pertama kali masuk. Setelah itu yang dipakai = isi Firestore.
const List<Umkm> daftarUmkmAwal = [
  Umkm(
    id: 'dapur-uni-rani',
    urutan: 0,
    nama: 'Dapur Uni Rani',
    kota: 'Bukittinggi',
    kategori: 'Keripik',
    pemilik: 'Uni Rani',
    tahunBerdiri: 2009,
    foto: 'assets/images/produk_sanjai_balado.jpg',
    deskripsi:
        'Dapur rumahan di Bukittinggi yang menggoreng sanjai setiap hari '
        'dengan resep keluarga tiga generasi.',
    pesanOtomatis:
        'Salamaik datang, sanak! 👋\n\nSanjai kami digoreng harian di '
        'Bukittinggi. Tinggalkan pertanyaan di sini, ya. Uni akan membalas '
        'saat kembali.',
    pertanyaanCepat: ['Tahan berapa lama?', 'Kapan dikirim?'],
  ),
  Umkm(
    id: 'rumah-rendang-amak',
    urutan: 1,
    nama: 'Rumah Rendang Amak',
    kota: 'Payakumbuh',
    kategori: 'Makanan',
    pemilik: 'Amak Nurlela',
    tahunBerdiri: 2012,
    foto: 'assets/images/produk_rendang_daging.jpg',
    deskripsi:
        'Rendang dimasak berjam-jam di atas tungku, seperti di dapur kampung '
        'Payakumbuh.',
    pesanOtomatis:
        'Salamaik datang, sanak! Pesanan rendang sanak akan kami siapkan '
        'dengan sepenuh hati. Ada yang ingin ditanyakan?',
    pertanyaanCepat: ['Tahan berapa hari?', 'Bisa kirim luar pulau?'],
  ),
  Umkm(
    id: 'kawa-daun-aia-angek',
    urutan: 2,
    nama: 'Kawa Daun Aia Angek',
    kota: 'Tanah Datar',
    kategori: 'Minuman',
    pemilik: 'Pak Zulkifli',
    tahunBerdiri: 2015,
    foto: 'assets/images/produk_kawa_daun.jpg',
    deskripsi:
        'Daun kopi pilihan dari kebun Aia Angek, disangrai perlahan dengan '
        'cara tradisional.',
    pesanOtomatis:
        'Salamaik datang, sanak! Kawa daun bisa diseduh panas atau dingin. '
        'Silakan tanya cara menyeduhnya.',
    pertanyaanCepat: ['Cara menyeduh?', 'Mengandung kafein?'],
  ),
  Umkm(
    id: 'kue-tradisi-uni-ema',
    urutan: 3,
    nama: 'Kue Tradisi Uni Ema',
    kota: 'Pariaman',
    kategori: 'Camilan',
    pemilik: 'Uni Ema',
    tahunBerdiri: 2011,
    foto: 'assets/images/produk_arai_pinang.jpg',
    deskripsi:
        'Kue-kue tradisional Pariaman yang dicetak satu per satu dengan '
        'tangan.',
    pesanOtomatis:
        'Salamaik datang, sanak! Kue kami dikemas rapat supaya tetap renyah '
        'sampai tujuan.',
    pertanyaanCepat: ['Tahan berapa lama?', 'Ada isi lain?'],
  ),
  Umkm(
    id: 'tenun-puti-minang',
    urutan: 4,
    nama: 'Tenun Puti Minang',
    kota: 'Tanah Datar',
    kategori: 'Pakaian',
    pemilik: 'Puti Asmara',
    tahunBerdiri: 2008,
    foto: 'assets/images/produk_songket_pandai_sikek.jpg',
    deskripsi:
        'Kelompok penenun Pandai Sikek yang menjaga motif songket warisan '
        'nenek moyang.',
    pesanOtomatis:
        'Salamaik datang, sanak! Silakan tanya pilihan motif dan warna '
        'songketnya.',
    pertanyaanCepat: ['Ada motif lain?', 'Berapa lama menenun?'],
  ),
  Umkm(
    id: 'pandan-lubuak',
    urutan: 5,
    nama: 'Pandan Lubuak',
    kota: 'Agam',
    kategori: 'Kerajinan',
    pemilik: 'Ibu Yusnimar',
    tahunBerdiri: 2014,
    foto: 'assets/images/produk_anyaman_pandan.jpg',
    deskripsi:
        'Perajin anyaman pandan di Agam. Setiap anyaman punya sentuhan unik '
        'dari tangan perajinnya.',
    pesanOtomatis:
        'Salamaik datang, sanak! Ukuran anyaman bisa dilihat di deskripsi. '
        'Mau tanya warna lain?',
    pertanyaanCepat: ['Ada ukuran lain?', 'Bisa pesan warna?'],
  ),
];

/// UMKM aktif (dari Firestore, atau data awal kalau belum ada).
List<Umkm> get daftarUmkm => KatalogService.instance.umkm;

/// Cari UMKM berdasarkan id (termasuk yang nonaktif).
Umkm umkmById(String id) {
  for (final u in KatalogService.instance.semuaUmkm) {
    if (u.id == id) return u;
  }
  return Umkm(
    id: id,
    nama: 'UMKM Minang',
    kota: 'Sumatera Barat',
    kategori: '',
  );
}

/// UMKM untuk satu kategori.
Umkm? umkmKategori(String kategori) {
  for (final u in daftarUmkm) {
    if (u.kategori == kategori) return u;
  }
  return null;
}

/// Semua produk aktif milik satu UMKM.
List<Product> produkUmkm(String umkmId) =>
    daftarProduk.where((p) => p.umkmId == umkmId).toList();

extension ProdukUmkmX on Product {
  /// UMKM pemilik produk ini.
  Umkm get umkm => umkmById(umkmId);
}
