import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/keranjang_data.dart';
import '../data/umkm_data.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'alamat_form_page.dart';
import 'app_shell.dart' show TabToko, bukaTab;
import 'lacak_pesanan_page.dart';

// =====================================================================
//  CHECKOUT
//  Alamat, kiriman per UMKM (ongkir masing-masing), metode bayar,
//  voucher, rincian pembayaran, lalu "Bayar sekarang".
// =====================================================================

class _MetodeBayar {
  final String nama;
  final String ket;
  final String kode; // teks kecil di kotak logo
  final bool virtualAccount;
  final bool cod;

  const _MetodeBayar(
    this.nama,
    this.ket,
    this.kode, {
    this.virtualAccount = false,
    this.cod = false,
  });
}

const List<_MetodeBayar> _daftarBayar = [
  _MetodeBayar(
    'BRI Virtual Account',
    'Verifikasi otomatis',
    'BRI',
    virtualAccount: true,
  ),
  _MetodeBayar(
    'BNI Virtual Account',
    'Verifikasi otomatis',
    'BNI',
    virtualAccount: true,
  ),
  _MetodeBayar(
    'BSI Virtual Account',
    'Verifikasi otomatis',
    'BSI',
    virtualAccount: true,
  ),
  _MetodeBayar('QRIS', 'Bayar lewat aplikasi bank/e-wallet apa pun', 'QR'),
  _MetodeBayar('E-Wallet', 'DANA, OVO, GoPay, ShopeePay', 'EW'),
  _MetodeBayar(
    'Bayar di tempat (COD)',
    'Bayar tunai saat paket tiba',
    'COD',
    cod: true,
  ),
];

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const int _biayaLayanan = 4000;

  late final List<CartItem> _barang;
  late final Map<String, List<CartItem>> _kiriman;

  // Akun login: alamat utama tersimpan. Tamu: alamat sesi.
  Alamat? _alamat = AuthService.instance.sudahLogin
      ? ProfilService.instance.alamatUtama
      : alamatSesi;
  Voucher? _voucher;
  Kurir _kurir = daftarKurir[1];
  int _bayar = 0;
  bool _memproses = false;

  @override
  void initState() {
    super.initState();
    // Salinan barang yang dicentang di keranjang.
    _barang = CartModel.instance.itemDipilih
        .map(
          (i) => CartItem(produk: i.produk, varian: i.varian, jumlah: i.jumlah),
        )
        .toList();
    _kiriman = kelompokPerUmkm(_barang);
    // Pasang otomatis voucher pertama yang memenuhi syarat.
    for (final v in daftarVoucher) {
      if (v.bisaDipakai(_subtotal)) {
        _voucher = v;
        break;
      }
    }
  }

  int get _jumlahBarang => _barang.fold(0, (s, i) => s + i.jumlah);
  int get _subtotal => _barang.fold(0, (s, i) => s + i.subtotal);
  Map<String, int> get _ongkirPerToko => {
    for (final id in _kiriman.keys) id: ongkirToko(umkmById(id), _kurir),
  };
  int get _ongkir => _ongkirPerToko.values.fold(0, (a, b) => a + b);
  int get _diskon => _voucher?.potongan(_subtotal, _ongkir) ?? 0;
  int get _total => _subtotal + _ongkir + _biayaLayanan - _diskon;

  // ----- Aksi -----

  Future<void> _ubahAlamat() async {
    final hasil = await Navigator.push<Alamat>(
      context,
      MaterialPageRoute(builder: (_) => AlamatFormPage(awal: _alamat)),
    );
    if (hasil == null || !mounted) return;
    if (AuthService.instance.sudahLogin) {
      ProfilService.instance.simpanDariCheckout(hasil);
    } else {
      alamatSesi = hasil;
    }
    setState(() => _alamat = hasil);
  }

  Future<void> _pilihKurir() async {
    final hasil = await _lembarPilihan<Kurir>(
      judul: 'Pilih pengiriman',
      pilihan: daftarKurir,
      terpilih: _kurir,
      teks: (k) => '${k.nama} • ${k.estimasi}',
      ket: (k) =>
          'Ongkir ${_kiriman.length} toko: '
          '${formatRupiah(_kiriman.keys.fold(0, (s, id) => s + ongkirToko(umkmById(id), k)))}',
    );
    if (hasil != null) setState(() => _kurir = hasil);
  }

  Future<void> _pilihBayar() async {
    final hasil = await _lembarPilihan<_MetodeBayar>(
      judul: 'Metode pembayaran',
      pilihan: _daftarBayar,
      terpilih: _daftarBayar[_bayar],
      teks: (m) => m.nama,
      ket: (m) => m.ket,
    );
    if (hasil != null) setState(() => _bayar = _daftarBayar.indexOf(hasil));
  }

  Future<void> _pilihVoucher() async {
    // Indeks voucher; indeks terakhir = "tanpa voucher".
    final daftar = daftarVoucher;
    final n = daftar.length;
    Voucher? v(int i) => i < n ? daftar[i] : null;
    final idx = daftar.indexWhere((x) => x.kode == _voucher?.kode);
    final hasil = await _lembarPilihan<int>(
      judul: 'Voucher sanak',
      pilihan: List.generate(n + 1, (i) => i),
      terpilih: idx == -1 ? n : idx,
      teks: (i) =>
          v(i) == null ? 'Tanpa voucher' : '${v(i)!.kode} • ${v(i)!.judul}',
      ket: (i) {
        final x = v(i);
        if (x == null) return 'Lepas voucher yang terpasang';
        return x.bisaDipakai(_subtotal)
            ? x.syarat
            : '${x.syarat} (belum memenuhi)';
      },
      aktif: (i) => v(i)?.bisaDipakai(_subtotal) ?? true,
    );
    if (hasil == null || !mounted) return;
    setState(() => _voucher = v(hasil));
  }

  /// Lembar bawah berisi pilihan (kurir, metode bayar, voucher).
  /// Mengembalikan pilihan, atau null kalau ditutup tanpa memilih.
  Future<T?> _lembarPilihan<T>({
    required String judul,
    required List<T> pilihan,
    required T terpilih,
    required String Function(T) teks,
    required String Function(T) ket,
    bool Function(T)? aktif,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(judul, style: Huruf.judul(ctx, 22)),
                const SizedBox(height: 12),
                for (final p in pilihan)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Opacity(
                      opacity: (aktif?.call(p) ?? true) ? 1 : 0.45,
                      child: Kartu(
                        onTap: (aktif?.call(p) ?? true)
                            ? () => Navigator.pop(ctx, p)
                            : null,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    teks(p),
                                    style: Huruf.isi(
                                      ctx,
                                      14,
                                      tebal: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ket(p),
                                    style: Huruf.isi(
                                      ctx,
                                      12,
                                      warna: w.teksLembut,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (p == terpilih)
                              Icon(Icons.check_circle, color: w.aksen),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _bayarSekarang() async {
    if (_memproses) return;
    final alamat = _alamat;
    if (alamat == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Isi alamat pengiriman dulu, sanak')),
        );
      return;
    }

    setState(() => _memproses = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final m = _daftarBayar[_bayar];
    final no = 'WM${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final nomorBayar = m.virtualAccount
        ? '8808${no.replaceAll(RegExp(r'[^0-9]'), '').padLeft(8, '0')}'
        : null;
    final instruksi = m.cod
        ? 'Siapkan uang pas saat kurir datang.'
        : m.virtualAccount
        ? 'Transfer ke nomor ${m.nama} berikut. Pembayaran terverifikasi '
              'otomatis.'
        : 'Selesaikan pembayaran melalui ${m.nama}.';

    // Satu dokumen pesanan per UMKM (satu "kiriman").
    // Diskon dibagi sebanding subtotal, biaya layanan dibagi rata.
    final auth = AuthService.instance;
    final status = m.cod ? StatusPesanan.dibayar : StatusPesanan.menunggu;
    final waktu = DateTime.now();
    final daftarToko = _kiriman.entries.toList();
    final n = daftarToko.length;
    var sisaDiskon = _diskon;
    var sisaLayanan = _biayaLayanan;
    final daftar = <Pesanan>[];
    for (var i = 0; i < n; i++) {
      final e = daftarToko[i];
      final sub = e.value.fold(0, (a, b) => a + b.subtotal);
      final terakhir = i == n - 1;
      final diskon = terakhir
          ? sisaDiskon
          : (_diskon * sub / _subtotal).round();
      final layanan = terakhir ? sisaLayanan : _biayaLayanan ~/ n;
      sisaDiskon -= diskon;
      sisaLayanan -= layanan;
      final ongkir = ongkirToko(umkmById(e.key), _kurir);
      daftar.add(
        Pesanan(
          id: '$no-${i + 1}',
          no: no,
          uid: auth.uid ?? '',
          namaPembeli: auth.namaTampil,
          umkmId: e.key,
          waktu: waktu,
          barang: e.value,
          subtotal: sub,
          ongkir: ongkir,
          layanan: layanan,
          diskon: diskon,
          total: sub + ongkir + layanan - diskon,
          metodeBayar: m.nama,
          instruksi: instruksi,
          noRekening: nomorBayar,
          kurir: '${_kurir.nama} • ${_kurir.estimasi}',
          alamat: alamat,
          voucher: _voucher?.kode ?? '',
          status: status,
          riwayat: [
            RiwayatStatus(StatusPesanan.menunggu, waktu, 'Pesanan dibuat'),
            if (m.cod)
              RiwayatStatus(
                StatusPesanan.dibayar,
                waktu,
                'Bayar di tempat (COD)',
              ),
          ],
        ),
      );
    }

    try {
      await PesananService.simpanBaru(daftar);
    } catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Pesanan gagal dibuat. Periksa koneksi lalu coba lagi.',
            ),
          ),
        );
      return;
    }
    CartModel.instance.hapusDipilih();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => PesananBerhasilPage(pesanan: daftar),
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
      ),
      (r) => r.isFirst,
    );
  }

  // ----- Tampilan -----

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tepi = context.tepi;
    final lebar = !context.diHp;

    final kiri = [
      _kartuAlamat(),
      const SizedBox(height: 14),
      for (final e in _kiriman.entries) ...[
        _kartuKiriman(e.key, e.value),
        const SizedBox(height: 14),
      ],
    ];
    final kanan = [
      _kartuBayar(),
      const SizedBox(height: 14),
      _kartuVoucher(),
      const SizedBox(height: 14),
      _kartuRincian(),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_user_outlined, size: 17, color: w.hijau),
          const SizedBox(width: 8),
          Text(
            'Pembayaran aman • Pesanan dilindungi',
            style: Huruf.isi(context, 12.5, warna: w.hijau),
          ),
        ],
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
          children: [
            BatasLebar(
              maks: 1100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const JudulHalaman('Checkout'),
                  const SizedBox(height: 12),
                  if (lebar)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: Column(children: kiri)),
                        const SizedBox(width: 20),
                        Expanded(flex: 2, child: Column(children: kanan)),
                      ],
                    )
                  else ...[
                    ...kiri,
                    ...kanan,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarBawah(
        kiri: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total pembayaran',
              style: Huruf.isi(context, 12, warna: w.teksLembut),
            ),
            Text(
              formatRupiah(_total),
              style: Huruf.isi(
                context,
                21,
                warna: w.aksen,
                tebal: FontWeight.w800,
              ),
            ),
          ],
        ),
        tombol: SizedBox(
          width: 170,
          child: TombolUtama(
            teks: 'Bayar sekarang',
            memuat: _memproses,
            onPressed: _barang.isEmpty ? null : _bayarSekarang,
          ),
        ),
      ),
    );
  }

  Widget _kartuAlamat() {
    final w = context.wm;
    final a = _alamat;
    if (a == null) {
      return Kartu(
        onTap: _ubahAlamat,
        child: Row(
          children: [
            Icon(Icons.add_location_alt_outlined, color: w.aksen),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tambah alamat pengiriman',
                style: Huruf.isi(
                  context,
                  14,
                  warna: w.aksen,
                  tebal: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: w.aksen),
          ],
        ),
      );
    }
    return Kartu(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.location_on_outlined, color: w.aksen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      a.nama,
                      style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: w.lembut,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        a.label,
                        style: Huruf.isi(
                          context,
                          11,
                          warna: w.aksen,
                          tebal: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  a.telpSamar,
                  style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                ),
                const SizedBox(height: 4),
                Text(
                  a.lengkap,
                  style: Huruf.isi(
                    context,
                    12.5,
                    warna: w.teksLembut,
                    tinggi: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Tekan(
            onTap: _ubahAlamat,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'Ubah',
                style: Huruf.isi(
                  context,
                  13,
                  warna: w.aksen,
                  tebal: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuKiriman(String umkmId, List<CartItem> barang) {
    final w = context.wm;
    final umkm = umkmById(umkmId);
    return Kartu(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final b in barang) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FotoProduk(produk: b.produk, ukuran: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        umkm.nama,
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${b.produk.nama} • ${b.varian.label} × ${b.jumlah}',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatRupiah(b.subtotal),
                  style: Huruf.isi(
                    context,
                    13.5,
                    warna: w.aksen,
                    tebal: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Divider(height: 8, color: w.garis),
          Tekan(
            onTap: _pilihKurir,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 18,
                    color: w.teksLembut,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_kurir.nama} • ${_kurir.estimasi}',
                      style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                    ),
                  ),
                  Text(
                    formatRupiah(ongkirToko(umkm, _kurir)),
                    style: Huruf.isi(context, 12.5, tebal: FontWeight.w600),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: w.teksLembut,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuBayar() {
    final w = context.wm;
    final m = _daftarBayar[_bayar];
    return Kartu(
      onTap: _pilihBayar,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: w.lembut,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              m.kode,
              style: Huruf.isi(
                context,
                13,
                warna: const Color(0xFF1F4E9C),
                tebal: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.nama,
                  style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                ),
                Text(m.ket, style: Huruf.isi(context, 12, warna: w.teksLembut)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: w.teksLembut),
        ],
      ),
    );
  }

  Widget _kartuVoucher() {
    final w = context.wm;
    final v = _voucher;
    return Kartu(
      warna: w.lembut,
      onTap: _pilihVoucher,
      child: Row(
        children: [
          Icon(Icons.confirmation_number_outlined, color: w.aksen),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Column(
                key: ValueKey(v?.kode),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v == null ? 'Pakai voucher' : '${v.kode} terpasang',
                    style: Huruf.isi(
                      context,
                      14,
                      warna: w.aksen,
                      tebal: FontWeight.w700,
                    ),
                  ),
                  Text(
                    v == null
                        ? '${daftarVoucher.length} voucher tersedia'
                        : 'Hemat ${formatRupiah(_diskon)}',
                    style: Huruf.isi(context, 12, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
          ),
          Icon(
            v == null ? Icons.chevron_right_rounded : Icons.check_rounded,
            color: w.aksen,
          ),
        ],
      ),
    );
  }

  Widget _kartuRincian() {
    final w = context.wm;
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rincian pembayaran',
            style: Huruf.isi(context, 15, tebal: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          BarisRincian(
            'Subtotal ($_jumlahBarang barang)',
            formatRupiah(_subtotal),
          ),
          BarisRincian('Ongkir ${_kiriman.length} toko', formatRupiah(_ongkir)),
          if (_diskon > 0)
            BarisRincian(
              'Potongan voucher',
              '−${formatRupiah(_diskon)}',
              warnaNilai: w.hijau,
            ),
          BarisRincian('Biaya layanan', formatRupiah(_biayaLayanan)),
          Divider(height: 22, color: w.garis),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: Huruf.isi(context, 16, tebal: FontWeight.w700),
                ),
              ),
              Text(
                formatRupiah(_total),
                style: Huruf.isi(
                  context,
                  20,
                  warna: w.aksen,
                  tebal: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =====================================================================
//  PESANAN BERHASIL DIBUAT
// =====================================================================

class PesananBerhasilPage extends StatelessWidget {
  /// Semua kiriman dari checkout ini (nomor pesanan sama).
  final List<Pesanan> pesanan;

  const PesananBerhasilPage({super.key, required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) bukaTab(context, TabToko.beranda);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListenableBuilder(
                  listenable: PesananModel.instance,
                  builder: (context, _) {
                    // Pakai versi terbaru dari Firestore kalau sudah ada.
                    final daftar = [
                      for (final p in pesanan)
                        PesananModel.instance.terbaru(p.id) ?? p,
                    ];
                    final p = daftar.first;
                    final total = daftar.fold(0, (s, x) => s + x.total);
                    final menunggu = daftar.any(
                      (x) => x.status == StatusPesanan.menunggu,
                    );

                    return Column(
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.elasticOut,
                          builder: (_, s, c) =>
                              Transform.scale(scale: s, child: c),
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: w.hijauLatar,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 54,
                              color: w.hijau,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          menunggu ? 'Pesanan dibuat!' : 'Terima kasih, sanak!',
                          style: Huruf.judul(context, 26),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          menunggu
                              ? 'Selesaikan pembayaran supaya UMKM bisa segera mengemas oleh-olehmu.'
                              : 'Pesananmu diteruskan ke ${daftar.length} UMKM. Mereka akan '
                                    'mengonfirmasi dan mengemasnya.',
                          textAlign: TextAlign.center,
                          style: Huruf.isi(
                            context,
                            13.5,
                            warna: w.teksLembut,
                            tinggi: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (menunggu) ...[
                          _KartuBayar(pesanan: p, total: total),
                          const SizedBox(height: 14),
                        ],
                        Kartu(
                          child: Column(
                            children: [
                              BarisRincian('No. pesanan', p.no),
                              for (final x in daftar)
                                BarisRincian(
                                  umkmById(x.umkmId).nama,
                                  labelStatus(x.status),
                                  warnaNilai: warnaStatus(x.status),
                                ),
                              BarisRincian('Pembayaran', p.metodeBayar),
                              Divider(height: 20, color: w.garis),
                              BarisRincian(
                                'Total',
                                formatRupiah(total),
                                tebal: true,
                                warnaNilai: w.aksen,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (menunggu)
                          TombolUtama(
                            teks: 'Saya sudah bayar (simulasi)',
                            onPressed: () async {
                              for (final x in daftar) {
                                if (x.status == StatusPesanan.menunggu) {
                                  await PesananService.ubahStatus(
                                    x,
                                    StatusPesanan.dibayar,
                                    ket: 'Pembayaran diterima',
                                  );
                                }
                              }
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Pembayaran diterima. Terima kasih!',
                                    ),
                                  ),
                                );
                            },
                          )
                        else
                          TombolUtama(
                            teks: 'Lacak pesanan',
                            ikon: Icons.local_shipping_outlined,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LacakPesananPage(pesanan: p),
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        TombolUtama(
                          teks: 'Kembali ke Beranda',
                          sekunder: true,
                          onPressed: () => bukaTab(context, TabToko.beranda),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuBayar extends StatelessWidget {
  final Pesanan pesanan;
  final int total;
  const _KartuBayar({required this.pesanan, required this.total});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    return Kartu(
      warna: w.lembut,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bayar sebelum',
            style: Huruf.isi(context, 12, warna: w.teksLembut),
          ),
          Text(
            formatTanggal(p.batasBayar),
            style: Huruf.isi(context, 16, tebal: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(p.instruksi, style: Huruf.isi(context, 13, tinggi: 1.4)),
          if (p.noRekening != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.noRekening!,
                    style: Huruf.isi(
                      context,
                      20,
                      tebal: FontWeight.w800,
                      jarak: 1.5,
                    ),
                  ),
                ),
                Tekan(
                  tooltip: 'Salin nomor',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: p.noRekening!));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(content: Text('Nomor disalin')),
                      );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.copy_rounded, size: 20, color: w.aksen),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Jumlah: ${formatRupiah(total)}',
            style: Huruf.isi(
              context,
              14,
              warna: w.aksen,
              tebal: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
