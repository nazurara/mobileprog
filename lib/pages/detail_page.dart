import 'package:flutter/material.dart';

import '../data/dummy_data.dart' show produkById;
import '../data/keranjang_data.dart';
import '../data/ulasan_data.dart';
import '../data/umkm_data.dart';
import '../models/product.dart';
import '../models/umkm.dart';
import '../services/katalog_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/gambar.dart';
import '../widgets/kartu_produk.dart' show angkaKoma, bukaDetail;
import '../widgets/tekan.dart';
import '../widgets/tombol_favorit.dart';
import '../widgets/ui_dasar.dart';
import '../widgets/ulasan_widgets.dart' show UlasanProduk, jumlahTerjual;
import 'app_shell.dart' show bukaJelajah;
import 'pesan_page.dart';
import 'varian_produk.dart' show daftarVarian, judulVarian;

// =====================================================================
//  DETAIL PRODUK
//  Foto besar, info UMKM, pilih ukuran/warna + jumlah, cerita produk,
//  "Ragu? Tanyo dulu" (chat penjual), "Kato sanak" (ulasan), produk lain
//  dari UMKM yang sama, dan bar bawah "+ Keranjang".
//  Layar lebar: foto di kiri, info di kanan.
// =====================================================================

class DetailPage extends StatefulWidget {
  final Product produk;

  const DetailPage({super.key, required this.produk});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late int _varian = 0;
  int _jumlah = 1;
  bool _baruDitambah = false;

  /// Produk terbaru dari katalog (stok/harga bisa berubah real-time).
  Product get _p => produkById(widget.produk.id) ?? widget.produk;

  Varian get _v {
    final d = daftarVarian(_p);
    return d[_varian.clamp(0, d.length - 1)];
  }

  /// "/ 250 g" untuk varian ukuran, "/ helai" untuk varian warna.
  String get _per {
    final l = _v.label.toLowerCase();
    final ukuran = RegExp(r'\d').hasMatch(l);
    return ukuran
        ? '/ ${_v.label}'
        : (_p.satuan.isEmpty ? '' : '/ ${_p.satuan}');
  }

  Future<void> _tambah() async {
    final p = _p;
    await tambahKeKeranjang(context, p, varian: _v, jumlah: _jumlah);
    if (!mounted) return;
    setState(() => _baruDitambah = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _baruDitambah = false);
  }

