import '../models/product.dart';
import '../services/katalog_service.dart';

// =====================================================================
//  KATALOG PRODUK WARUNG MINANG
//  6 kategori, masing-masing dari 1 UMKM mitra (lihat umkm_data.dart).
//  Id lama (1-10) dipertahankan supaya data di Firebase tetap cocok.
//  Katalog yang dipakai aplikasi = isi Firestore (KatalogService).
// =====================================================================

/// Urutan kategori di Beranda & Jelajah.
const List<String> daftarKategori = [
  'Keripik',
  'Makanan',
  'Minuman',
  'Camilan',
  'Pakaian',
  'Kerajinan',
];

/// Foto untuk lingkaran kategori di Beranda.
const Map<String, String> fotoKategori = {
  'Keripik': 'assets/images/produk_sanjai_balado.jpg',
  'Makanan': 'assets/images/produk_rendang_daging.jpg',
  'Minuman': 'assets/images/produk_kawa_daun.jpg',
  'Camilan': 'assets/images/produk_arai_pinang.jpg',
  'Pakaian': 'assets/images/produk_songket_pandai_sikek.jpg',
  'Kerajinan': 'assets/images/produk_anyaman_pandan.jpg',
};

/// DATA AWAL katalog. Dipakai saat Firestore belum berisi / belum
/// termuat, dan diunggah otomatis ke Firestore saat admin pertama kali
/// masuk (lihat services/katalog_service.dart). Setelah itu, ubah harga,
/// stok, dll. langsung di Firestore (atau nanti lewat panel admin/penjual).
const List<Product> daftarProdukAwal = [
  // ------------------------- KERIPIK -------------------------------
  Product(
    id: 1,
    varian: [
      Varian('250 g', 38000),
      Varian('500 g', 72000),
      Varian('1 kg', 138000),
      Varian('2 kg', 270000),
      Varian('5 kg', 650000),
    ],
    unggulan: true,
    urutan: 0,
    nama: 'Sanjai Balado',
    harga: 38000,
    kategori: 'Keripik',
    umkmId: 'dapur-uni-rani',
    gambar: 'assets/images/produk_sanjai_balado.jpg',
    satuan: '250 g',
    stok: 48,
    label: 'Resep turun-temurun',
    tagline: 'Renyahnya bikin pulang kampung.',
    deskripsi:
        'Irisan singkong pilihan digoreng tipis, lalu dibalut lado merah '
        'manis-pedas khas Bukittinggi. Dibuat harian oleh Uni Rani dengan '
        'resep keluarga. Rasa balado nan lamak, renyah sampai gigitan '
        'terakhir.',
    komposisi: 'Komposisi: singkong, cabai merah, gula, minyak, garam.',
    catatan: 'Tahan 60 hari • Simpan kering dan tertutup rapat.',
  ),
  Product(
    id: 2,
    varian: [
      Varian('250 g', 33000),
      Varian('500 g', 62000),
      Varian('1 kg', 118000),
      Varian('2 kg', 230000),
      Varian('5 kg', 560000),
    ],
    urutan: 1,
    nama: 'Sanjai Original',
    harga: 33000,
    kategori: 'Keripik',
    umkmId: 'dapur-uni-rani',
    gambar: 'assets/images/KeripikSanjaiOriginal.jpg',
    satuan: '250 g',
    stok: 40,
    label: 'Gurih tanpa pedas',
    tagline: 'Gurih sederhana, cocok untuk semua.',
    deskripsi:
        'Keripik singkong tipis rasa asin gurih tanpa bumbu pedas. Pilihan '
        'aman untuk anak-anak dan teman minum teh sore.',
    komposisi: 'Komposisi: singkong, minyak, garam, bawang putih.',
    catatan: 'Tahan 60 hari • Simpan kering dan tertutup rapat.',
  ),
  Product(
    id: 3,
    varian: [
      Varian('200 g', 27000),
      Varian('500 g', 64000),
      Varian('1 kg', 122000),
      Varian('2 kg', 238000),
    ],
    urutan: 2,
    nama: 'Kerupuk Jangek',
    harga: 27000,
    kategori: 'Keripik',
    umkmId: 'dapur-uni-rani',
    gambar: 'assets/images/KeripikJangek.jpg',
    satuan: '200 g',
    stok: 30,
    label: 'Teman sate & soto',
    tagline: 'Kriuk kulit, gurih nan khas.',
    deskripsi:
        'Kerupuk kulit sapi khas Minang yang mengembang renyah. Enak '
        'disantap bersama sate Padang, soto, atau sekadar camilan.',
    komposisi: 'Komposisi: kulit sapi, garam, bawang putih, minyak.',
    catatan: 'Tahan 90 hari • Simpan di wadah kedap udara.',
  ),

  // ------------------------- MAKANAN -------------------------------
  Product(
    id: 4,
    varian: [
      Varian('250 g', 85000),
      Varian('500 g', 165000),
      Varian('1 kg', 320000),
      Varian('2 kg', 630000),
    ],
    unggulan: true,
    urutan: 3,
    nama: 'Rendang Daging',
    harga: 85000,
    kategori: 'Makanan',
    umkmId: 'rumah-rendang-amak',
    gambar: 'assets/images/produk_rendang_daging.jpg',
    satuan: '250 g',
    stok: 24,
    label: 'Resep turun-temurun',
    tagline: 'Raso Amak, dari dapur kampung.',
    deskripsi:
        'Daging sapi dimasak perlahan bersama santan, lado, dan rempah '
        'pilihan hingga bumbu meresap pekat. Rendang kering khas Payakumbuh, '
        'gurih dan pedas sedang. Tinggal hangatkan, nikmati dengan nasi '
        'hangat.',
    komposisi: 'Komposisi: sapi, santan kelapa, cabai, rempah.',
    catatan: 'Tahan 30 hari tersegel • Simpan dingin setelah dibuka.',
  ),
  Product(
    id: 5,
    varian: [
      Varian('200 g', 70000),
      Varian('500 g', 170000),
      Varian('1 kg', 330000),
      Varian('2 kg', 650000),
    ],
    urutan: 4,
    nama: 'Dendeng Batokok',
    harga: 70000,
    kategori: 'Makanan',
    umkmId: 'rumah-rendang-amak',
    gambar: 'assets/images/DendengBatokok.jpg',
    satuan: '200 g',
    stok: 18,
    label: 'Dipukul, dibakar, dicabai',
    tagline: 'Tipis, gurih, pedasnya pas.',
    deskripsi:
        'Dendeng sapi yang dipukul tipis lalu dibakar, disiram cabai hijau '
        'khas Minang. Gurih, pedas, dan wangi asap.',
    komposisi: 'Komposisi: sapi, cabai hijau, bawang merah, garam.',
    catatan: 'Tahan 21 hari tersegel • Simpan dingin setelah dibuka.',
  ),

  // ------------------------- MINUMAN -------------------------------
  Product(
    id: 8,
    varian: [
      Varian('100 g', 28000),
      Varian('200 g', 52000),
      Varian('500 g', 125000),
      Varian('1 kg', 240000),
    ],
    unggulan: true,
    urutan: 5,
    nama: 'Kawa Daun',
    harga: 28000,
    kategori: 'Minuman',
    umkmId: 'kawa-daun-aia-angek',
    gambar: 'assets/images/produk_kawa_daun.jpg',
    satuan: '100 g',
    stok: 36,
    label: 'Seduhan khas Minang',
    tagline: 'Sehangat obrolan di lapau.',
    deskripsi:
        'Daun kopi pilihan disangrai perlahan dengan cara tradisional, '
        'menghasilkan aroma panggang yang lembut dan warna seduhan '
        'keemasan. Sajikan hangat di tempurung kelapa untuk suasana lapau '
        'di rumah sanak.',
    komposisi: 'Komposisi: 100% daun kopi sangrai. Mengandung kafein.',
    catatan: 'Seduh 1 sdm dengan 250 ml air panas • Tahan 6 bulan.',
  ),

  // ------------------------- CAMILAN -------------------------------
  Product(
    id: 12,
    varian: [
      Varian('200 g', 32000),
      Varian('400 g', 60000),
      Varian('1 kg', 145000),
      Varian('2 kg', 285000),
    ],
    unggulan: true,
    urutan: 6,
    nama: 'Arai Pinang',
    harga: 32000,
    kategori: 'Camilan',
    umkmId: 'kue-tradisi-uni-ema',
    gambar: 'assets/images/produk_arai_pinang.jpg',
    satuan: '200 g',
    stok: 42,
    label: 'Dibuat dengan tangan',
    tagline: 'Kriuk kecil, ceritanya panjang.',
    deskripsi:
        'Kue tradisional Pariaman dari tepung beras dan santan, dicetak '
        'satu per satu dengan motif beralur khas. Rasanya gurih ringan dan '
        'renyah. Kawan minum teh yang pas saat sanak bakumpua bersama '
        'keluarga.',
    komposisi: 'Komposisi: tepung beras, santan, telur, garam.',
    catatan: 'Mengandung telur • Tahan 45 hari dalam wadah rapat.',
  ),
  Product(
    id: 7,
    varian: [
      Varian('200 g', 28000),
      Varian('500 g', 66000),
      Varian('1 kg', 128000),
      Varian('2 kg', 250000),
    ],
    urutan: 7,
    nama: 'Karak Kaliang',
    harga: 28000,
    kategori: 'Camilan',
    umkmId: 'kue-tradisi-uni-ema',
    gambar: 'assets/images/KarakKaliang.png',
    satuan: '200 g',
    stok: 30,
    label: 'Bentuk angka delapan',
    tagline: 'Melingkar renyah, gurih bawang.',
    deskripsi:
        'Camilan renyah berbentuk melingkar seperti angka delapan, dengan '
        'rasa gurih bawang dan sedikit pedas. Teman minum teh yang pas.',
    komposisi: 'Komposisi: singkong, bawang putih, garam, minyak.',
    catatan: 'Tahan 60 hari • Simpan di wadah kedap udara.',
  ),
  Product(
    id: 6,
    varian: [
      Varian('Isi 12', 40000),
      Varian('Isi 24', 76000),
      Varian('Isi 36', 110000),
      Varian('Isi 48', 145000),
    ],
    urutan: 8,
    nama: 'Bolu Kemojo',
    harga: 40000,
    kategori: 'Camilan',
    umkmId: 'kue-tradisi-uni-ema',
    gambar: 'assets/images/BoluKemojo.png',
    satuan: 'isi 12',
    satuanStok: 'kotak',
    stok: 20,
    label: 'Lembut & harum pandan',
    tagline: 'Manis lembut, wangi pandan.',
    deskripsi:
        'Bolu berbentuk bunga kemboja dengan tekstur lembut dan aroma '
        'pandan. Dipanggang setiap pagi.',
    komposisi: 'Komposisi: tepung terigu, telur, gula, santan, pandan.',
    catatan: 'Mengandung telur • Tahan 5 hari di suhu ruang.',
  ),

  // ------------------------- PAKAIAN -------------------------------
  Product(
    id: 9,
    varian: [
      Varian('Marun', 475000),
      Varian('Hitam', 475000),
      Varian('Emas', 495000),
      Varian('Hijau Lumut', 475000),
      Varian('Biru Dongker', 475000),
    ],
    unggulan: true,
    urutan: 9,
    nama: 'Songket Pandai Sikek',
    harga: 475000,
    kategori: 'Pakaian',
    umkmId: 'tenun-puti-minang',
    gambar: 'assets/images/produk_songket_pandai_sikek.jpg',
    satuan: 'helai',
    satuanStok: 'helai',
    stok: 8,
    label: 'Tenun tangan lokal',
    tagline: 'Sehelai tenun, seuntai pusako.',
    deskripsi:
        'Songket tenun tangan perajin Pandai Sikek, berhias benang '
        'keemasan dengan motif pucuk rabuang yang melambangkan tumbuh dan '
        'berguna. Warna marun anggun untuk acara adat, hadiah, atau '
        'koleksi istimewa.',
    komposisi: 'Bahan: benang katun dan benang metalik • 200 × 90 cm.',
    catatan: 'Cuci kering • Hindari menjemur di bawah matahari langsung.',
  ),

  // ------------------------- KERAJINAN -----------------------------
  Product(
    id: 13,
    varian: [
      Varian('Natural', 125000),
      Varian('Merah', 125000),
      Varian('Hijau', 125000),
      Varian('Kuning', 125000),
      Varian('Set isi 3', 345000),
    ],
    unggulan: true,
    urutan: 10,
    nama: 'Anyaman Pandan',
    harga: 125000,
    kategori: 'Kerajinan',
    umkmId: 'pandan-lubuak',
    gambar: 'assets/images/produk_anyaman_pandan.jpg',
    satuan: 'buah',
    satuanStok: 'buah',
    stok: 15,
    label: 'Dianyam dengan tangan',
    tagline: 'Dari tangan lokal, untuk rumah.',
    deskripsi:
        'Kotak pandan dianyam rapat oleh perajin Agam, dengan tekstur alami '
        'dan aksen merah yang hangat. Cocok menyimpan pernak-pernik atau '
        'menjadi wadah hantaran. Tiap anyaman punya sentuhan unik.',
    komposisi: 'Bahan: pandan kering • Ukuran 25 × 18 × 12 cm.',
    catatan: 'Bersihkan dengan lap kering • Hindari tempat lembap.',
  ),
  Product(
    id: 10,
    varian: [
      Varian('Satuan', 15000),
      Varian('Isi 3', 42000),
      Varian('Isi 6', 80000),
      Varian('Isi 12', 150000),
      Varian('Isi 25', 300000),
    ],
    urutan: 11,
    nama: 'Gantungan Kunci Rumah Gadang',
    harga: 15000,
    kategori: 'Kerajinan',
    umkmId: 'pandan-lubuak',
    gambar: 'assets/images/MainanKunci.png',
    satuan: 'buah',
    satuanStok: 'buah',
    stok: 60,
    label: 'Suvenir mungil',
    tagline: 'Rumah gadang, dibawa ke mana-mana.',
    deskripsi:
        'Suvenir mini berbentuk Rumah Gadang dari kayu yang dicat rapi. '
        'Ringan, mudah dibawa, cocok untuk oleh-oleh rombongan.',
    komposisi: 'Bahan: kayu pulai, cat akrilik • Tinggi 5 cm.',
    catatan: 'Hindari terkena air terlalu lama.',
  ),
];

/// Produk aktif di katalog (dari Firestore, atau data awal kalau belum ada).
List<Product> get daftarProduk => KatalogService.instance.produk;

/// Produk untuk "Paling dirindukan" di Beranda.
List<Product> get produkUnggulan =>
    daftarProduk.where((p) => p.unggulan).toList();

/// Cari produk berdasarkan id, termasuk yang sedang nonaktif
/// (supaya isi keranjang/pesanan lama tetap terbaca). Null kalau tidak ada.
Product? produkById(int id) {
  for (final p in KatalogService.instance.semuaProduk) {
    if (p.id == id) return p;
  }
  return null;
}
