import 'package:flutter/material.dart';

import '../data/dummy_data.dart' show produkById;
import '../data/ulasan_data.dart';
import '../pages/keranjang_page.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import 'tekan.dart';
import 'ui_dasar.dart';

// =====================================================================
//  KOMPONEN ULASAN: bintang, ringkasan di kartu, daftar ulasan produk,
//  dan form memberi ulasan.
// =====================================================================

/// Warna bintang (emas hangat, sama di terang & gelap).
const Color _warnaBintang = Color(0xFFD9A441);

/// Bintang >= angka ini dianggap POSITIF, di bawahnya NEGATIF.
/// Dipakai untuk filter Positif/Negatif dan label di tiap ulasan.
const int _batasPositif = 4;

bool _adalahPositif(int bintang) => bintang >= _batasPositif;

String _teksSentimen(int bintang) =>
    _adalahPositif(bintang) ? 'Positif' : 'Negatif';

Color _warnaSentimen(BuildContext context, int bintang) =>
    _adalahPositif(bintang) ? context.wm.hijau : Colors.red.shade400;

String _koma(double n) => n.toStringAsFixed(1).replaceAll('.', ',');

String _ribu(int n) => n >= 1000 ? '${_koma(n / 1000)} rb' : '$n';

String _tglPendek(DateTime d) {
  const bulan = [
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
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

/// Jumlah terjual = angka awal + terjual lewat aplikasi (semua pembeli).
int jumlahTerjual(int produkId) =>
    UlasanModel.instance.terjualDasar(produkId) +
    (produkById(produkId)?.terjual ?? 0);

// ---------------------------------------------------------------------
//  BARIS BINTANG
// ---------------------------------------------------------------------

class BarisBintang extends StatelessWidget {
  final double nilai;
  final double ukuran;

  const BarisBintang({super.key, required this.nilai, this.ukuran = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            nilai >= i + 1
                ? Icons.star_rounded
                : (nilai >= i + 0.5
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
            size: ukuran,
            color: _warnaBintang,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  RINGKASAN DI KARTU PRODUK:  ★ 4,6 (174) · Terjual 520
// ---------------------------------------------------------------------

class RingkasUlasan extends StatelessWidget {
  final int produkId;
  final WrapAlignment alignment;

  const RingkasUlasan({
    super.key,
    required this.produkId,
    this.alignment = WrapAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        UlasanModel.instance,
        PesananModel.instance,
      ]),
      builder: (context, _) {
        final m = UlasanModel.instance;
        final jumlah = m.jumlah(produkId);
        final gaya = Huruf.isi(context, 12, warna: context.wm.teksLembut);

        return Wrap(
          alignment: alignment,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            const Icon(Icons.star_rounded, size: 16, color: _warnaBintang),
            Text(
              jumlah == 0 ? 'Belum ada ulasan' : _koma(m.rata(produkId)),
              style: Huruf.isi(context, 12, tebal: FontWeight.w700),
            ),
            if (jumlah > 0) Text('($jumlah)', style: gaya),
            Text('·', style: gaya),
            Text('Terjual ${_ribu(jumlahTerjual(produkId))}', style: gaya),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
//  BAGIAN "ULASAN PEMBELI" DI HALAMAN DETAIL
// ---------------------------------------------------------------------

class UlasanProduk extends StatefulWidget {
  final int produkId;

  const UlasanProduk({super.key, required this.produkId});

  @override
  State<UlasanProduk> createState() => _UlasanProdukState();
}

class _UlasanProdukState extends State<UlasanProduk> {
  // Nilai filter: 1..5 = bintang tertentu, sisanya jenis ulasan.
  static const int _fSemua = 0;
  static const int _fPositif = -1;
  static const int _fNegatif = -2;

  int _filter = _fSemua;
  bool _lihatSemua = false;

  bool _cocok(Ulasan u) {
    if (_filter == _fPositif) return _adalahPositif(u.bintang);
    if (_filter == _fNegatif) return !_adalahPositif(u.bintang);
    if (_filter >= 1) return u.bintang == _filter;
    return true;
  }

  void _pilih(int nilai) {
    setState(() {
      _filter = _filter == nilai && nilai != _fSemua ? _fSemua : nilai;
      _lihatSemua = false;
    });
  }

  String _teksKosong() {
    if (_filter >= 1) {
      return 'Belum ada ulasan bintang $_filter dengan komentar';
    }
    if (_filter == _fPositif) return 'Belum ada ulasan positif dengan komentar';
    if (_filter == _fNegatif) return 'Belum ada ulasan negatif dengan komentar';
    return 'Belum ada ulasan';
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final m = UlasanModel.instance;
        final id = widget.produkId;
        final jumlah = m.jumlah(id);
        final rata = m.rata(id);
        final d = m.distribusi(id);

        final terfilter = m.daftar(id).where(_cocok).toList();
        final tampil = _lihatSemua ? terfilter : terfilter.take(5).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ----- Ringkasan + sebaran bintang -----
            Kartu(
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Column(
                      children: [
                        Text(
                          jumlah == 0 ? '-' : _koma(rata),
                          style: Huruf.judul(context, 38, warna: w.aksen),
                        ),
                        const SizedBox(height: 2),
                        BarisBintang(nilai: rata, ukuran: 15),
                        const SizedBox(height: 4),
                        Text(
                          '$jumlah ulasan',
                          style: Huruf.isi(context, 12, warna: w.teksLembut),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      children: [
                        for (var s = 5; s >= 1; s--)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.5),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 12,
                                  child: Text(
                                    '$s',
                                    style: Huruf.isi(
                                      context,
                                      12,
                                      tebal: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 13,
                                  color: _warnaBintang,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(
                                        begin: 0,
                                        end: jumlah == 0
                                            ? 0
                                            : d[s - 1] / jumlah,
                                      ),
                                      duration: const Duration(
                                        milliseconds: 700,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      builder: (_, v, _) =>
                                          LinearProgressIndicator(
                                            value: v,
                                            minHeight: 7,
                                            color: _warnaBintang,
                                            backgroundColor: w.lembut,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 30,
                                  child: Text(
                                    '${d[s - 1]}',
                                    textAlign: TextAlign.right,
                                    style: Huruf.isi(
                                      context,
                                      11,
                                      warna: w.teksLembut,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ----- Filter: Semua / Positif / Negatif / 5..1 bintang -----
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ChipFilter(
                    teks: 'Semua',
                    aktif: _filter == _fSemua,
                    onTap: () => _pilih(_fSemua),
                  ),
                  _ChipFilter(
                    teks: 'Positif',
                    ikon: Icons.thumb_up_alt_outlined,
                    aktif: _filter == _fPositif,
                    onTap: () => _pilih(_fPositif),
                  ),
                  _ChipFilter(
                    teks: 'Negatif',
                    ikon: Icons.thumb_down_alt_outlined,
                    aktif: _filter == _fNegatif,
                    onTap: () => _pilih(_fNegatif),
                  ),
                  for (var s = 5; s >= 1; s--)
                    _ChipFilter(
                      teks: '$s',
                      ikon: Icons.star_rounded,
                      ikonDiAkhir: true,
                      aktif: _filter == s,
                      onTap: () => _pilih(s),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              'Ulasan dengan komentar • ${terfilter.length}',
              style: Huruf.isi(context, 12, warna: w.teksLembut),
            ),
            const SizedBox(height: 10),

            // ----- Daftar ulasan (positif ke negatif) -----
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  if (tampil.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          _teksKosong(),
                          style: Huruf.isi(context, 13, warna: w.teksLembut),
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < tampil.length; i++)
                      MunculPelan(
                        key: ValueKey(
                          '${tampil[i].id}|${tampil[i].nama}|$i|$_filter',
                        ),
                        jeda: (i * 40).clamp(0, 240),
                        child: KartuUlasan(
                          ulasan: tampil[i],
                          bawah: _AksiHapus(ulasan: tampil[i]),
                        ),
                      ),
                ],
              ),
            ),

            if (terfilter.length > 5)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _lihatSemua = !_lihatSemua),
                  child: Text(
                    _lihatSemua
                        ? 'Tampilkan lebih sedikit'
                        : 'Lihat semua ulasan (${terfilter.length})',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChipFilter extends StatelessWidget {
  final String teks;
  final IconData? ikon;
  final bool ikonDiAkhir;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipFilter({
    required this.teks,
    required this.aktif,
    required this.onTap,
    this.ikon,
    this.ikonDiAkhir = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final warna = aktif ? Colors.white : w.teks;
    final gambarIkon = ikon == null
        ? null
        : Icon(
            ikon,
            size: 15,
            color: aktif
                ? Colors.white
                : (ikon == Icons.star_rounded ? _warnaBintang : w.teksLembut),
          );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tekan(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: aktif ? w.aksen : w.lembut,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (gambarIkon != null && !ikonDiAkhir) ...[
                gambarIkon,
                const SizedBox(width: 5),
              ],
              Text(
                teks,
                style: Huruf.isi(
                  context,
                  12.5,
                  warna: warna,
                  tebal: FontWeight.w600,
                ),
              ),
              if (gambarIkon != null && ikonDiAkhir) ...[
                const SizedBox(width: 3),
                gambarIkon,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu ulasan. [bawah] dipakai panel penjual untuk tombol balas.
class KartuUlasan extends StatelessWidget {
  final Ulasan ulasan;
  final Widget? atas;
  final Widget? bawah;

  const KartuUlasan({super.key, required this.ulasan, this.atas, this.bawah});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final u = ulasan;
    final warna = _warnaSentimen(context, u.bintang);
    final inisial = u.nama.isEmpty ? '?' : u.nama[0].toUpperCase();

    Widget pil(String teks, {IconData? ikon, Color? warnaTeks, Color? latar}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: latar ?? w.lembut,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null) ...[
                Icon(ikon, size: 13, color: warnaTeks ?? w.aksen),
                const SizedBox(width: 4),
              ],
              Text(
                teks,
                style: Huruf.isi(
                  context,
                  11,
                  warna: warnaTeks ?? w.aksen,
                  tebal: FontWeight.w700,
                ),
              ),
            ],
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: w.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?atas,
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: w.lembut,
                child: Text(
                  inisial,
                  style: Huruf.isi(
                    context,
                    14,
                    warna: w.aksen,
                    tebal: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            u.nama,
                            overflow: TextOverflow.ellipsis,
                            style: Huruf.isi(
                              context,
                              13.5,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (u.dariPengguna) ...[
                          const SizedBox(width: 6),
                          pil(
                            'Pembeli',
                            ikon: Icons.verified_outlined,
                            warnaTeks: w.hijau,
                            latar: w.hijauLatar,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _tglPendek(u.waktu),
                      style: Huruf.isi(context, 11, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),
              pil(
                _teksSentimen(u.bintang),
                warnaTeks: warna,
                latar: warna.withValues(alpha: 0.1),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bintang + varian yang dibeli pengulas
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              BarisBintang(nilai: u.bintang.toDouble(), ukuran: 16),
              if (u.varian != null)
                pil('Varian: ${u.varian}', ikon: Icons.shopping_bag_outlined),
            ],
          ),
          if (u.komentar.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(u.komentar, style: Huruf.isi(context, 13.5, tinggi: 1.5)),
          ],

          // Balasan penjual
          if (u.sudahDibalas) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: w.lembut,
                borderRadius: BorderRadius.circular(14),
                border: Border(left: BorderSide(color: w.aksen, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.storefront_outlined, size: 15, color: w.aksen),
                      const SizedBox(width: 6),
                      Text(
                        'Balasan penjual',
                        style: Huruf.isi(
                          context,
                          12,
                          warna: w.aksen,
                          tebal: FontWeight.w700,
                        ),
                      ),
                      if (u.waktuBalasan != null) ...[
                        const Spacer(),
                        Text(
                          _tglPendek(u.waktuBalasan!),
                          style: Huruf.isi(context, 10.5, warna: w.teksLembut),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    u.balasan,
                    style: Huruf.isi(
                      context,
                      13,
                      warna: w.teksLembut,
                      tinggi: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
          ?bawah,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  TOMBOL "BERI ULASAN" DI HALAMAN LACAK (per produk)
// ---------------------------------------------------------------------

class TombolUlasan extends StatelessWidget {
  final Pesanan pesanan;
  final CartItem item;

  const TombolUlasan({super.key, required this.pesanan, required this.item});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final u = UlasanModel.instance.ulasanDari(pesanan.no, item.produk.id);

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: u != null
              ? Align(
                  key: const ValueKey('sudah'),
                  alignment: Alignment.centerRight,
                  child: Tekan(
                    tooltip: 'Ubah atau hapus ulasan',
                    onTap: () =>
                        bukaFormUlasan(context, pesanan, item, awal: u),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ulasanmu  ',
                            style: Huruf.isi(context, 12, warna: w.teksLembut),
                          ),
                          BarisBintang(nilai: u.bintang.toDouble(), ukuran: 18),
                          const SizedBox(width: 6),
                          Icon(Icons.edit_outlined, size: 16, color: w.aksen),
                        ],
                      ),
                    ),
                  ),
                )
              : Align(
                  key: const ValueKey('belum'),
                  alignment: Alignment.centerRight,
                  child: Tekan(
                    onTap: () => bukaFormUlasan(context, pesanan, item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: w.lembut,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_outline_rounded,
                            size: 18,
                            color: w.aksen,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Beri ulasan',
                            style: Huruf.isi(
                              context,
                              13,
                              warna: w.aksen,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
//  FORM MEMBERI ULASAN
// ---------------------------------------------------------------------

Future<void> bukaFormUlasan(
  BuildContext context,
  Pesanan pesanan,
  CartItem item, {
  Ulasan? awal,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _FormUlasan(pesanan: pesanan, item: item, awal: awal),
  );
}

class _FormUlasan extends StatefulWidget {
  final Pesanan pesanan;
  final CartItem item;

  /// Diisi kalau mengubah ulasan yang sudah ada.
  final Ulasan? awal;

  const _FormUlasan({required this.pesanan, required this.item, this.awal});

  @override
  State<_FormUlasan> createState() => _FormUlasanState();
}

class _FormUlasanState extends State<_FormUlasan> {
  static const _label = [
    'Sangat buruk',
    'Buruk',
    'Cukup',
    'Bagus',
    'Sangat bagus',
  ];

  late final _komentar = TextEditingController(text: widget.awal?.komentar);
  late int _nilai = widget.awal?.bintang ?? 0;
  bool _memproses = false;

  void _kabar(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _simpanUbahan() async {
    setState(() => _memproses = true);
    try {
      await UlasanModel.instance.ubah(
        widget.awal!,
        bintang: _nilai,
        komentar: _komentar.text,
      );
      if (!mounted) return;
      _kabar('Ulasan diperbarui');
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _memproses = false);
      _kabar('Gagal menyimpan ulasan. Coba lagi.');
    }
  }

  Future<void> _hapus() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ulasan?', style: Huruf.judul(ctx, 20)),
        content: const Text('Ulasan dan balasan penjualnya akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    setState(() => _memproses = true);
    try {
      await UlasanModel.instance.hapus(widget.awal!);
      if (!mounted) return;
      _kabar('Ulasan dihapus');
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _memproses = false);
      _kabar('Gagal menghapus ulasan.');
    }
  }

  @override
  void dispose() {
    _komentar.dispose();
    super.dispose();
  }

  void _kirim() {
    UlasanModel.instance.tambah(
      Ulasan(
        produkId: widget.item.produk.id,
        nama: widget.pesanan.alamat.nama,
        bintang: _nilai,
        komentar: _komentar.text.trim(),
        waktu: DateTime.now(),
        varian: widget.item.varian.label,
        noPesanan: widget.pesanan.no,
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Terima kasih atas ulasanmu!')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = widget.item.produk;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          18 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FotoProduk(produk: p, ukuran: 62),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.judul(context, 17),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Varian: ${widget.item.varian.label}',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: 30, color: w.garis),
            Text(
              'Bagaimana kualitas produknya?',
              style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  Tekan(
                    onTap: () => setState(() => _nilai = i),
                    skalaTekan: 0.8,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AnimatedScale(
                        scale: i <= _nilai ? 1.12 : 1.0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          i <= _nilai
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 44,
                          color: _warnaBintang,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  _nilai == 0
                      ? 'Ketuk bintang untuk menilai'
                      : _label[_nilai - 1],
                  key: ValueKey(_nilai),
                  style: Huruf.isi(
                    context,
                    13.5,
                    warna: _nilai == 0 ? w.teksLembut : w.aksen,
                    tebal: _nilai == 0 ? FontWeight.w400 : FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _komentar,
              maxLines: 4,
              maxLength: 300,
              decoration: const InputDecoration(
                hintText: 'Ceritakan pengalamanmu (opsional)',
              ),
            ),
            const SizedBox(height: 8),
            TombolUtama(
              teks: widget.awal == null ? 'Kirim ulasan' : 'Simpan perubahan',
              memuat: _memproses,
              onPressed: _nilai == 0 || _memproses
                  ? null
                  : (widget.awal == null ? _kirim : _simpanUbahan),
            ),
            if (widget.awal != null)
              Center(
                child: TextButton.icon(
                  onPressed: _memproses ? null : _hapus,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus ulasan'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tombol hapus di halaman produk: untuk pemilik ulasan dan admin.
/// (Mengubah ulasan dilakukan dari Pesanan saya > Lacak pesanan.)
class _AksiHapus extends StatelessWidget {
  final Ulasan ulasan;

  const _AksiHapus({required this.ulasan});

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.uid;
    final milikku = uid != null && ulasan.uid == uid;
    final admin = ProfilService.instance.adalahAdmin;
    if (ulasan.id.isEmpty || !(milikku || admin)) return const SizedBox();
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
        icon: const Icon(Icons.delete_outline, size: 17),
        label: Text(milikku ? 'Hapus ulasanku' : 'Hapus (admin)'),
        onPressed: () async {
          final ya = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('Hapus ulasan?', style: Huruf.judul(ctx, 20)),
              content: Text(
                milikku
                    ? 'Ulasanmu akan dihapus dari produk ini.'
                    : 'Ulasan dari ${ulasan.nama} akan dihapus permanen.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Hapus'),
                ),
              ],
            ),
          );
          if (ya != true || !context.mounted) return;
          final m = ScaffoldMessenger.of(context);
          try {
            await UlasanModel.instance.hapus(ulasan);
            m.showSnackBar(const SnackBar(content: Text('Ulasan dihapus')));
          } catch (_) {
            m.showSnackBar(
              const SnackBar(content: Text('Gagal menghapus ulasan.')),
            );
          }
        },
      ),
    );
  }
}