  void _chat() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatPage(umkm: _p.umkm, produk: _p),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: KatalogService.instance,
      builder: (context, _) {
        final p = _p;
        final lebar = context.lebarLayar >= 900;
        final maks = CartModel.instance.batas(p);
        if (_jumlah > maks) _jumlah = maks < 1 ? 1 : maks;

        final foto = _FotoAtas(produk: p, lebar: lebar);
        final info = _info(p, maks);

        return Scaffold(
          body: lebar
              ? SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: foto),
                            const SizedBox(width: 36),
                            Expanded(
                              flex: 6,
                              child: ListView(
                                padding: const EdgeInsets.only(bottom: 28),
                                children: [info],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    foto,
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                      child: info,
                    ),
                  ],
                ),
          bottomNavigationBar: _barBawah(p),
        );
      },
    );
  }

  Widget _info(Product p, int maks) {
    final w = context.wm;
    final umkm = p.umkm;
    final daftar = daftarVarian(p);
    final lain = produkUmkm(umkm.id).where((x) => x.id != p.id).toList();

    return MunculPelan(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${p.kategori} • ${umkm.kota}'.toUpperCase(),
            style: Huruf.label(context),
          ),
          const SizedBox(height: 8),
          Text(p.nama, style: Huruf.judul(context, 30)),
          const SizedBox(height: 10),

          // ----- Harga -----
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(a),
                    child: c,
                  ),
                ),
                child: Text(
                  formatRupiah(_v.harga),
                  key: ValueKey(_v.harga),
                  style: Huruf.isi(
                    context,
                    27,
                    warna: w.aksen,
                    tebal: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  _per,
                  style: Huruf.isi(context, 13, warna: w.teksLembut),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ----- Rating, terjual, stok -----
          ListenableBuilder(
            listenable: UlasanModel.instance,
            builder: (context, _) {
              final m = UlasanModel.instance;
              return Row(
                children: [
                  Icon(Icons.star_rounded, size: 18, color: w.emas),
                  const SizedBox(width: 3),
                  Text(
                    angkaKoma(m.rata(p.id)),
                    style: Huruf.isi(
                      context,
                      13.5,
                      warna: w.emas,
                      tebal: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${m.jumlah(p.id)} ulasan  •  ${jumlahTerjual(p.id)} terjual',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.habis
                          ? Colors.red.withValues(alpha: 0.1)
                          : w.hijauLatar,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p.habis ? 'Stok habis' : 'Stok ${p.stok} ${p.satuanStok}',
                      style: Huruf.isi(
                        context,
                        11.5,
                        warna: p.habis ? Colors.red : w.hijau,
                        tebal: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          Divider(height: 32, color: w.garis),

          // ----- UMKM -----
          _KartuUmkm(umkm: umkm, onChat: _chat),
          const SizedBox(height: 22),

          // ----- Pilih varian + jumlah -----
          Wrap(
            spacing: 24,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judulVarian(p),
                    style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < daftar.length; i++)
                        _ChipVarian(
                          label: daftar[i].label,
                          aktif: i == _varian,
                          onTap: () => setState(() => _varian = i),
                        ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jumlah',
                    style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  StepperJumlah(
                    nilai: _jumlah,
                    onKurang: _jumlah > 1
                        ? () => setState(() => _jumlah--)
                        : null,
                    onTambah: _jumlah < maks && !p.habis
                        ? () => setState(() => _jumlah++)
                        : null,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ----- Cerita produk -----
          if (p.tagline.isNotEmpty) ...[
            Text(p.tagline, style: Huruf.judul(context, 20)),
            const SizedBox(height: 10),
          ],
          Text(
            p.deskripsi,
            style: Huruf.isi(context, 14, warna: w.teksLembut, tinggi: 1.6),
          ),
          if (p.komposisi.isNotEmpty || p.catatan.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              [p.komposisi, p.catatan].where((t) => t.isNotEmpty).join('\n'),
              style: Huruf.isi(context, 12, warna: w.teksLembut, tinggi: 1.6),
            ),
          ],
          const SizedBox(height: 24),

          // ----- Ragu? Tanyo dulu -----
          Kartu(
            warna: w.lembut,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ragu? Tanyo dulu, sanak.',
                        style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tanyakan stok, rasa, atau pengiriman.',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: TombolUtama(
                    teks: 'Chat penjual',
                    ikonAkhir: Icons.north_east_rounded,
                    tinggi: 46,
                    onPressed: _chat,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ----- Kato sanak -----
          _KatoSanak(produk: p),

          // ----- Produk lain dari UMKM ini -----
          if (lain.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text('Lainnya dari ${umkm.nama}', style: Huruf.judul(context, 20)),
            const SizedBox(height: 12),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: lain.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => _KartuMini(produk: lain[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barBawah(Product p) {
    final w = context.wm;
    return BarBawah(
      kiri: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: (_v.harga * _jumlah).toDouble()),
            duration: const Duration(milliseconds: 300),
            builder: (context, n, _) => Text(
              formatRupiah(n.round()),
              style: Huruf.isi(
                context,
                21,
                warna: w.aksen,
                tebal: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '${_v.label} • $_jumlah ${p.satuanStok}',
            style: Huruf.isi(context, 12, warna: w.teksLembut),
          ),
        ],
      ),
      tombol: SizedBox(
        width: 170,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: _baruDitambah
              ? TombolUtama(
                  key: const ValueKey('ok'),
                  teks: 'Masuk keranjang',
                  ikon: Icons.check_rounded,
                  onPressed: () {},
                )
              : TombolUtama(
                  key: const ValueKey('tambah'),
                  teks: p.habis ? 'Stok habis' : '+ Keranjang',
                  onPressed: p.habis ? null : _tambah,
                ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KOMPONEN
// ---------------------------------------------------------------------

/// Foto besar + tombol kembali, hati, dan label kecil.
class _FotoAtas extends StatelessWidget {
  final Product produk;
  final bool lebar;

  const _FotoAtas({required this.produk, required this.lebar});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final atas = MediaQuery.paddingOf(context).top;

    final isi = Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 1.08, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, s, c) => Transform.scale(scale: s, child: c),
          child: Gambar(
            produk.gambar,
            cadangan: Container(
              color: w.lembut,
              child: Icon(produk.ikon, size: 80, color: w.aksen),
            ),
          ),
        ),
        Positioned(
          top: (lebar ? 0 : atas) + 14,
          left: 16,
          child: TombolBulat(
            ikon: Icons.chevron_left_rounded,
            tooltip: 'Kembali',
            ukuran: 44,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        Positioned(
          top: (lebar ? 0 : atas) + 14,
          right: 16,
          child: TombolFavorit(produkId: produk.id, ukuran: 44),
        ),
        if (produk.label.isNotEmpty)
          Positioned(
            left: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                produk.label,
                style: Huruf.isi(
                  context,
                  11.5,
                  warna: WM.teks,
                  tebal: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );

    if (lebar) {
      return AspectRatio(
        aspectRatio: 0.9,
        child: ClipRRect(borderRadius: BorderRadius.circular(32), child: isi),
      );
    }
    return SizedBox(
      height: (MediaQuery.sizeOf(context).width * 0.88).clamp(300.0, 460.0),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: isi,
      ),
    );
  }
}

class _ChipVarian extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipVarian({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        decoration: BoxDecoration(
          color: aktif ? w.aksen : w.lembut,
          borderRadius: BorderRadius.circular(24),
          boxShadow: aktif
              ? [
                  BoxShadow(
                    color: WM.marun.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: Huruf.isi(
            context,
            13,
            warna: aktif ? Colors.white : w.teks,
            tebal: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _KartuUmkm extends StatelessWidget {
  final Umkm umkm;
  final VoidCallback onChat;

  const _KartuUmkm({required this.umkm, required this.onChat});

  void _profil(BuildContext context) {
    final jumlah = produkUmkm(umkm.id).length;
    showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(umkm.kategori.toUpperCase(), style: Huruf.label(ctx)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(umkm.nama, style: Huruf.judul(ctx, 24)),
                    ),
                    if (umkm.terverifikasi) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.verified, color: w.hijau, size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    umkm.kota,
                    if (umkm.tahunBerdiri > 0) 'Sejak ${umkm.tahunBerdiri}',
                    '$jumlah produk terpilih',
                  ].join('  •  '),
                  style: Huruf.isi(ctx, 12.5, warna: w.teksLembut),
                ),
                const SizedBox(height: 14),
                Text(
                  umkm.deskripsi,
                  style: Huruf.isi(ctx, 14, warna: w.teksLembut, tinggi: 1.5),
                ),
                if (umkm.pemilik.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Dikelola oleh ${umkm.pemilik}',
                    style: Huruf.isi(ctx, 13, tebal: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TombolUtama(
                        teks: 'Lihat produk',
                        sekunder: true,
                        onPressed: () {
                          Navigator.pop(ctx);
                          bukaJelajah(context, kategori: umkm.kategori);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TombolUtama(
                        teks: 'Chat penjual',
                        onPressed: () {
                          Navigator.pop(ctx);
                          onChat();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Kartu(
      onTap: () => _profil(context),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: w.lembut,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.storefront_outlined, color: w.aksen),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  umkm.nama,
                  style: Huruf.isi(context, 15, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  umkm.keterangan,
                  style: Huruf.isi(context, 12, warna: w.teksLembut),
                ),
              ],
            ),
          ),
          if (umkm.terverifikasi) Icon(Icons.verified_outlined, color: w.hijau),
        ],
      ),
    );
  }
}

/// "Kato sanak": satu ulasan teratas + tautan ke semua ulasan.
class _KatoSanak extends StatelessWidget {
  final Product produk;
  const _KatoSanak({required this.produk});

  void _semua(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              BatasLebar(
                maks: 760,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    JudulHalaman('Kato sanak', sub: produk.nama),
                    const SizedBox(height: 12),
                    UlasanProduk(produkId: produk.id),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final m = UlasanModel.instance;
        final daftar = m.daftar(produk.id);
        final jumlah = m.jumlah(produk.id);
        final u = daftar.isEmpty ? null : daftar.first;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Kato sanak', style: Huruf.judul(context, 22)),
                ),
                if (jumlah > 0)
                  Tekan(
                    onTap: () => _semua(context),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        'Lihat $jumlah ulasan',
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
            const SizedBox(height: 12),
            if (u == null)
              Text(
                'Belum ada ulasan. Jadilah yang pertama, sanak!',
                style: Huruf.isi(context, 13, warna: w.teksLembut),
              )
            else
              Kartu(
                onTap: () => _semua(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${u.nama}  •  Pembelian terverifikasi',
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          Icon(
                            i < u.bintang
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: w.emas,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '"${u.komentar}"',
                      style: Huruf.isi(context, 13.5, tinggi: 1.45),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _KartuMini extends StatelessWidget {
  final Product produk;
  const _KartuMini({required this.produk});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return SizedBox(
      width: 244,
      child: Kartu(
        onTap: () => bukaDetail(context, produk),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            FotoProduk(produk: produk, ukuran: 64),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produk.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    produk.hargaRupiah,
                    style: Huruf.isi(
                      context,
                      13.5,
                      warna: w.aksen,
                      tebal: FontWeight.w800,
                    ),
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
