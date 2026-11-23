import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../models/umkm.dart';
import 'dummy_data.dart' show produkById;
import '../pages/app_shell.dart' show TabToko, bukaTab, tabToko;
import '../pages/varian_produk.dart';
import '../services/data_akun.dart';
import '../services/serialisasi.dart';
import '../widgets/minta_masuk.dart';
export 'pesanan_data.dart';

// =====================================================================
//  DATA KERANJANG, ALAMAT, VOUCHER, KURIR, PESANAN
//  (dipisah dari halaman supaya bisa dipakai di mana saja)
//   - CartModel     : keranjang, tersimpan per akun di Firebase
//   - Alamat        : alamat pengiriman
//   - Voucher       : kode potongan
//   - Kurir         : layanan kirim + ongkir per toko
//   - Pesanan       : lihat pesanan_data.dart (di-export dari sini)
// =====================================================================

// ---------------------------------------------------------------------
//  FORMAT
// ---------------------------------------------------------------------

/// Contoh: 35000 -> "Rp35.000"
String formatRupiah(int angka) => rupiah(angka);

const List<String> _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Contoh: "11 Nov 2026, 13.45"
String formatTanggal(DateTime d) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}, '
      '${dua(d.hour)}.${dua(d.minute)}';
}

/// Contoh: "20 Feb"
String formatTanggalPendek(DateTime d) => '${d.day} ${_bulan[d.month - 1]}';

