import 'package:flutter/material.dart';

import '../data/umkm_data.dart';
import '../data/ulasan_data.dart';
import '../models/product.dart' show ikonKategori;
import '../models/umkm.dart';
import '../services/katalog_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/gambar.dart';
import '../widgets/peta.dart';
import '../widgets/kartu_produk.dart' show KartuProduk, angkaKoma;
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import '../widgets/ulasan_widgets.dart' show jumlahTerjual;
import 'pesan_page.dart' show bukaChat;

// =====================================================================
//  PROFIL UMKM (Fase C)
//  Foto & cerita toko, angka singkat (rating, produk, terjual),
//  semua produknya, dan tanya-jawab yang sering ditanyakan.
// =====================================================================

/// Membuka halaman profil UMKM.
void bukaProfilUmkm(BuildContext context, Umkm umkm) {
  Navigator.push(
    context,
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => UmkmPage(umkmId: umkm.id),
      transitionsBuilder: (_, a, _, child) {
        final kurva = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: kurva,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(kurva),
            child: child,
          ),
        );
      },
    ),
  );
}

class UmkmPage extends StatelessWidget {
  final String umkmId;

  const UmkmPage({super.key, required this.umkmId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          KatalogService.instance,
          UlasanModel.instance,
        ]),
        builder: (context, _) {
          final umkm = umkmById(umkmId);
          final produk = produkUmkm(umkm.id);
          final tepi = context.tepi;

          // Rating toko = rata-rata semua ulasan produknya.
          var nUlasan = 0;
          var totalBintang = 0.0;
          var terjual = 0;
          for (final p in produk) {
            final n = UlasanModel.instance.jumlah(p.id);
            nUlasan += n;
            totalBintang += UlasanModel.instance.rata(p.id) * n;
            terjual += jumlahTerjual(p.id);
          }
          final rating = nUlasan == 0 ? 0.0 : totalBintang / nUlasan;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Sampul(umkm: umkm)),
              SliverToBoxAdapter(
                child: BatasLebar(
                  maks: 1100,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(tepi, 18, tepi, 6),
                    child: MunculPelan(
                      child: _Info(
                        umkm: umkm,
                        rating: rating,
                        ulasan: nUlasan,
                        jumlahProduk: produk.length,
                        terjual: terjual,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: BatasLebar(
                  maks: 1100,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(tepi, 22, tepi, 12),
                    child: Text(
                      'Produk ${umkm.nama}',
                      style: Huruf.judul(context, 22),
                    ),
                  ),
                ),
              ),
              if (produk.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Belum ada produk yang ditampilkan.',
                      textAlign: TextAlign.center,
                      style: Huruf.isi(
                        context,
                        13,
                        warna: context.wm.teksLembut,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: tepi),
                  sliver: SliverLayoutBuilder(
                    builder: (context, c) {
                      final lebar = c.crossAxisExtent.clamp(0.0, 1100.0);
                      final sisi = (c.crossAxisExtent - lebar) / 2;
                      final kolom = kolomGrid(lebar);
                      const jarak = 14.0;
                      final lebarKartu = (lebar - jarak * (kolom - 1)) / kolom;
                      final skala = MediaQuery.textScalerOf(context).scale(1);
                      final tinggi =
                          lebarKartu * 0.86 +
                          KartuProduk.tinggiTeks() * skala.clamp(1.0, 1.4);
                      return SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: sisi),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: kolom,
                                mainAxisSpacing: jarak,
                                crossAxisSpacing: jarak,
                                mainAxisExtent: tinggi,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => MunculPelan(
                              jeda: (i * 50).clamp(0, 400),
                              child: KartuProduk(
                                key: ValueKey(produk[i].id),
                                produk: produk[i],
                              ),
                            ),
                            childCount: produk.length,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (umkm.punyaLokasi || umkm.alamatToko.isNotEmpty)
                SliverToBoxAdapter(
                  child: BatasLebar(
                    maks: 1100,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(tepi, 28, tepi, 0),
                      child: MunculPelan(child: _LokasiToko(umkm: umkm)),
                    ),
                  ),
                ),
              if (umkm.tanyaJawab.isNotEmpty)
                SliverToBoxAdapter(
                  child: BatasLebar(
                    maks: 1100,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(tepi, 28, tepi, 0),
                      child: _TanyaJawab(umkm: umkm),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(context.tepi, 8, context.tepi, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: TombolUtama(
                teks: 'Chat ${umkmById(umkmId).nama}',
                ikon: Icons.chat_bubble_outline_rounded,
                onPressed: () => bukaChat(context, umkmById(umkmId)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Sampul extends StatelessWidget {
  final Umkm umkm;

  const _Sampul({required this.umkm});

  @override
  Widget build(BuildContext context) {
    final tinggi = context.diHp ? 250.0 : 320.0;
    return SizedBox(
      height: tinggi,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: 'umkm-${umkm.id}',
            child: Gambar(
              umkm.foto,
              cadangan: FotoCadangan(ikon: ikonKategori(umkm.kategori)),
            ),
          ),
          // Gradasi supaya nama toko terbaca.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0xB3000000),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(context.tepi - 6, 8, 0, 0),
              child: Align(
                alignment: Alignment.topLeft,
                child: TombolBulat(
                  ikon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.maybePop(context),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 18,
            child: BatasLebar(
              maks: 1100,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.tepi),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    LogoToko(umkm: umkm, ukuran: context.diHp ? 68 : 84),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${umkm.kategori} • ${umkm.kota}'.toUpperCase(),
                            style: Huruf.label(context)
                                .copyWith(color: WM.emasMuda),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  umkm.nama,
                                  style: Huruf.judul(
                                    context,
                                    context.diHp ? 28 : 34,
                                    warna: Colors.white,
                                  ),
                                ),
                              ),
                              if (umkm.terverifikasi) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.verified,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final Umkm umkm;
  final double rating;
  final int ulasan;
  final int jumlahProduk;
  final int terjual;

  const _Info({
    required this.umkm,
    required this.rating,
    required this.ulasan,
    required this.jumlahProduk,
    required this.terjual,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    Widget angka(String nilai, String ket, {IconData? ikon}) => Expanded(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null) ...[
                Icon(ikon, size: 17, color: w.emas),
                const SizedBox(width: 3),
              ],
              Text(
                nilai,
                style: Huruf.isi(context, 17, tebal: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            ket,
            textAlign: TextAlign.center,
            style: Huruf.isi(context, 11.5, warna: w.teksLembut),
          ),
        ],
      ),
    );

    Widget pemisah() => Container(width: 1, height: 34, color: w.garis);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kartu(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Row(
            children: [
              angka(
                rating == 0 ? '-' : angkaKoma(rating),
                '$ulasan ulasan',
                ikon: Icons.star_rounded,
              ),
              pemisah(),
              angka('$jumlahProduk', 'produk'),
              pemisah(),
              angka(_ribu(terjual), 'terjual'),
              if (umkm.tahunBerdiri > 0) ...[
                pemisah(),
                angka('${umkm.tahunBerdiri}', 'berdiri'),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Cerita toko', style: Huruf.judul(context, 20)),
        const SizedBox(height: 8),
        Text(
          umkm.deskripsi.isEmpty
              ? '${umkm.nama} adalah UMKM ${umkm.kategori.toLowerCase()} dari ${umkm.kota}.'
              : umkm.deskripsi,
          style: Huruf.isi(context, 14, warna: w.teksLembut, tinggi: 1.6),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Lencana(ikon: Icons.location_on_outlined, teks: umkm.kota),
            if (umkm.pemilik.isNotEmpty)
              _Lencana(
                ikon: Icons.person_outline_rounded,
                teks: 'Dikelola ${umkm.pemilik}',
              ),
            _Lencana(
              ikon: umkm.terverifikasi
                  ? Icons.verified_outlined
                  : Icons.storefront_outlined,
              teks: umkm.terverifikasi ? 'UMKM terkurasi' : 'UMKM mitra',
              hijau: umkm.terverifikasi,
            ),
          ],
        ),
      ],
    );
  }

  static String _ribu(int n) {
    if (n >= 1000) {
      final r = n / 1000;
      return '${r.toStringAsFixed(r >= 10 ? 0 : 1).replaceAll('.', ',')}rb';
    }
    return '$n';
  }
}

class _Lencana extends StatelessWidget {
  final IconData ikon;
  final String teks;
  final bool hijau;

  const _Lencana({required this.ikon, required this.teks, this.hijau = false});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final warna = hijau ? w.hijau : w.aksen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: hijau ? w.hijauLatar : w.lembut,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 15, color: warna),
          const SizedBox(width: 6),
          Text(
            teks,
            style: Huruf.isi(context, 12, warna: warna, tebal: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _TanyaJawab extends StatelessWidget {
  final Umkm umkm;

  const _TanyaJawab({required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final stokTeks = produkUmkm(umkm.id)
        .map((p) => '${p.nama}: ${p.habis ? 'habis' : p.stok}')
        .join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sering ditanyakan', style: Huruf.judul(context, 22)),
        const SizedBox(height: 10),
        for (final t in umkm.tanyaJawab)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: BoxDecoration(
                color: w.kartu,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: w.garis),
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  shape: const RoundedRectangleBorder(),
                  collapsedShape: const RoundedRectangleBorder(),
                  iconColor: w.aksen,
                  collapsedIconColor: w.teksLembut,
                  title: Text(
                    t.tanya,
                    style: Huruf.isi(context, 14, tebal: FontWeight.w600),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.jawab.replaceAll('{stok}', stokTeks),
                      style: Huruf.isi(
                        context,
                        13.5,
                        warna: w.teksLembut,
                        tinggi: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Tekan(
          onTap: () => bukaChat(context, umkm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Pertanyaan lain? Tanya langsung ke penjual →',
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
    );
  }
}

/// Foto profil toko (bulat). Kalau belum ada, inisial nama toko.
class LogoToko extends StatelessWidget {
  final Umkm umkm;
  final double ukuran;
  final bool bingkai;

  const LogoToko({
    super.key,
    required this.umkm,
    this.ukuran = 56,
    this.bingkai = true,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final inisial = umkm.nama
        .split(' ')
        .where((k) => k.isNotEmpty)
        .take(2)
        .map((k) => k[0].toUpperCase())
        .join();
    return Container(
      width: ukuran,
      height: ukuran,
      padding: EdgeInsets.all(bingkai ? 3 : 0),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: bingkai
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: Gambar(
          umkm.logo,
          cadangan: Container(
            color: w.aksen,
            alignment: Alignment.center,
            child: Text(
              inisial.isEmpty ? '?' : inisial,
              style: Huruf.judul(context, ukuran * 0.36, warna: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lokasi toko offline: peta kecil + alamat + jam buka.
class _LokasiToko extends StatelessWidget {
  final Umkm umkm;

  const _LokasiToko({required this.umkm});

  void _petaBesar(BuildContext context) {
    final titik = LatLng(umkm.lat!, umkm.lng!);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) {
          var satelit = false;
          return StatefulBuilder(
            builder: (context, atur) => Scaffold(
              appBar: AppBar(title: Text('Lokasi ${umkm.nama}')),
              body: Stack(
                children: [
                  Positioned.fill(
                    child: PetaDasar(
                      pusat: titik,
                      zoom: 16,
                      satelit: satelit,
                      lapisan: [
                        MarkerLayer(
                          markers: [
                            markerPin(
                              titik,
                              PinPeta(
                                isi: LogoToko(
                                  umkm: umkm,
                                  ukuran: 38,
                                  bingkai: false,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 34,
                    child: TombolLapisanPeta(
                      satelit: satelit,
                      onTap: () => atur(() => satelit = !satelit),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final ada = umkm.punyaLokasi;
    final titik = ada ? LatLng(umkm.lat!, umkm.lng!) : pusatSumbar;

    Widget baris(IconData ikon, String teks) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: w.aksen),
          const SizedBox(width: 10),
          Expanded(
            child: Text(teks, style: Huruf.isi(context, 13.5, tinggi: 1.45)),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kunjungi tokonya', style: Huruf.judul(context, 22)),
        const SizedBox(height: 4),
        Text(
          'Toko offline ${umkm.nama} di ${umkm.kota}, Sumatera Barat.',
          style: Huruf.isi(context, 13, warna: w.teksLembut),
        ),
        const SizedBox(height: 12),
        Kartu(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ada)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: SizedBox(
                    height: context.diHp ? 200 : 260,
                    child: Stack(
                      children: [
                        PetaDasar(
                          pusat: titik,
                          zoom: 14,
                          bisaDigeser: false,
                          lapisan: [
                            MarkerLayer(
                              markers: [
                                markerPin(
                                  titik,
                                  PinPeta(
                                    isi: LogoToko(
                                      umkm: umkm,
                                      ukuran: 38,
                                      bingkai: false,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Tekan(
                            onTap: () => _petaBesar(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: w.kartu,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.open_in_full_rounded,
                                    size: 15,
                                    color: w.aksen,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Perbesar',
                                    style: Huruf.isi(
                                      context,
                                      12,
                                      warna: w.aksen,
                                      tebal: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    baris(
                      Icons.location_on_outlined,
                      umkm.alamatToko.isEmpty
                          ? '${umkm.kota}, Sumatera Barat'
                          : umkm.alamatToko,
                    ),
                    if (umkm.jamBuka.isNotEmpty)
                      baris(Icons.schedule_rounded, 'Buka ${umkm.jamBuka}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
