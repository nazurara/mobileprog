import '../widgets/gambar.dart';
import 'umkm_page.dart';

import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/ulasan_data.dart';
import '../data/umkm_data.dart';
import '../models/product.dart';
import '../models/umkm.dart';
import '../services/katalog_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/tekan.dart';
import '../widgets/ulasan_widgets.dart' show jumlahTerjual;

// =====================================================================
//  JELAJAH: semua produk dari 6 UMKM
//  Cari (nama produk / UMKM / kota), chip cepat (Semua, Terlaris,
//  Rating 4,8+), dan lembar Filter (kategori + urutan).
// =====================================================================

enum UrutJelajah {
  rekomendasi,
  terlaris,
  ratingTertinggi,
  hargaTermurah,
  hargaTermahal,
}

extension on UrutJelajah {
  String get label => switch (this) {
    UrutJelajah.rekomendasi => 'Rekomendasi',
    UrutJelajah.terlaris => 'Terlaris',
    UrutJelajah.ratingTertinggi => 'Rating tertinggi',
    UrutJelajah.hargaTermurah => 'Harga termurah',
    UrutJelajah.hargaTermahal => 'Harga termahal',
  };
}

/// Permintaan dari halaman lain (mis. Beranda: ketuk kategori "Keripik").
class PermintaanJelajah {
  final String? kategori;
  final UrutJelajah? urut;
  final bool fokusCari;

  const PermintaanJelajah({this.kategori, this.urut, this.fokusCari = false});
}

final ValueNotifier<PermintaanJelajah?> permintaanJelajah =
    ValueNotifier<PermintaanJelajah?>(null);

class JelajahPage extends StatefulWidget {
  const JelajahPage({super.key});

  @override
  State<JelajahPage> createState() => _JelajahPageState();
}

class _JelajahPageState extends State<JelajahPage> {
  final _cari = TextEditingController();
  final _fokus = FocusNode();
  final _gulir = ScrollController();

  String? _kategori; // null = semua kategori
  UrutJelajah _urut = UrutJelajah.rekomendasi;
  bool _ratingTinggi = false;

  @override
  void initState() {
    super.initState();
    permintaanJelajah.addListener(_terimaPermintaan);
    _terimaPermintaan();
  }

  @override
  void dispose() {
    permintaanJelajah.removeListener(_terimaPermintaan);
    _cari.dispose();
    _fokus.dispose();
    _gulir.dispose();
    super.dispose();
  }