/// Contoh: "09.41"
String formatJam(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

// ---------------------------------------------------------------------
//  KERANJANG
// ---------------------------------------------------------------------

class CartItem {
  final Product produk;

  /// Ukuran/warna yang dipilih (beserta harganya).
  final Varian varian;
  int jumlah;
  bool dipilih;

  CartItem({
    required this.produk,
    required this.varian,
    this.jumlah = 1,
    this.dipilih = true,
  });

  /// Produk yang sama dengan varian berbeda dianggap barang terpisah.
  String get kunci => '${produk.id}|${varian.label}';

  int get harga => varian.harga;
  int get subtotal => harga * jumlah;
  String get umkmId => produk.umkmId;
}

/// Mengelompokkan barang per UMKM (urutan sesuai kemunculan).
Map<String, List<CartItem>> kelompokPerUmkm(Iterable<CartItem> barang) {
  final hasil = <String, List<CartItem>>{};
  for (final b in barang) {
    hasil.putIfAbsent(b.umkmId, () => []).add(b);
  }
  return hasil;
}

class CartModel extends ChangeNotifier with DataAkun {
  CartModel._();
  static final CartModel instance = CartModel._();

  /// Batas pembelian per produk (per varian).
  static const int maksPerProduk = 20;

  final List<CartItem> _items = [];

  // ----- Simpan ke Firebase (lihat DataAkun) -----
  @override
  String get namaDok => 'keranjang';
  @override
  Map<String, dynamic> keMap() => {'item': _items.map(itemKeMap).toList()};
  @override
  void dariMap(Map<String, dynamic> d) {
    // Lewati barang yang sudah ada (mis. baru ditambah saat data dimuat).
    for (final i in daftarMap(d['item']).map(itemDariMap).nonNulls) {
      if (_cari(i.kunci) == -1) _items.add(i);
    }
  }

  @override
  void kosongkan() => _items.clear();

  List<CartItem> get items => List.unmodifiable(_items);
  bool get kosong => _items.isEmpty;

  /// Jumlah semua barang di keranjang (untuk badge).
  int get totalItem => _items.fold(0, (s, i) => s + i.jumlah);

  /// Barang yang dicentang.
  List<CartItem> get itemDipilih => _items.where((i) => i.dipilih).toList();
  int get jumlahDipilih => itemDipilih.fold(0, (s, i) => s + i.jumlah);
  int get totalDipilih => itemDipilih.fold(0, (s, i) => s + i.subtotal);
  bool get semuaDipilih => _items.isNotEmpty && _items.every((i) => i.dipilih);

  /// Barang per UMKM.
  Map<String, List<CartItem>> get perUmkm => kelompokPerUmkm(_items);

  int _cari(String kunci) => _items.indexWhere((i) => i.kunci == kunci);

  /// Posisi barang di keranjang (-1 kalau tidak ada). Untuk fitur batal hapus.
  int indeksDari(CartItem item) => _cari(item.kunci);

  /// Batas jumlah untuk satu produk/varian: stok (kalau ada) dan batas umum.
  /// Selalu memakai data katalog terbaru.
  int batas(Product p, [Varian? v]) {
    final terbaru = produkById(p.id) ?? p;
    final s = v == null ? terbaru.stok : terbaru.stokVarian(v);
    return s > 0 && s < maksPerProduk ? s : maksPerProduk;
  }

  /// Mengembalikan false kalau sudah mencapai batas pembelian.
  bool tambah(Product p, Varian v, {int jumlah = 1}) {
    final maks = batas(p, v);
    final kunci = '${p.id}|${v.label}';
    final idx = _cari(kunci);
    if (idx == -1) {
      _items.insert(
        0,
        CartItem(produk: p, varian: v, jumlah: jumlah > maks ? maks : jumlah),
      );
    } else {
      if (_items[idx].jumlah >= maks) return false;
      final baru = _items[idx].jumlah + jumlah;
      _items[idx].jumlah = baru > maks ? maks : baru;
    }
    notifyListeners();
    return true;
  }

  void kurang(CartItem item) {
    final idx = _cari(item.kunci);
    if (idx == -1) return;
    if (_items[idx].jumlah > 1) {
      _items[idx].jumlah--;
      notifyListeners();
    }
  }

  void toggle(CartItem item) {
    final idx = _cari(item.kunci);
    if (idx == -1) return;
    _items[idx].dipilih = !_items[idx].dipilih;
    notifyListeners();
  }

  void pilihSemua(bool nilai) {
    for (final i in _items) {
      i.dipilih = nilai;
    }
    notifyListeners();
  }

  /// Centang / hapus centang semua barang dari satu UMKM.
  void pilihToko(String umkmId, bool nilai) {
    for (final i in _items) {
      if (i.umkmId == umkmId) i.dipilih = nilai;
    }
    notifyListeners();
  }

  void hapus(CartItem item) {
    _items.removeWhere((i) => i.kunci == item.kunci);
    notifyListeners();
  }

  /// Mengembalikan barang yang tadi dihapus (tombol BATAL).
  void sisipkan(int index, CartItem item) {
    if (_cari(item.kunci) != -1) return;
    final pos = index > _items.length ? _items.length : index;
    _items.insert(pos, item);
    notifyListeners();
  }

  /// Menghapus semua barang yang dicentang.
  void hapusDipilih() {
    _items.removeWhere((i) => i.dipilih);
    notifyListeners();
  }
}

// ---------------------------------------------------------------------
//  ALAMAT
// ---------------------------------------------------------------------

class Alamat {
  final String nama;
  final String telp;
  final String provinsi;
  final String kota;
  final String kecamatan;
  final String kodePos;
  final String jalan;
  final String detail;
  final String label;

  const Alamat({
    required this.nama,
    required this.telp,
    required this.provinsi,
    required this.kota,
    required this.kecamatan,
    required this.kodePos,
    required this.jalan,
    this.detail = '',
    this.label = 'Rumah',
  });

  /// Seluruh alamat dalam satu kalimat.
  String get lengkap {
    final baris1 = detail.isEmpty ? jalan : '$jalan ($detail)';
    return '$baris1, $kecamatan, $kota, $provinsi, $kodePos';
  }

  /// "0812 •••• 2048"
  String get telpSamar {
    final t = telp.replaceAll(RegExp(r'\s'), '');
    if (t.length < 8) return telp;
    return '${t.substring(0, 4)} •••• ${t.substring(t.length - 4)}';
  }
}

/// Alamat yang diisi tamu di checkout (hanya selama sesi).
/// Akun yang login memakai alamat tersimpan di ProfilService.
Alamat? alamatSesi;

/// Dipanggil saat akun berganti supaya alamat sesi tidak terbawa.
void bersihkanAlamatSesi() => alamatSesi = null;

const List<String> daftarProvinsi = [
  'Aceh',
  'Sumatera Utara',
  'Sumatera Barat',
  'Riau',
  'Kepulauan Riau',
  'Jambi',
  'Sumatera Selatan',
  'Kepulauan Bangka Belitung',
  'Bengkulu',
  'Lampung',
  'DKI Jakarta',
  'Banten',
  'Jawa Barat',
  'Jawa Tengah',
  'DI Yogyakarta',
  'Jawa Timur',
  'Bali',
  'Nusa Tenggara Barat',
  'Nusa Tenggara Timur',
  'Kalimantan Barat',
  'Kalimantan Tengah',
  'Kalimantan Selatan',
  'Kalimantan Timur',
  'Kalimantan Utara',
  'Sulawesi Utara',
  'Gorontalo',
  'Sulawesi Tengah',
  'Sulawesi Barat',
  'Sulawesi Selatan',
  'Sulawesi Tenggara',
  'Maluku',
  'Maluku Utara',
  'Papua',
  'Papua Barat',
  'Papua Barat Daya',
  'Papua Selatan',
  'Papua Tengah',
  'Papua Pegunungan',
];

// ---------------------------------------------------------------------
//  VOUCHER
// ---------------------------------------------------------------------

class Voucher {
  final String kode;
  final String judul;
  final String syarat;
  final int minBelanja;
  final int potonganTetap;
  final bool gratisOngkir;
  final int maksimal;

  /// false = disembunyikan admin (tidak bisa dipakai).
  final bool aktif;

  const Voucher({
    required this.kode,
    required this.judul,
    required this.syarat,
    required this.minBelanja,
    this.potonganTetap = 0,
    this.gratisOngkir = false,
    this.maksimal = 0,
    this.aktif = true,
  });

  Map<String, dynamic> toMap() => {
    'judul': judul,
    'syarat': syarat,
    'minBelanja': minBelanja,
    'potonganTetap': potonganTetap,
    'gratisOngkir': gratisOngkir,
    'maksimal': maksimal,
    'aktif': aktif,
  };

  static Voucher fromMap(String kode, Map<String, dynamic> m) {
    int n(String k) => (m[k] as num?)?.toInt() ?? 0;
    return Voucher(
      kode: kode,
      judul: '${m['judul'] ?? kode}',
      syarat: '${m['syarat'] ?? ''}',
      minBelanja: n('minBelanja'),
      potonganTetap: n('potonganTetap'),
      gratisOngkir: m['gratisOngkir'] == true,
      maksimal: n('maksimal'),
      aktif: m['aktif'] != false,
    );
  }

  bool bisaDipakai(int subtotal) => subtotal >= minBelanja;

  /// Besar potongan untuk belanjaan [subtotal] dan ongkir [ongkir].
  int potongan(int subtotal, int ongkir) {
    if (!bisaDipakai(subtotal)) return 0;
    if (gratisOngkir) return ongkir < maksimal ? ongkir : maksimal;
    return potonganTetap;
  }
}

/// Voucher yang sedang berlaku (dari Firestore "voucher", diatur admin).
/// Kalau koleksi masih kosong/gagal dimuat, voucher bawaan yang dipakai.
List<Voucher> get daftarVoucher => VoucherService.instance.berlaku;

/// Voucher bawaan (dipakai sebelum admin mengatur voucher sendiri).
const List<Voucher> voucherBawaan = [
  Voucher(
    kode: 'RANTAU10',
    judul: 'Hemat Rp10.000 untuk sanak',
    syarat: 'Min. belanja Rp50.000',
    minBelanja: 50000,
    potonganTetap: 10000,
  ),
  Voucher(
    kode: 'ONGKIRMINANG',
    judul: 'Gratis ongkir s.d. Rp20.000',
    syarat: 'Min. belanja Rp150.000',
    minBelanja: 150000,
    gratisOngkir: true,
    maksimal: 20000,
  ),
];

class VoucherService extends ChangeNotifier {
  VoucherService._() {
    FirebaseFirestore.instance.collection('voucher').snapshots().listen((s) {
      _dariServer = s.docs.map((d) => Voucher.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.minBelanja.compareTo(b.minBelanja));
      notifyListeners();
    }, onError: (Object e) => debugPrint('voucher: $e'));
  }
  static final VoucherService instance = VoucherService._();

  /// null = belum dimuat.
  List<Voucher>? _dariServer;

  /// Semua voucher (termasuk yang nonaktif) untuk panel admin.
  List<Voucher> get semua => _dariServer ?? const [];

  /// true kalau admin belum pernah menyimpan voucher.
  bool get masihBawaan => _dariServer == null || _dariServer!.isEmpty;

  List<Voucher> get berlaku =>
      masihBawaan ? voucherBawaan : _dariServer!.where((v) => v.aktif).toList();

  static CollectionReference<Map<String, dynamic>> get koleksi =>
      FirebaseFirestore.instance.collection('voucher');

  static Future<void> simpan(Voucher v) => koleksi.doc(v.kode).set(v.toMap());
  static Future<void> hapus(String kode) => koleksi.doc(kode).delete();

  /// Menyalin voucher bawaan ke Firestore supaya bisa diubah admin.
  static Future<void> salinBawaan() async {
    final batch = FirebaseFirestore.instance.batch();
    for (final v in voucherBawaan) {
      batch.set(koleksi.doc(v.kode), v.toMap());
    }
    await batch.commit();
  }
}

// ---------------------------------------------------------------------
//  KURIR & ONGKIR (per toko)
// ---------------------------------------------------------------------

class Kurir {
  final String nama;
  final String estimasi;

  /// Tambahan/potongan dari ongkir dasar.
  final int selisih;

  /// Lama perkiraan tiba (hari, paling lama).
  final int hari;

  const Kurir(this.nama, this.estimasi, this.selisih, this.hari);
}

const List<Kurir> daftarKurir = [
  Kurir('Hemat', '4–5 hari', -3000, 5),
  Kurir('Reguler', '2–3 hari', 0, 3),
  Kurir('Kilat', '1 hari', 10000, 1),
];

Kurir kurirDariNama(String nama) => daftarKurir.firstWhere(
  (k) => nama.startsWith(k.nama),
  orElse: () => daftarKurir[1],
);

/// Ongkir dasar dari kota UMKM ke alamat sanak (tarif contoh).
const Map<String, int> _ongkirKota = {
  'Pariaman': 10000,
  'Bukittinggi': 12000,
  'Agam': 13000,
  'Tanah Datar': 15000,
  'Payakumbuh': 18000,
};

int ongkirToko(Umkm umkm, Kurir kurir) =>
    (_ongkirKota[umkm.kota] ?? 15000) + kurir.selisih;

// ---------------------------------------------------------------------
//  AKSI YANG DIPAKAI BANYAK HALAMAN
// ---------------------------------------------------------------------

/// Masukkan produk ke keranjang lalu tampilkan notifikasi + tombol LIHAT.
/// [varian] null = buka form pilihan dulu.
Future<void> tambahKeKeranjang(
  BuildContext context,
  Product produk, {
  Varian? varian,
  int jumlah = 1,
}) async {
  // Tamu: minta masuk dulu sebelum belanja.
  if (!await pastikanMasuk(context, alasan: 'menambah ke keranjang')) return;
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final cart = CartModel.instance;

  if (produk.habis || (varian != null && produk.habisVarian(varian))) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Maaf, ${produk.nama} sedang habis')),
      );
    return;
  }

  var v = varian;
  var n = jumlah;
  if (v == null) {
    final pilihan = await tampilkanFormVarian(context, produk);
    if (pilihan == null) return;
    v = pilihan.varian;
    n = pilihan.jumlah;
  }

  final berhasil = cart.tambah(produk, v, jumlah: n);
  messenger.hideCurrentSnackBar();

  if (!berhasil) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Sudah mencapai batas ${cart.batas(produk, v)} per produk',
        ),
      ),
    );
    return;
  }

  messenger.showSnackBar(
    SnackBar(
      content: Text('${produk.nama} (${v.label}) masuk keranjang'),
      duration: const Duration(seconds: 3),
      persist: false,
      action: SnackBarAction(
        label: 'LIHAT',
        onPressed: () {
          navigator.popUntil((r) => r.isFirst);
          tabToko.value = TabToko.keranjang;
        },
      ),
    ),
  );
}

/// Ikon keranjang + badge jumlah barang, untuk ditaruh di AppBar.
class TombolKeranjang extends StatelessWidget {
  const TombolKeranjang({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartModel.instance,
      builder: (context, _) {
        final jumlah = CartModel.instance.totalItem;
        return IconButton(
          tooltip: 'Keranjang',
          onPressed: () => bukaTab(context, TabToko.keranjang),
          icon: Badge(
            isLabelVisible: jumlah > 0,
            label: Text('$jumlah'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
        );
      },
    );
  }
}
