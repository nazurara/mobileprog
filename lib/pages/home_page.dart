import 'umkm_page.dart';
import '../data/notifikasi_data.dart';
import 'notifikasi_page.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/umkm_data.dart';
import '../models/umkm.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../services/katalog_service.dart';
import '../widgets/kerangka.dart';
import '../widgets/gambar.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart' show Penyegar;
import 'akun_pages.dart';
import 'app_shell.dart';
import 'jelajah_page.dart' show UrutJelajah;
import 'keranjang_page.dart' show PesananModel;

// =====================================================================
//  BERANDA
//  Logo + alamat kirim, sapaan, pencarian, banner bergeser otomatis,
//  6 kategori ("Dari ranah, untuk sanak"), "Paling dirindukan",
//  dan kenalan dengan 6 UMKM pilihan.
// =====================================================================

/// Bertambah setiap katalog berubah (lihat Penyegar).
int _versi = 0;

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;

    Widget bagian(Widget anak, {double atas = 28}) => BatasLebar(
      child: Padding(
        padding: EdgeInsets.fromLTRB(tepi, atas, tepi, 0),
        child: anak,
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        // Tampilan ikut berubah saat katalog di Firestore berubah.
        child: ListenableBuilder(
          listenable: KatalogService.instance,
          builder: (context, _) => Penyegar(
            versi: ++_versi,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                bagian(const _Kepala(), atas: 12),
                bagian(const _KolomCariPalsu(), atas: 18),
                // Selama data pertama belum datang: kerangka (skeleton).
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  switchInCurve: Curves.easeOutCubic,
                  layoutBuilder: (kini, lama) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...lama, ?kini],
                  ),
                  child: KatalogService.instance.sudahSiap
                      ? Column(
                          key: const ValueKey('isi'),
                          children: [
                            bagian(const _Banner(), atas: 20),
                            bagian(const _BagianKategori()),
                            bagian(const _BagianDirindukan()),
                            bagian(const _BagianUmkm()),
                          ],
                        )
                      : Column(
                          key: const ValueKey('kerangka'),
                          children: [
                            bagian(const _KerangkaBanner(), atas: 20),
                            bagian(const _KerangkaKategori()),
                            bagian(const _KerangkaProduk()),
                            bagian(const _KerangkaUmkm()),
                          ],
                        ),
                ),
                bagian(const _CatatanKaki(), atas: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KEPALA: logo, "Dikirim ke ...", sapaan, lonceng
// ---------------------------------------------------------------------

class _Kepala extends StatelessWidget {
  const _Kepala();

  String _nama() {
    final auth = AuthService.instance;
    if (!auth.sudahLogin) return 'Sanak';
    final n = auth.namaTampil.trim().split(' ').first;
    if (n.isEmpty) return 'Sanak';
    return n[0].toUpperCase() + n.substring(1);
  }

  String _kota() {
    final k = ProfilService.instance.alamatUtama?.kota.trim() ?? '';
    if (k.isEmpty) return 'Padang';
    return k
        .replaceFirst(
          RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
          '',
        )
        .trim();
  }

  void _ubahAlamat(BuildContext context) {
    if (!AuthService.instance.sudahLogin) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Masuk dulu untuk menyimpan alamat pengiriman.'),
          ),
        );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AlamatSayaPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final hp = context.diHp;

    return ListenableBuilder(
      listenable: Listenable.merge([
        AuthService.instance,
        ProfilService.instance,
      ]),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Di tablet/desktop logo sudah ada di menu samping.
              if (hp)
                Image.asset(
                  'assets/images/logo_warung_minang.png',
                  height: 62,
                  errorBuilder: (_, _, _) => Text(
                    'Warung Minang',
                    style: Huruf.judul(context, 22, warna: w.aksen),
                  ),
                ),
              const Spacer(),
              Tekan(
                onTap: () => _ubahAlamat(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.place_outlined, size: 15, color: w.teksLembut),
                      const SizedBox(width: 4),
                      Text(
                        'Dikirim ke ${_kota()}',
                        style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: w.teksLembut,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: hp ? 4 : 0),
          Row(
            children: [
              Expanded(
                child: _MasukPelan(
                  child: Text(
                    'Halo, ${_nama()}!',
                    style: Huruf.judul(context, hp ? 30 : 34),
                  ),
                ),
              ),
              const _TombolLonceng(),
            ],
          ),
        ],
      ),
    );
  }
}

