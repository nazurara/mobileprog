import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/favorit_data.dart';
import '../models/product.dart';
import '../widgets/hover_besar.dart';
import '../widgets/ulasan_widgets.dart';
import 'detail_page.dart';
import 'keranjang_page.dart';

// =====================================================================
//  HALAMAN FAVORIT SAYA
// =====================================================================

class FavoritPage extends StatelessWidget {
  /// true = dipakai sebagai tab di menu bawah (tanpa tombol kembali).
  final bool sebagaiTab;

  const FavoritPage({super.key, this.sebagaiTab = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Di Chrome, bagian luar kolom ini abu-abu supaya terlihat seperti HP.
      backgroundColor: const Color(0xFFE9E2DC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Material(
            color: const Color(0xFFF7F2EE),
            child: ListenableBuilder(
              listenable: FavoritModel.instance,
              builder: (context, _) {
                // Cocokkan id favorit dengan produk di daftar.
                final daftar = <Product>[];
                for (final id in FavoritModel.instance.ids) {
                  for (final p in daftarProduk) {
                    if (p.id == id) daftar.add(p);
                  }
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          _Header(jumlah: daftar.length),
                          if (daftar.isEmpty)
                            _kosong(context)
                          else
                            ...daftar.map((p) => _KartuFavorit(produk: p)),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                    if (!sebagaiTab) _barBawah(context),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _kosong(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        children: [
          const Icon(Icons.favorite_border, size: 72, color: Colors.black26),
          const SizedBox(height: 12),
          const Text(
            'Belum ada favorit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk ikon hati di produk untuk menyimpannya di sini',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _barBawah(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: HoverBesar(
          skala: 1.03,
          child: FilledButton.icon(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  HEADER
// ---------------------------------------------------------------------

class _Header extends StatelessWidget {
  final int jumlah;

  const _Header({required this.jumlah});

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [warna, Color.lerp(warna, Colors.black, 0.3)!],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                  border: Border.all(color: Colors.white38, width: 2),
                ),
                child: const Icon(
                  Icons.favorite,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Favorit Saya',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                jumlah == 0 ? 'Belum ada produk' : '$jumlah produk tersimpan',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KARTU PRODUK FAVORIT
// ---------------------------------------------------------------------

class _KartuFavorit extends StatelessWidget {
  final Product produk;

  const _KartuFavorit({required this.produk});

  void _hapus(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    FavoritModel.instance.hapus(produk.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${produk.nama} dihapus dari favorit'),
          duration: const Duration(seconds: 2),
          // Tanpa ini, notifikasi yang punya tombol tidak hilang sendiri.
          persist: false,
          action: SnackBarAction(
            label: 'BATAL',
            onPressed: () => FavoritModel.instance.tambah(produk.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetailPage(produk: produk)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 92,
                    height: 92,
                    child: _Gambar(path: produk.gambar, ikon: produk.ikon),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        produk.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        produk.kategori,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      RingkasUlasan(
                        produkId: produk.id,
                        alignment: WrapAlignment.start,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        produk.hargaRupiah,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      HoverBesar(
                        child: FilledButton.icon(
                          onPressed: () => tambahKeKeranjang(context, produk),
                          icon: const Icon(Icons.add_shopping_cart, size: 16),
                          label: const Text('Keranjang'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            textStyle: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Hati terisi: ketuk untuk menghapus (ada tombol BATAL)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => _hapus(context),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.favorite,
                        color: tema.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gambar produk kecil; kalau tidak ada, tampil ikon kategori.
class _Gambar extends StatelessWidget {
  final String path;
  final IconData ikon;

  const _Gambar({required this.path, required this.ikon});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: Theme.of(context).colorScheme.primaryContainer,
      alignment: Alignment.center,
      child: Icon(ikon, size: 32),
    );

    if (path.isEmpty) return placeholder;

    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => placeholder,
    );
  }
}
