import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import 'gambar.dart';
import 'tekan.dart';

// =====================================================================
//  KOMPONEN DASAR YANG DIPAKAI BANYAK HALAMAN
//  Kartu, judul halaman, stepper jumlah, foto kecil produk, baris rincian.
// =====================================================================

/// Kotak putih bersudut bulat (ikut tema terang/gelap).
class Kartu extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? warna;
  final VoidCallback? onTap;

  const Kartu({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.warna,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final isi = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: warna ?? w.kartu,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: w.garis),
      ),
      child: child,
    );
    if (onTap == null) return isi;
    return Tekan(onTap: onTap, skalaTekan: 0.985, child: isi);
  }
}

/// Judul halaman: tombol kembali + judul serif (+ subjudul).
class JudulHalaman extends StatelessWidget {
  final String judul;
  final String? sub;
  final Widget? aksi;
  final bool tombolKembali;

  const JudulHalaman(
    this.judul, {
    super.key,
    this.sub,
    this.aksi,
    this.tombolKembali = true,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final bisaKembali = tombolKembali && Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (bisaKembali) ...[
                TombolBulat(
                  ikon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Kembali',
                  onTap: () => Navigator.of(context).maybePop(),
                  tanpaLatar: true,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(child: Text(judul, style: Huruf.judul(context, 28))),
              ?aksi,
            ],
          ),
          if (sub != null) ...[
            const SizedBox(height: 6),
            Text(sub!, style: Huruf.isi(context, 13.5, warna: w.teksLembut)),
          ],
        ],
      ),
    );
  }
}

/// Tombol bulat kecil (kembali, hati, tutup) dengan animasi tekan.
class TombolBulat extends StatelessWidget {
  final IconData ikon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double ukuran;
  final Color? warnaIkon;
  final bool tanpaLatar;

  const TombolBulat({
    super.key,
    required this.ikon,
    required this.onTap,
    this.tooltip,
    this.ukuran = 40,
    this.warnaIkon,
    this.tanpaLatar = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      tooltip: tooltip,
      skalaTekan: 0.9,
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: tanpaLatar
            ? null
            : BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
        child: Icon(
          ikon,
          size: ukuran * 0.46,
          color: warnaIkon ?? (tanpaLatar ? w.teks : WM.teks),
        ),
      ),
    );
  }
}

/// Pengatur jumlah:  −  2  +
class StepperJumlah extends StatelessWidget {
  final int nilai;
  final VoidCallback? onKurang;
  final VoidCallback? onTambah;
  final bool kecil;

  const StepperJumlah({
    super.key,
    required this.nilai,
    required this.onKurang,
    required this.onTambah,
    this.kecil = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final t = kecil ? 34.0 : 42.0;

    Widget tombol(IconData ikon, VoidCallback? aksi) => Tekan(
      onTap: aksi,
      skalaTekan: 0.85,
      child: SizedBox(
        width: t,
        height: t,
        child: Icon(
          ikon,
          size: kecil ? 16 : 18,
          color: aksi == null ? w.garis : w.teks,
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: w.garis),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tombol(Icons.remove_rounded, onKurang),
          SizedBox(
            width: kecil ? 26 : 34,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text(
                '$nilai',
                key: ValueKey(nilai),
                textAlign: TextAlign.center,
                style: Huruf.isi(
                  context,
                  kecil ? 14 : 16,
                  tebal: FontWeight.w700,
                ),
              ),
            ),
          ),
          tombol(Icons.add_rounded, onTambah),
        ],
      ),
    );
  }
}

/// Foto produk kecil bersudut bulat.
class FotoProduk extends StatelessWidget {
  final Product produk;
  final double ukuran;
  final double sudut;

  const FotoProduk({
    super.key,
    required this.produk,
    this.ukuran = 64,
    this.sudut = 14,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ClipRRect(
      borderRadius: BorderRadius.circular(sudut),
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: Gambar(
          produk.gambar,
          cadangan: Container(
            color: w.lembut,
            alignment: Alignment.center,
            child: Icon(produk.ikon, color: w.aksen, size: ukuran * 0.4),
          ),
        ),
      ),
    );
  }
}

/// Baris "Label ........ Nilai" untuk rincian pembayaran.
class BarisRincian extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  final Color? warnaNilai;
  final double ukuran;

  const BarisRincian(
    this.label,
    this.nilai, {
    super.key,
    this.tebal = false,
    this.warnaNilai,
    this.ukuran = 13.5,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Huruf.isi(
                context,
                ukuran,
                warna: tebal ? w.teks : w.teksLembut,
                tebal: tebal ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            nilai,
            textAlign: TextAlign.right,
            style: Huruf.isi(
              context,
              ukuran,
              warna: warnaNilai ?? w.teks,
              tebal: tebal ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar bawah melayang: info di kiri, tombol di kanan.
class BarBawah extends StatelessWidget {
  final Widget kiri;
  final Widget tombol;

  const BarBawah({super.key, required this.kiri, required this.tombol});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Container(
      decoration: BoxDecoration(
        color: w.latar,
        border: Border(top: BorderSide(color: w.garis)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(child: kiri),
                  const SizedBox(width: 12),
                  tombol,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak centang bulat-persegi marun dengan animasi.
class Centang extends StatelessWidget {
  final bool nilai;
  final ValueChanged<bool> onUbah;

  const Centang({super.key, required this.nilai, required this.onUbah});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: () => onUbah(!nilai),
      skalaTekan: 0.85,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: nilai ? w.aksen : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: nilai ? w.aksen : w.teksLembut, width: 1.6),
        ),
        child: AnimatedScale(
          scale: nilai ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}

/// Animasi muncul: pudar + naik sedikit, bisa diberi jeda.
class MunculPelan extends StatelessWidget {
  final Widget child;
  final int jeda;

  const MunculPelan({super.key, required this.child, this.jeda = 0});

  @override
  Widget build(BuildContext context) {
    final total = 420 + jeda;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(jeda / total, 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

/// Membuat widget `const` di bawahnya ikut digambar ulang saat data
/// berubah. Widget const tidak otomatis ikut berubah walau induknya
/// digambar ulang; panggil `Penyegar.ikuti(context)` di awal build()
/// widget tersebut supaya ikut diperbarui.
class Penyegar extends InheritedWidget {
  final int versi;

  const Penyegar({super.key, required this.versi, required super.child});

  static void ikuti(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Penyegar>();

  @override
  bool updateShouldNotify(Penyegar old) => old.versi != versi;
}