  void _terimaPermintaan() {
    final p = permintaanJelajah.value;
    if (p == null) return;
    permintaanJelajah.value = null;
    setState(() {
      _kategori = p.kategori;
      _urut = p.urut ?? UrutJelajah.rekomendasi;
      _ratingTinggi = false;
      _cari.clear();
    });
    if (_gulir.hasClients) _gulir.jumpTo(0);
    if (p.fokusCari) {
      // Tunggu tab tampil dulu, baru buka keyboard.
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _fokus.requestFocus();
      });
    }
  }

  void _reset() => setState(() {
    _kategori = null;
    _urut = UrutJelajah.rekomendasi;
    _ratingTinggi = false;
  });

  List<Product> get _hasil {
    final kata = _cari.text.trim().toLowerCase();
    final ulasan = UlasanModel.instance;

    final daftar = daftarProduk.where((p) {
      if (_kategori != null && p.kategori != _kategori) return false;
      if (_ratingTinggi && ulasan.rata(p.id) < 4.8) return false;
      if (kata.isEmpty) return true;
      final u = p.umkm;
      return p.nama.toLowerCase().contains(kata) ||
          p.kategori.toLowerCase().contains(kata) ||
          u.nama.toLowerCase().contains(kata) ||
          u.kota.toLowerCase().contains(kata);
    }).toList();

    switch (_urut) {
      case UrutJelajah.rekomendasi:
        break; // urutan katalog
      case UrutJelajah.terlaris:
        daftar.sort(
          (a, b) => jumlahTerjual(b.id).compareTo(jumlahTerjual(a.id)),
        );
      case UrutJelajah.ratingTertinggi:
        daftar.sort((a, b) => ulasan.rata(b.id).compareTo(ulasan.rata(a.id)));
      case UrutJelajah.hargaTermurah:
        daftar.sort((a, b) => a.harga.compareTo(b.harga));
      case UrutJelajah.hargaTermahal:
        daftar.sort((a, b) => b.harga.compareTo(a.harga));
    }
    return daftar;
  }

  int get _jumlahFilter =>
      (_kategori != null ? 1 : 0) +
      (_urut != UrutJelajah.rekomendasi && _urut != UrutJelajah.terlaris
          ? 1
          : 0);

  Future<void> _bukaFilter() async {
    final hasil = await showModalBottomSheet<(String?, UrutJelajah)>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _LembarFilter(kategori: _kategori, urut: _urut),
    );
    if (hasil == null) return;
    setState(() {
      _kategori = hasil.$1;
      _urut = hasil.$2;
    });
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
            UlasanModel.instance,
            KatalogService.instance,
          ]),
          builder: (context, _) {
            final hasil = _hasil;
            final umkm = _kategori == null ? null : umkmKategori(_kategori!);

            return LayoutBuilder(
              builder: (context, ukuran) {
                // Grid ikut dibatasi 1240 px dan berada di tengah layar lebar.
                final tepiGrid = ukuran.maxWidth > 1240
                    ? (ukuran.maxWidth - 1240) / 2 + tepi
                    : tepi;
                return GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  behavior: HitTestBehavior.translucent,
                  child: CustomScrollView(
                    controller: _gulir,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      // ----- Judul -----
                      SliverToBoxAdapter(
                        child: BatasLebar(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(tepi, 18, tepi, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Jelajah ranah Minang',
                                  style: Huruf.judul(context, 28),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${daftarKategori.length} kategori  •  '
                                  '${daftarUmkm.length} UMKM pilihan',
                                  style: Huruf.isi(
                                    context,
                                    13,
                                    warna: w.teksLembut,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _KolomCari(
                                  controller: _cari,
                                  fokus: _fokus,
                                  onUbah: () => setState(() {}),
                                ),
                                const SizedBox(height: 14),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // ----- Chip filter (tetap di atas saat digulir) -----
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _HeaderChip(
                          warnaLatar: w.latar,
                          anak: BatasLebar(
                            alignment: Alignment.center,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: tepi),
                              child: Row(
                                children: [
                                  _Chip(
                                    label: 'Semua',
                                    aktif:
                                        _kategori == null &&
                                        !_ratingTinggi &&
                                        _urut == UrutJelajah.rekomendasi,
                                    onTap: _reset,
                                  ),
                                  _Chip(
                                    label: 'Terlaris',
                                    aktif: _urut == UrutJelajah.terlaris,
                                    onTap: () => setState(
                                      () =>
                                          _urut = _urut == UrutJelajah.terlaris
                                          ? UrutJelajah.rekomendasi
                                          : UrutJelajah.terlaris,
                                    ),
                                  ),
                                  _Chip(
                                    label: 'Rating 4,8+',
                                    aktif: _ratingTinggi,
                                    onTap: () => setState(
                                      () => _ratingTinggi = !_ratingTinggi,
                                    ),
                                  ),
                                  if (_kategori != null)
                                    _Chip(
                                      label: _kategori!,
                                      aktif: true,
                                      ikonHapus: true,
                                      onTap: () =>
                                          setState(() => _kategori = null),
                                    ),
                                  _Chip(
                                    label: _jumlahFilter > 0
                                        ? 'Filter ($_jumlahFilter)'
                                        : 'Filter',
                                    ikon: Icons.tune_rounded,
                                    aktif: false,
                                    onTap: _bukaFilter,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // ----- Kartu UMKM saat satu kategori dipilih -----
                      if (umkm != null)
                        SliverToBoxAdapter(
                          child: BatasLebar(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(tepi, 6, tepi, 14),
                              child: _KartuUmkm(umkm: umkm),
                            ),
                          ),
                        ),

                      // ----- Grid produk -----
                      if (hasil.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _Kosong(
                            onReset: () {
                              _cari.clear();
                              _reset();
                            },
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            tepiGrid,
                            6,
                            tepiGrid,
                            28,
                          ),
                          sliver: SliverLayoutBuilder(
                            builder: (context, c) {
                              final lebar = c.crossAxisExtent;
                              final kolom = kolomGrid(lebar);
                              const jarak = 14.0;
                              final lebarKartu =
                                  (lebar - jarak * (kolom - 1)) / kolom;
                              final skalaTeks = MediaQuery.textScalerOf(context)
                                  .scale(1);
                              final tinggi =
                                  lebarKartu * 0.86 +
                                  KartuProduk.tinggiTeks(
                                        kategori: true,
                                        kota: true,
                                      ) *
                                      skalaTeks.clamp(1.0, 1.4);
                              return SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: kolom,
                                      mainAxisSpacing: jarak,
                                      crossAxisSpacing: jarak,
                                      mainAxisExtent: tinggi,
                                    ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, i) => _Muncul(
                                    key: ValueKey(
                                      '${hasil[i].id}|$_kategori|$_urut|$_ratingTinggi',
                                    ),
                                    urutan: i,
                                    child: KartuProduk(
                                      key: ValueKey(hasil[i].id),
                                      produk: hasil[i],
                                      tampilKategori: true,
                                      tampilKota: true,
                                    ),
                                  ),
                                  childCount: hasil.length,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KOMPONEN
// ---------------------------------------------------------------------

class _KolomCari extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode fokus;
  final VoidCallback onUbah;

  const _KolomCari({
    required this.controller,
    required this.fokus,
    required this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return TextField(
      controller: controller,
      focusNode: fokus,
      onChanged: (_) => onUbah(),
      textInputAction: TextInputAction.search,
      style: Huruf.isi(context, 14.5),
      decoration: InputDecoration(
        hintText: 'Cari produk atau nama UMKM',
        prefixIcon: Icon(Icons.search_rounded, color: w.teksLembut),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus',
                icon: Icon(Icons.close_rounded, color: w.teksLembut),
                onPressed: () {
                  controller.clear();
                  onUbah();
                },
              ),
      ),
    );
  }
}

class _HeaderChip extends SliverPersistentHeaderDelegate {
  final Widget anak;
  final Color warnaLatar;

  _HeaderChip({required this.anak, required this.warnaLatar});

  @override
  double get minExtent => 54;
  @override
  double get maxExtent => 54;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: warnaLatar,
        boxShadow: overlaps
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.centerLeft,
      child: anak,
    );
  }

  @override
  bool shouldRebuild(_HeaderChip old) => true;
}

class _Chip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  final IconData? ikon;
  final bool ikonHapus;

  const _Chip({
    required this.label,
    required this.aktif,
    required this.onTap,
    this.ikon,
    this.ikonHapus = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final warnaTeks = aktif ? Colors.white : w.teks;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tekan(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: aktif ? w.aksen : w.lembut,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null) ...[
                Icon(ikon, size: 15, color: warnaTeks),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Huruf.isi(
                  context,
                  12.5,
                  warna: warnaTeks,
                  tebal: FontWeight.w600,
                ),
              ),
              if (ikonHapus) ...[
                const SizedBox(width: 6),
                Icon(Icons.close_rounded, size: 15, color: warnaTeks),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu kecil profil UMKM saat sanak memilih satu kategori.
class _KartuUmkm extends StatelessWidget {
  final Umkm umkm;
  const _KartuUmkm({required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return TweenAnimationBuilder<double>(
      key: ValueKey(umkm.id),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: child,
        ),
      ),
      child: Tekan(
        onTap: () => bukaProfilUmkm(context, umkm),
        skalaTekan: 0.985,
        child: Container(
          padding: const EdgeInsets.all(14),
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
                  width: 52,
                  height: 52,
                  child: Gambar(
                    umkm.foto,
                    cadangan: Container(
                      color: w.lembut,
                      child: Icon(Icons.storefront_outlined, color: w.aksen),
                    ),
                  ),
                ),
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
                    if (umkm.deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        umkm.deskripsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.isi(
                          context,
                          12.5,
                          warna: w.teksLembut,
                          tinggi: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (umkm.terverifikasi)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(Icons.verified_outlined, color: w.hijau),
                ),
              Icon(Icons.chevron_right_rounded, color: w.teksLembut),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu muncul bertahap (pudar + naik) sesuai urutannya.
class _Muncul extends StatelessWidget {
  final int urutan;
  final Widget child;
  const _Muncul({super.key, required this.urutan, required this.child});

  @override
  Widget build(BuildContext context) {
    final jeda = (urutan % 10) * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + jeda),
      curve: Interval(jeda / (380 + jeda), 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

class _Kosong extends StatelessWidget {
  final VoidCallback onReset;
  const _Kosong({required this.onReset});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 56, color: w.teksLembut),
          const SizedBox(height: 12),
          Text('Belum ketemu, sanak', style: Huruf.judul(context, 20)),
          const SizedBox(height: 6),
          Text(
            'Coba kata lain atau hapus filter.',
            textAlign: TextAlign.center,
            style: Huruf.isi(context, 13.5, warna: w.teksLembut),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 200,
            child: TombolUtama(
              teks: 'Hapus filter',
              sekunder: true,
              tinggi: 46,
              onPressed: onReset,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  LEMBAR FILTER
// ---------------------------------------------------------------------

class _LembarFilter extends StatefulWidget {
  final String? kategori;
  final UrutJelajah urut;

  const _LembarFilter({required this.kategori, required this.urut});

  @override
  State<_LembarFilter> createState() => _LembarFilterState();
}

class _LembarFilterState extends State<_LembarFilter> {
  late String? _kategori = widget.kategori;
  late UrutJelajah _urut = widget.urut;

  Widget _judul(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 6),
    child: Text(t, style: Huruf.isi(context, 14, tebal: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Saring oleh-oleh', style: Huruf.judul(context, 22)),
            const SizedBox(height: 14),
            _judul('Kategori & UMKM'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Chip(
                  label: 'Semua',
                  aktif: _kategori == null,
                  onTap: () => setState(() => _kategori = null),
                ),
                for (final k in daftarKategori)
                  _Chip(
                    label: '$k · ${umkmKategori(k)?.nama ?? ''}',
                    aktif: _kategori == k,
                    onTap: () => setState(() => _kategori = k),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _judul('Urutkan'),
            for (final u in UrutJelajah.values)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _urut = u),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _urut == u ? w.aksen : w.garis,
                            width: _urut == u ? 6 : 2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(u.label, style: Huruf.isi(context, 14)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TombolUtama(
                    teks: 'Atur ulang',
                    sekunder: true,
                    onPressed: () => setState(() {
                      _kategori = null;
                      _urut = UrutJelajah.rekomendasi;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TombolUtama(
                    teks: 'Terapkan',
                    onPressed: () => Navigator.pop(context, (_kategori, _urut)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
