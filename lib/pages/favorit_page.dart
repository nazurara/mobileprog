import 'package:flutter/material.dart';

import '../data/dummy_data.dart' show produkById;
import '../data/favorit_data.dart';
import '../data/keranjang_data.dart';
import '../data/ulasan_data.dart';
import '../data/umkm_data.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/kartu_produk.dart' show angkaKoma, bukaDetail;
import '../widgets/minta_masuk.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'app_shell.dart' show TabToko, bukaTab;

// =====================================================================
//  FAVORIT SANAK
//  Produk yang disimpan (per akun). Bisa diurutkan, langsung masuk
//  keranjang, atau dihapus (dengan tombol BATAL).
// =====================================================================

enum _Urut { terbaru, termurah, termahal, rating }

const Map<_Urut, String> _labelUrut = {
  _Urut.terbaru: 'Terbaru',
  _Urut.termurah: 'Harga termurah',
  _Urut.termahal: 'Harga termahal',
  _Urut.rating: 'Rating tertinggi',
};

class FavoritPage extends StatefulWidget {
  /// true = dipakai sebagai tab di menu (tanpa tombol kembali).
  final bool sebagaiTab;

  const FavoritPage({super.key, this.sebagaiTab = false});

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  _Urut _urut = _Urut.terbaru;

  List<Product> _daftar() {
    final hasil = FavoritModel.instance.ids.map(produkById).nonNulls.toList();
    final u = UlasanModel.instance;
    switch (_urut) {
      case _Urut.terbaru:
        break; // FavoritModel sudah urut terbaru di depan
      case _Urut.termurah:
        hasil.sort((a, b) => a.harga.compareTo(b.harga));
      case _Urut.termahal:
        hasil.sort((a, b) => b.harga.compareTo(a.harga));
      case _Urut.rating:
        hasil.sort((a, b) => u.rata(b.id).compareTo(u.rata(a.id)));
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tepi = context.tepi;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            FavoritModel.instance,
            KatalogService.instance,
            UlasanModel.instance,
            AuthService.instance,
          ]),
          builder: (context, _) {
            if (!AuthService.instance.sudahLogin) {
              return const AjakanMasuk(
                ikon: Icons.favorite_border,
                judul: 'Simpan oleh-oleh incaranmu',
                teks:
                    'Masuk dulu supaya produk favoritmu tersimpan dan tidak '
                    'hilang.',
              );
            }
            final daftar = _daftar();
            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 28),
              children: [
                BatasLebar(
                  maks: 1100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JudulHalaman(
                        'Favorit sanak',
                        sub: 'Simpan dulu, bawa pulang nanti.',
                        tombolKembali: !widget.sebagaiTab,
                      ),
                      const SizedBox(height: 14),
                      if (daftar.isEmpty)
                        const _Kosong()
                      else ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: w.aksen,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${daftar.length} produk tersimpan',
                                style: Huruf.isi(
                                  context,
                                  12,
                                  warna: Colors.white,
                                  tebal: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            PopupMenuButton<_Urut>(
                              initialValue: _urut,
                              onSelected: (u) => setState(() => _urut = u),
                              itemBuilder: (_) => [
                                for (final e in _labelUrut.entries)
                                  PopupMenuItem(
                                    value: e.key,
                                    child: Text(e.value),
                                  ),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Row(
                                  children: [
                                    Text(
                                      _labelUrut[_urut]!,
                                      style: Huruf.isi(
                                        context,
                                        12.5,
                                        warna: w.teksLembut,
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      color: w.teksLembut,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, c) {
                            final kolom = c.maxWidth >= 1000
                                ? 3
                                : c.maxWidth >= 640
                                ? 2
                                : 1;
                            const jarak = 14.0;
                            final lebar =
                                (c.maxWidth - jarak * (kolom - 1)) / kolom;
                            return Wrap(
                              spacing: jarak,
                              runSpacing: jarak,
                              children: [
                                for (var i = 0; i < daftar.length; i++)
                                  SizedBox(
                                    width: lebar,
                                    child: MunculPelan(
                                      key: ValueKey(daftar[i].id),
                                      jeda: i * 50,
                                      child: _KartuFavorit(produk: daftar[i]),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 28),
                        Center(
                          child: Text(
                            'Pilihan kecilmu, berarti besar bagi UMKM lokal.',
                            textAlign: TextAlign.center,
                            style: Huruf.isi(
                              context,
                              12.5,
                              warna: w.teksLembut,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _KartuFavorit extends StatelessWidget {
  final Product produk;
  const _KartuFavorit({required this.produk});

  void _hapus(BuildContext context) {
    final fav = FavoritModel.instance;
    fav.hapus(produk.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${produk.nama} dihapus dari favorit'),
          persist: false,
          action: SnackBarAction(
            label: 'BATAL',
            onPressed: () => fav.tambah(produk.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = produk;
    final u = UlasanModel.instance;
    final varian = p.varian.isNotEmpty
        ? p.varian.first
        : Varian('Standar', p.harga);

    return Kartu(
      padding: const EdgeInsets.all(12),
      onTap: () => bukaDetail(context, p),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              FotoProduk(produk: p, ukuran: 104, sudut: 16),
              const SizedBox(height: 8),
              Text(
                p.habis ? 'Habis' : 'Stok ${p.stok}',
                style: Huruf.isi(
                  context,
                  11.5,
                  warna: p.habis ? Colors.red : w.teksLembut,
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        p.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.isi(context, 15, tebal: FontWeight.w700),
                      ),
                    ),
                    Tekan(
                      tooltip: 'Hapus dari favorit',
                      onTap: () => _hapus(context),
                      skalaTekan: 0.8,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(Icons.favorite, color: w.aksen, size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${p.umkm.nama} • ${p.umkm.kota}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                ),
                const SizedBox(height: 8),
                Text(
                  '★ ${angkaKoma(u.rata(p.id))} (${u.jumlah(p.id)})',
                  style: Huruf.isi(
                    context,
                    11.5,
                    warna: w.emas,
                    tebal: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  p.hargaRupiah,
                  style: Huruf.isi(
                    context,
                    17,
                    warna: w.aksen,
                    tebal: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                TombolUtama(
                  teks: '+ Keranjang',
                  sekunder: true,
                  tinggi: 38,
                  onPressed: p.habis
                      ? null
                      : () => tambahKeKeranjang(context, p, varian: varian),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: MunculPelan(
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: w.lembut,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.favorite_border, size: 44, color: w.aksen),
              ),
              const SizedBox(height: 18),
              Text('Belum ada favorit', style: Huruf.judul(context, 22)),
              const SizedBox(height: 6),
              Text(
                'Ketuk ikon hati di produk untuk menyimpannya di sini.',
                textAlign: TextAlign.center,
                style: Huruf.isi(context, 13.5, warna: w.teksLembut),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: TombolUtama(
                  teks: 'Cari oleh-oleh',
                  ikonAkhir: Icons.arrow_forward_rounded,
                  onPressed: () => bukaTab(context, TabToko.jelajah),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