class _TombolLonceng extends StatelessWidget {
  const _TombolLonceng();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: Listenable.merge([
        NotifikasiModel.instance,
        PesananModel.instance,
      ]),
      builder: (context, _) {
        final jumlah =
            NotifikasiModel.instance.belumDibaca +
            PesananModel.instance.perluBayar;
        return Tekan(
          tooltip: 'Notifikasi',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotifikasiPage()),
          ),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: w.kartu,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(Icons.notifications_none_rounded, color: w.teks, size: 26),
                Positioned(
                  top: 6,
                  right: 4,
                  child: AnimatedScale(
                    scale: jumlah > 0 ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: w.aksen,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: w.kartu, width: 1.5),
                      ),
                      child: Text(
                        jumlah > 9 ? '9+' : '$jumlah',
                        style: Huruf.isi(
                          context,
                          9.5,
                          warna: Colors.white,
                          tebal: FontWeight.w800,
                        ),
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
}

class _KolomCariPalsu extends StatelessWidget {
  const _KolomCariPalsu();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      skalaTekan: 0.98,
      onTap: () => bukaJelajah(context, fokusCari: true),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: w.kartu,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: w.garis),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: w.teksLembut),
            const SizedBox(width: 12),
            Text(
              'Cari oleh-oleh kesukaanmu',
              style: Huruf.isi(context, 14.5, warna: w.teksLembut),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  BANNER (bergeser otomatis setiap 5 detik)
// ---------------------------------------------------------------------

class _IsiBanner {
  final String label, judul, ket, tombol, foto;
  final VoidCallback Function(BuildContext) aksi;

  const _IsiBanner({
    required this.label,
    required this.judul,
    required this.ket,
    required this.tombol,
    required this.foto,
    required this.aksi,
  });
}

final List<_IsiBanner> _daftarBanner = [
  _IsiBanner(
    label: 'RASA ASLI, CERITA ASLI',
    judul: 'Saketek oleh-oleh,\nsagadang rindu.',
    ket: 'Pilihan dari dapur UMKM Minang.',
    tombol: 'Jelajahi sekarang',
    foto: 'assets/images/produk_sanjai_balado.jpg',
    aksi: (c) =>
        () => bukaJelajah(c),
  ),
  _IsiBanner(
    label: 'DARI DAPUR KAMPUNG',
    judul: 'Rendang Amak,\nraso nan indak lupo.',
    ket: 'Dimasak berjam-jam di Payakumbuh.',
    tombol: 'Lihat makanan',
    foto: 'assets/images/produk_rendang_daging.jpg',
    aksi: (c) =>
        () => bukaJelajah(c, kategori: 'Makanan'),
  ),
  _IsiBanner(
    label: 'TANGAN-TANGAN TERAMPIL',
    judul: 'Tenun & anyaman,\nwarisan nan elok.',
    ket: 'Langsung dari perajin Pandai Sikek & Agam.',
    tombol: 'Lihat kerajinan',
    foto: 'assets/images/produk_songket_pandai_sikek.jpg',
    aksi: (c) =>
        () => bukaJelajah(c, kategori: 'Pakaian'),
  ),
];

class _Banner extends StatefulWidget {
  const _Banner();

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  final _halaman = PageController();
  Timer? _timer;
  int _aktif = 0;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  void _mulai() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_halaman.hasClients) return;
      final berikut = (_aktif + 1) % _daftarBanner.length;
      _halaman.animateToPage(
        berikut,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _halaman.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tinggi = context.diHp ? 200.0 : 240.0;

    return Column(
      children: [
        SizedBox(
          height: tinggi,
          child: Listener(
            // Geser manual: jeda otomatis dimulai ulang.
            onPointerDown: (_) => _timer?.cancel(),
            onPointerUp: (_) => _mulai(),
            child: PageView.builder(
              controller: _halaman,
              itemCount: _daftarBanner.length,
              onPageChanged: (i) => setState(() => _aktif = i),
              itemBuilder: (context, i) => _KartuBanner(isi: _daftarBanner[i]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _daftarBanner.length; i++)
              GestureDetector(
                onTap: () => _halaman.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOutCubic,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _aktif ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _aktif
                        ? w.aksen
                        : (context.modeGelap ? w.garis : WM.pasir),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _KartuBanner extends StatelessWidget {
  final _IsiBanner isi;
  const _KartuBanner({required this.isi});

  @override
  Widget build(BuildContext context) {
    final aksi = isi.aksi(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tekan(
        onTap: aksi,
        skalaTekan: 0.98,
        child: Container(
          decoration: BoxDecoration(
            color: WM.marun,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: WM.marun.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, c) {
              final lebarFoto = c.maxWidth * 0.42;
              return Stack(
                children: [
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: lebarFoto,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.asset(
                        isi.foto,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: c.maxWidth - lebarFoto,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 20, 12, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isi.label,
                            style: Huruf.isi(
                              context,
                              10,
                              warna: WM.emasMuda,
                              tebal: FontWeight.w700,
                              jarak: 1.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topLeft,
                              child: Text(
                                isi.judul,
                                style: Huruf.judul(
                                  context,
                                  context.diHp ? 21 : 26,
                                  warna: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            isi.ket,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(width: 26, height: 2, color: WM.emasMuda),
                          const SizedBox(height: 10),
                          _TautanPanah(teks: isi.tombol),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// "Jelajahi sekarang →" dengan panah yang bergerak pelan maju-mundur.
class _TautanPanah extends StatefulWidget {
  final String teks;
  const _TautanPanah({required this.teks});

  @override
  State<_TautanPanah> createState() => _TautanPanahState();
}

class _TautanPanahState extends State<_TautanPanah>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.teks,
          style: Huruf.isi(
            context,
            13.5,
            warna: Colors.white,
            tebal: FontWeight.w700,
          ),
        ),
        AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.translate(
            offset: Offset(6 + 4 * Curves.easeInOut.transform(_c.value), 0),
            child: child,
          ),
          child: const Icon(
            Icons.arrow_forward_rounded,
            color: Colors.white,
            size: 17,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  KATEGORI
// ---------------------------------------------------------------------

class _JudulBagian extends StatelessWidget {
  final String teks;
  final String? aksi;
  final VoidCallback? onAksi;

  const _JudulBagian(this.teks, {this.aksi, this.onAksi});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(child: Text(teks, style: Huruf.judul(context, 22))),
          if (aksi != null)
            Tekan(
              onTap: onAksi,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(
                  aksi!,
                  style: Huruf.isi(
                    context,
                    13,
                    warna: context.wm.aksen,
                    tebal: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BagianKategori extends StatelessWidget {
  const _BagianKategori();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _JudulBagian('Dari ranah, untuk sanak'),
        LayoutBuilder(
          builder: (context, c) {
            // HP: 3 kolom x 2 baris. Layar lebar: 6 sejajar.
            final kolom = c.maxWidth >= 640 ? 6 : 3;
            const jarak = 12.0;
            final lebar = (c.maxWidth - jarak * (kolom - 1)) / kolom;
            final ukuran = lebar.clamp(0.0, 132.0);
            return Wrap(
              spacing: jarak,
              runSpacing: jarak,
              children: [
                for (var i = 0; i < daftarKategori.length; i++)
                  SizedBox(
                    width: lebar,
                    child: Center(
                      child: _MasukPelan(
                        jeda: i * 60,
                        child: _UbinKategori(
                          kategori: daftarKategori[i],
                          ukuran: ukuran,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _UbinKategori extends StatelessWidget {
  final String kategori;
  final double ukuran;

  const _UbinKategori({required this.kategori, required this.ukuran});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final foto = fotoKategori[kategori];

    return Tekan(
      onTap: () => bukaJelajah(context, kategori: kategori),
      naikHover: 4,
      tooltip: umkmKategori(kategori)?.nama,
      child: Container(
        width: ukuran,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        decoration: BoxDecoration(
          color: w.lembut,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: w.garis),
        ),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: foto == null
                    ? Icon(Icons.category_outlined, color: w.aksen)
                    : Image.asset(
                        foto,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.category_outlined, color: w.aksen),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              kategori,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Huruf.isi(context, 13, tebal: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  PALING DIRINDUKAN
// ---------------------------------------------------------------------

class _BagianDirindukan extends StatelessWidget {
  const _BagianDirindukan();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final daftar = produkUnggulan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _JudulBagian(
          'Paling dirindukan',
          aksi: 'Lihat semua',
          onAksi: () => bukaJelajah(context, urut: UrutJelajah.terlaris),
        ),
        LayoutBuilder(
          builder: (context, c) {
            // HP: 2 kartu terlihat (sisanya digeser). Lebar: lebih banyak.
            const jarak = 14.0;
            final terlihat = c.maxWidth >= 900
                ? 4
                : c.maxWidth >= 600
                ? 3
                : 2;
            final lebarKartu = (c.maxWidth - jarak * (terlihat - 1)) / terlihat;
            final skalaTeks = MediaQuery.textScalerOf(context).scale(1);
            final tinggi =
                lebarKartu * 0.86 +
                KartuProduk.tinggiTeks() * skalaTeks.clamp(1.0, 1.4);

            return SizedBox(
              height: tinggi + 16,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: daftar.length,
                separatorBuilder: (_, _) => const SizedBox(width: jarak),
                itemBuilder: (context, i) => SizedBox(
                  width: lebarKartu,
                  child: _MasukPelan(
                    jeda: i * 70,
                    child: KartuProduk(produk: daftar[i]),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  KENALAN DENGAN UMKM
// ---------------------------------------------------------------------

class _BagianUmkm extends StatelessWidget {
  const _BagianUmkm();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _JudulBagian('Kenalan dengan UMKM pilihan'),
        LayoutBuilder(
          builder: (context, c) {
            final lebarKartu = c.maxWidth >= 900
                ? (c.maxWidth - 14 * 2) / 3
                : (c.maxWidth * 0.78).clamp(0.0, 320.0);
            return SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: daftarUmkm.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, i) => SizedBox(
                  width: lebarKartu,
                  child: _KartuUmkmMini(umkm: daftarUmkm[i]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _KartuUmkmMini extends StatelessWidget {
  final Umkm umkm;
  const _KartuUmkmMini({required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final jumlah = produkUmkm(umkm.id).length;

    return Tekan(
      onTap: () => bukaProfilUmkm(context, umkm),
      naikHover: 3,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: w.kartu,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: w.garis),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 86,
                height: double.infinity,
                child: Gambar(
                  umkm.foto,
                  cadangan: Container(
                    color: w.lembut,
                    child: Icon(Icons.storefront_outlined, color: w.aksen),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${umkm.kategori.toUpperCase()} • ${umkm.kota.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Huruf.label(context, ukuran: 9.5),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          umkm.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            14.5,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (umkm.terverifikasi) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified, size: 15, color: w.hijau),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$jumlah produk terpilih',
                    style: Huruf.isi(context, 12, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatatanKaki extends StatelessWidget {
  const _CatatanKaki();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final gaya = Huruf.isi(context, 12, warna: w.hijau, tebal: FontWeight.w500);
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded, size: 14, color: w.hijau),
              const SizedBox(width: 4),
              Text('UMKM lokal terkurasi', style: gaya),
            ],
          ),
          Text('•', style: gaya),
          Text('Dikirim dari Sumatera Barat', style: gaya),
        ],
      ),
    );
  }
}

/// Animasi muncul: pudar + naik sedikit, bisa diberi jeda.
class _MasukPelan extends StatelessWidget {
  final Widget child;
  final int jeda;

  const _MasukPelan({required this.child, this.jeda = 0});

  @override
  Widget build(BuildContext context) {
    final total = 450 + jeda;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(jeda / total, 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------
//  KERANGKA (skeleton) selama isi Beranda dimuat
// ---------------------------------------------------------------------

class _KerangkaJudul extends StatelessWidget {
  final double lebar;
  final bool aksi;
  const _KerangkaJudul({this.lebar = 190, this.aksi = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        KotakKerangka(lebar: lebar, tinggi: 20, sudut: 6),
        const Spacer(),
        if (aksi) const KotakKerangka(lebar: 70, tinggi: 14, sudut: 6),
      ],
    ),
  );
}

class _KerangkaBanner extends StatelessWidget {
  const _KerangkaBanner();

  @override
  Widget build(BuildContext context) {
    return Kilau(
      child: Column(
        children: [
          KotakKerangka(
            lebar: double.infinity,
            tinggi: context.diHp ? 200 : 240,
            sudut: 26,
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KotakKerangka(lebar: 22, tinggi: 7, sudut: 8),
              SizedBox(width: 6),
              KotakKerangka(lebar: 7, tinggi: 7, sudut: 8),
              SizedBox(width: 6),
              KotakKerangka(lebar: 7, tinggi: 7, sudut: 8),
            ],
          ),
        ],
      ),
    );
  }
}

class _KerangkaKategori extends StatelessWidget {
  const _KerangkaKategori();

  @override
  Widget build(BuildContext context) {
    return Kilau(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KerangkaJudul(lebar: 210),
          LayoutBuilder(
            builder: (context, c) {
              final kolom = c.maxWidth >= 640 ? 6 : 3;
              const jarak = 12.0;
              final lebar = (c.maxWidth - jarak * (kolom - 1)) / kolom;
              final ukuran = lebar.clamp(0.0, 132.0);
              return Wrap(
                spacing: jarak,
                runSpacing: jarak,
                children: [
                  for (var i = 0; i < 6; i++)
                    SizedBox(
                      width: lebar,
                      child: Center(
                        child: Column(
                          children: [
                            KotakKerangka(
                              lebar: ukuran,
                              tinggi: ukuran * 0.8,
                              sudut: 20,
                            ),
                            const SizedBox(height: 8),
                            KotakKerangka(
                              lebar: ukuran * 0.6,
                              tinggi: 11,
                              sudut: 5,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KerangkaProduk extends StatelessWidget {
  const _KerangkaProduk();

  @override
  Widget build(BuildContext context) {
    return Kilau(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KerangkaJudul(lebar: 170, aksi: true),
          LayoutBuilder(
            builder: (context, c) {
              const jarak = 14.0;
              final terlihat = c.maxWidth >= 900
                  ? 4
                  : c.maxWidth >= 600
                  ? 3
                  : 2;
              final lebarKartu =
                  (c.maxWidth - jarak * (terlihat - 1)) / terlihat;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < terlihat; i++) ...[
                    if (i > 0) const SizedBox(width: jarak),
                    SizedBox(
                      width: lebarKartu,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KotakKerangka(
                            lebar: double.infinity,
                            tinggi: lebarKartu * 0.86,
                            sudut: 20,
                          ),
                          const SizedBox(height: 12),
                          KotakKerangka(lebar: lebarKartu * 0.4, tinggi: 9),
                          const SizedBox(height: 8),
                          KotakKerangka(lebar: lebarKartu * 0.85, tinggi: 13),
                          const SizedBox(height: 6),
                          KotakKerangka(lebar: lebarKartu * 0.6, tinggi: 13),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              KotakKerangka(
                                lebar: lebarKartu * 0.45,
                                tinggi: 16,
                              ),
                              const Spacer(),
                              const KotakKerangka(
                                tinggi: 30,
                                lebar: 30,
                                bulat: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KerangkaUmkm extends StatelessWidget {
  const _KerangkaUmkm();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Kilau(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _KerangkaJudul(lebar: 230),
          LayoutBuilder(
            builder: (context, c) {
              final lebar = c.maxWidth >= 900
                  ? (c.maxWidth - 14 * 2) / 3
                  : (c.maxWidth * 0.78).clamp(0.0, 320.0);
              final jumlah = c.maxWidth >= 900 ? 3 : 2;
              return SizedBox(
                height: 112,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: double.infinity,
                    child: Row(
                      children: [
                        for (var i = 0; i < jumlah; i++) ...[
                          if (i > 0) const SizedBox(width: 14),
                          Container(
                            width: lebar,
                            height: 112,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: w.garis),
                            ),
                            child: const Row(
                              children: [
                                KotakKerangka(lebar: 86, tinggi: 88, sudut: 16),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      KotakKerangka(lebar: 90, tinggi: 9),
                                      SizedBox(height: 8),
                                      KotakKerangka(lebar: 140, tinggi: 14),
                                      SizedBox(height: 8),
                                      KotakKerangka(lebar: 100, tinggi: 11),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
