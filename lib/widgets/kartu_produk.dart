import 'package:flutter/material.dart';

import '../data/ulasan_data.dart';
import '../data/umkm_data.dart';
import '../models/product.dart';
import '../pages/detail_page.dart';
import '../theme/app_theme.dart';
import 'tekan.dart';
import 'tombol_favorit.dart';

// =====================================================================
//  KARTU PRODUK (dipakai Beranda & Jelajah)
//  Foto + hati, [KATEGORI], nama, UMKM, ★ rating • stok, harga.
// =====================================================================

/// 4.86 -> "4,9"
String angkaKoma(double n) => n.toStringAsFixed(1).replaceAll('.', ',');

/// Foto produk dari asset, dengan ikon kategori kalau gambar tidak ada.
class GambarProduk extends StatelessWidget {
  final Product produk;
  final BoxFit fit;

  const GambarProduk({
    super.key,
    required this.produk,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final cadangan = Container(
      color: context.wm.lembut,
      alignment: Alignment.center,
      child: Icon(produk.ikon, size: 44, color: context.wm.aksen),
    );
    if (produk.gambar.isEmpty) return cadangan;
    return Image.asset(
      produk.gambar,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => cadangan,
    );
  }
}

/// Membuka halaman detail dengan transisi geser-pudar.
void bukaDetail(BuildContext context, Product produk) {
  Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => DetailPage(produk: produk),
      transitionsBuilder: (_, anim, _, child) {
        final kurva = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: kurva,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(kurva),
            child: child,
          ),
        );
      },
    ),
  );
}

class KartuProduk extends StatefulWidget {
  final Product produk;

  /// Tampilkan label kategori emas di atas nama (Jelajah).
  final bool tampilKategori;

  /// Tampilkan kota UMKM di bawah nama UMKM (Jelajah).
  final bool tampilKota;

  /// Tinggi foto. Null = mengikuti lebar (rasio 1 : 0.86).
  final double? tinggiFoto;

  const KartuProduk({
    super.key,
    required this.produk,
    this.tampilKategori = false,
    this.tampilKota = false,
    this.tinggiFoto,
  });

  /// Tinggi bagian teks (dipakai grid untuk menghitung tinggi kartu).
  static double tinggiTeks({bool kategori = false, bool kota = false}) =>
      118 + (kategori ? 18 : 0) + (kota ? 16 : 0);

  @override
  State<KartuProduk> createState() => _KartuProdukState();
}

class _KartuProdukState extends State<KartuProduk> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = widget.produk;
    final umkm = p.umkm;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tekan(
        onTap: () => bukaDetail(context, p),
        skalaTekan: 0.97,
        naikHover: 4,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: w.garis),
            boxShadow: [
              BoxShadow(
                color: WM.marun.withValues(alpha: _hover ? 0.14 : 0.04),
                blurRadius: _hover ? 24 : 10,
                offset: Offset(0, _hover ? 10 : 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, c) {
              final tinggiFoto = widget.tinggiFoto ?? c.maxWidth * 0.86;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: tinggiFoto,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedScale(
                          scale: _hover ? 1.06 : 1,
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOut,
                          child: GambarProduk(produk: p),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: TombolFavorit(produkId: p.id, ukuran: 34),
                        ),
                        if (p.stok > 0 && p.stok <= 10)
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: _Lencana(teks: 'Sisa ${p.stok}'),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.tampilKategori) ...[
                          Text(
                            p.kategori.toUpperCase(),
                            style: Huruf.label(context, ukuran: 9.5),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          p.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(context, 15, tebal: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          umkm.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(context, 12, warna: w.teksLembut),
                        ),
                        if (widget.tampilKota)
                          Text(
                            umkm.kota,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: w.teksLembut,
                            ),
                          ),
                        const SizedBox(height: 6),
                        _BarisRating(produk: p),
                        const SizedBox(height: 8),
                        Text(
                          p.hargaRupiah,
                          style: Huruf.isi(
                            context,
                            17,
                            warna: w.aksen,
                            tebal: FontWeight.w800,
                          ),
                        ),
                      ],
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

class _BarisRating extends StatelessWidget {
  final Product produk;
  const _BarisRating({required this.produk});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final m = UlasanModel.instance;
        final gaya = Huruf.isi(
          context,
          11.5,
          warna: w.emas,
          tebal: FontWeight.w500,
        );
        return Text.rich(
          TextSpan(
            style: gaya,
            children: [
              const TextSpan(text: '★ '),
              TextSpan(
                text:
                    '${angkaKoma(m.rata(produk.id))} (${m.jumlah(produk.id)})',
              ),
              const TextSpan(text: '  •  '),
              TextSpan(text: produk.habis ? 'Habis' : 'Stok ${produk.stok}'),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

class _Lencana extends StatelessWidget {
  final String teks;
  const _Lencana({required this.teks});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: WM.marun.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: Huruf.isi(
          context,
          10.5,
          warna: Colors.white,
          tebal: FontWeight.w700,
        ),
      ),
    );
  }
}
