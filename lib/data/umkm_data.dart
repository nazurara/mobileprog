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
    alamatToko: 'Jl. Perintis Kemerdekaan No. 12, Aur Tajungkang, Bukittinggi',
    jamBuka: 'Setiap hari, 08.00–20.00',
    lat: -0.3021,
    lng: 100.3741,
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
    tanyaJawab: [
      TanyaJawab(
        'Tahan berapa lama?',
        'Sanjai kami tahan sampai 60 hari kalau disimpan kering dan '
            'tertutup rapat. Setelah dibuka, sebaiknya habis dalam 1–2 '
            'minggu supaya tetap renyah.',
        kunci: ['tahan', 'awet', 'kedaluwarsa', 'expired', 'basi'],
      ),
      TanyaJawab(
        'Kapan dikirim?',
        'Pesanan yang dibayar sebelum pukul 14.00 WIB dikemas hari itu '
            'juga, lalu dikirim besok pagi dari Bukittinggi.',
        kunci: ['kirim', 'dikirim', 'pengiriman', 'sampai'],
      ),
      TanyaJawab(
        'Seberapa pedas?',
        'Sanjai Balado rasanya manis-pedas sedang. Kalau kurang suka '
            'pedas, Sanjai Original pilihan yang aman.',
        kunci: ['pedas', 'cabai', 'lado'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
  ),
  Umkm(
    id: 'rumah-rendang-amak',
    alamatToko: 'Jl. Soekarno-Hatta No. 45, Koto Nan Ompek, Payakumbuh',
    jamBuka: 'Senin–Sabtu, 08.00–18.00',
    lat: -0.2215,
    lng: 100.6331,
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
    tanyaJawab: [
      TanyaJawab(
        'Tahan berapa hari?',
        'Rendang tersegel tahan 30 hari di suhu ruang. Setelah dibuka, '
            'simpan di kulkas dan habiskan dalam 7 hari.',
        kunci: ['tahan', 'awet', 'kedaluwarsa', 'expired', 'basi'],
      ),
      TanyaJawab(
        'Bisa kirim luar pulau?',
        'Bisa, sanak. Rendang kering kami dikemas vakum, jadi aman '
            'dikirim ke seluruh Indonesia.',
        kunci: ['luar pulau', 'luar kota', 'jawa', 'kirim', 'pengiriman'],
      ),
      TanyaJawab(
        'Seberapa pedas?',
        'Pedasnya sedang, khas Payakumbuh. Masih bisa dinikmati yang '
            'kurang suka pedas.',
        kunci: ['pedas', 'cabai', 'lado'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
  ),
  Umkm(
    id: 'kawa-daun-aia-angek',
    alamatToko:
        'Jl. Raya Padang–Bukittinggi KM 82, Aia Angek, X Koto, Tanah Datar',
    jamBuka: 'Setiap hari, 07.00–21.00',
    lat: -0.4236,
    lng: 100.4003,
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
    tanyaJawab: [
      TanyaJawab(
        'Cara menyeduh?',
        'Seduh 1 sendok makan kawa daun dengan 250 ml air mendidih, '
            'diamkan 5 menit, lalu saring. Tambahkan gula aren kalau suka '
            'manis.',
        kunci: ['seduh', 'menyeduh', 'cara', 'buat'],
      ),
      TanyaJawab(
        'Mengandung kafein?',
        'Ya, kawa daun mengandung kafein, tapi lebih ringan daripada kopi '
            'biji.',
        kunci: ['kafein', 'kopi', 'begadang'],
      ),
      TanyaJawab(
        'Tahan berapa lama?',
        'Tahan 6 bulan dalam kemasan tertutup. Simpan jauh dari tempat '
            'lembap.',
        kunci: ['tahan', 'awet', 'kedaluwarsa', 'expired'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
  ),
  Umkm(
    id: 'kue-tradisi-uni-ema',
    alamatToko: 'Jl. Imam Bonjol No. 8, Kampung Pondok, Pariaman',
    jamBuka: 'Setiap hari, 08.00–17.00',
    lat: -0.6266,
    lng: 100.1178,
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
    tanyaJawab: [
      TanyaJawab(
        'Tahan berapa lama?',
        'Arai Pinang dan Karak Kaliang tahan 45–60 hari dalam wadah rapat. '
            'Bolu Kemojo lebih cepat, sekitar 5 hari.',
        kunci: ['tahan', 'awet', 'kedaluwarsa', 'expired', 'basi'],
      ),
      TanyaJawab(
        'Ada isi lain?',
        'Arai Pinang ada ukuran 200 g dan 400 g, Bolu Kemojo ada isi 12 '
            'dan isi 24.',
        kunci: ['isi', 'ukuran', 'gram', 'varian'],
      ),
      TanyaJawab(
        'Aman untuk anak?',
        'Aman, sanak. Tidak pedas dan tanpa pengawet. Perlu diingat, Arai '
            'Pinang dan Bolu Kemojo mengandung telur.',
        kunci: ['anak', 'alergi', 'telur', 'pengawet'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
  ),
  Umkm(
    id: 'tenun-puti-minang',
    alamatToko: 'Jorong Koto Tinggi, Nagari Pandai Sikek, X Koto, Tanah Datar',
    jamBuka: 'Senin–Sabtu, 09.00–17.00',
    lat: -0.3838,
    lng: 100.4155,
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
    tanyaJawab: [
      TanyaJawab(
        'Ada motif lain?',
        'Saat ini tersedia motif pucuk rabuang warna Marun dan Hitam. '
            'Motif lain bisa dipesan khusus, tanyakan di sini, ya.',
        kunci: ['motif', 'corak', 'warna'],
      ),
      TanyaJawab(
        'Berapa lama menenun?',
        'Satu helai songket ditenun dengan tangan sekitar 2–4 minggu, '
            'tergantung rumitnya motif. Karena itu stoknya terbatas.',
        kunci: ['menenun', 'tenun', 'pengerjaan', 'pesan khusus'],
      ),
      TanyaJawab(
        'Cara merawat?',
        'Cukup dicuci kering (dry clean), simpan terlipat dengan kertas '
            'minyak, dan hindari sinar matahari langsung.',
        kunci: ['rawat', 'merawat', 'cuci', 'simpan'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
  ),
  Umkm(
    id: 'pandan-lubuak',
    alamatToko: 'Jl. Sudirman No. 21, Lubuk Basung, Agam',
    jamBuka: 'Senin–Sabtu, 08.00–16.00',
    lat: -0.3264,
    lng: 100.0629,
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
    tanyaJawab: [
      TanyaJawab(
        'Ada ukuran lain?',
        'Ukuran standar 25 × 18 × 12 cm. Ukuran lain bisa dipesan khusus, '
            'pengerjaannya sekitar 1 minggu.',
        kunci: ['ukuran', 'besar', 'kecil', 'cm'],
      ),
      TanyaJawab(
        'Bisa pesan warna?',
        'Bisa. Selain Natural dan Merah, kami bisa membuat aksen hijau atau '
            'kuning untuk pesanan khusus.',
        kunci: ['warna', 'hijau', 'kuning', 'custom'],
      ),
      TanyaJawab(
        'Cara merawat?',
        'Bersihkan dengan lap kering dan simpan di tempat yang tidak lembap '
            'supaya anyaman awet.',
        kunci: ['rawat', 'merawat', 'bersih', 'jamur'],
      ),
      TanyaJawab(
        'Stok masih ada?',
        '{stok}',
        kunci: ['stok', 'ready', 'tersedia', 'habis', 'sisa'],
      ),
    ],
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
