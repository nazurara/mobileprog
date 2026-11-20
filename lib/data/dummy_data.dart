import '../models/product.dart';

// =====================================================================
//  KATALOG PRODUK WARUNG MINANG
//  6 kategori, masing-masing dari 1 UMKM mitra (lihat umkm_data.dart).
//  Id lama (1-10) dipertahankan supaya data di Firebase tetap cocok.
//  Harga per ukuran/warna ada di pages/varian_produk.dart.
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

/// Produk yang tampil di "Paling dirindukan" (urut).
const List<int> idPalingDirindukan = [1, 4, 8, 12, 9, 13];

const List<Product> daftarProduk = [
  // ------------------------- KERIPIK -------------------------------
  Product(
    id: 1,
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

/// Cari produk berdasarkan id (null kalau tidak ada).
Product? produkById(int id) {
  for (final p in daftarProduk) {
    if (p.id == id) return p;
  }
  return null;
}
