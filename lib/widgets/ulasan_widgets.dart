import 'package:flutter/material.dart';

import '../data/ulasan_data.dart';
import '../pages/keranjang_page.dart';
import 'hover_besar.dart';

// =====================================================================
//  KOMPONEN ULASAN: bintang, ringkasan di kartu, daftar ulasan produk,
//  dan form memberi ulasan.
// =====================================================================

const Color _warnaBintang = Color(0xFFD4AF37);
const Color _emasMuda = Color(0xFFF3E2B3);

/// Bintang >= angka ini dianggap POSITIF, di bawahnya NEGATIF.
/// Dipakai untuk filter Positif/Negatif dan label di tiap ulasan.
const int _batasPositif = 4;

bool _adalahPositif(int bintang) => bintang >= _batasPositif;

String _teksSentimen(int bintang) =>
    _adalahPositif(bintang) ? 'Positif' : 'Negatif';

Color _warnaSentimen(int bintang) =>
    _adalahPositif(bintang) ? Colors.green.shade700 : Colors.red.shade700;

String _koma(double n) => n.toStringAsFixed(1).replaceAll('.', ',');

String _ribu(int n) => n >= 1000 ? '${_koma(n / 1000)} rb' : '$n';

String _tglPendek(DateTime d) {
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

/// Jumlah terjual = angka awal + barang di pesanan yang tidak dibatalkan.
int jumlahTerjual(int produkId) {
  var n = UlasanModel.instance.terjualDasar(produkId);
  for (final p in PesananModel.instance.daftar) {
    if (p.status == StatusPesanan.dibatalkan) continue;
    for (final b in p.barang) {
      if (b.produk.id == produkId) n += b.jumlah;
    }
  }
  return n;
}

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
        const gaya = TextStyle(fontSize: 12, color: Colors.black54);

        return Wrap(
          alignment: alignment,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            const Icon(Icons.star_rounded, size: 16, color: _warnaBintang),
            Text(
              jumlah == 0 ? 'Belum ada ulasan' : _koma(m.rata(produkId)),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            if (jumlah > 0) Text('($jumlah)', style: gaya),
            const Text('·', style: gaya),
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
      _filter = nilai;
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
    final tema = Theme.of(context);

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
            Row(
              children: [
                Icon(Icons.reviews_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Ulasan Pembeli',
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ----- Ringkasan + sebaran bintang -----
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 96,
                  child: Column(
                    children: [
                      Text(
                        jumlah == 0 ? '-' : _koma(rata),
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                      BarisBintang(nilai: rata, ukuran: 16),
                      const SizedBox(height: 4),
                      Text(
                        '$jumlah ulasan',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      for (var s = 5; s >= 1; s--)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 12,
                                child: Text(
                                  '$s',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: _warnaBintang,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: jumlah == 0 ? 0 : d[s - 1] / jumlah,
                                    minHeight: 6,
                                    color: _warnaBintang,
                                    backgroundColor: const Color(0xFFEDE5DE),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 32,
                                child: Text(
                                  '${d[s - 1]}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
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
            const SizedBox(height: 16),

            // ----- Filter jenis: Semua / Positif / Negatif -----
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filter == _fSemua,
                  showCheckmark: false,
                  onSelected: (_) => _pilih(_fSemua),
                ),
                ChoiceChip(
                  avatar: Icon(
                    Icons.thumb_up_alt_outlined,
                    size: 16,
                    color: Colors.green.shade700,
                  ),
                  label: const Text('Positif'),
                  selected: _filter == _fPositif,
                  showCheckmark: false,
                  onSelected: (_) => _pilih(_fPositif),
                ),
                ChoiceChip(
                  avatar: Icon(
                    Icons.thumb_down_alt_outlined,
                    size: 16,
                    color: Colors.red.shade700,
                  ),
                  label: const Text('Negatif'),
                  selected: _filter == _fNegatif,
                  showCheckmark: false,
                  onSelected: (_) => _pilih(_fNegatif),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // ----- Filter bintang: 5 / 4 / 3 / 2 / 1 -----
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var s = 5; s >= 1; s--)
                  ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$s'),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: _warnaBintang,
                        ),
                      ],
                    ),
                    selected: _filter == s,
                    showCheckmark: false,
                    onSelected: (_) => _pilih(s),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            Text(
              'Ulasan dengan komentar · ${terfilter.length}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),

            // ----- Daftar ulasan (positif ke negatif) -----
            if (tampil.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    _teksKosong(),
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
              )
            else
              for (final u in tampil) _KartuUlasan(ulasan: u),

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

class _KartuUlasan extends StatelessWidget {
  final Ulasan ulasan;

  const _KartuUlasan({required this.ulasan});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final u = ulasan;
    final warna = _warnaSentimen(u.bintang);
    final inisial = u.nama.isEmpty ? '?' : u.nama[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7F4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDE5DE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: _emasMuda,
                child: Text(
                  inisial,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: tema.colorScheme.primary,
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
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (u.dariPengguna) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: _emasMuda,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Ulasanmu',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: tema.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      _tglPendek(u.waktu),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _teksSentimen(u.bintang),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: warna,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Bintang + varian yang dibeli pengulas
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              BarisBintang(nilai: u.bintang.toDouble(), ukuran: 16),
              if (u.varian != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _emasMuda.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 13,
                        color: tema.colorScheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Varian: ${u.varian}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (u.komentar.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(u.komentar, style: const TextStyle(height: 1.4)),
          ],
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
    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final u = UlasanModel.instance.ulasanDari(pesanan.no, item.produk.id);

        if (u != null) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text(
                'Ulasanmu  ',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              BarisBintang(nilai: u.bintang.toDouble(), ukuran: 18),
            ],
          );
        }

        return Align(
          alignment: Alignment.centerRight,
          child: HoverBesar(
            child: OutlinedButton.icon(
              onPressed: () => bukaFormUlasan(context, pesanan, item),
              icon: const Icon(Icons.star_outline_rounded, size: 18),
              label: const Text('Beri Ulasan'),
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
  CartItem item,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _FormUlasan(pesanan: pesanan, item: item),
  );
}

class _FormUlasan extends StatefulWidget {
  final Pesanan pesanan;
  final CartItem item;

  const _FormUlasan({required this.pesanan, required this.item});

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

  final _komentar = TextEditingController();
  int _nilai = 0;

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
    final tema = Theme.of(context);
    final p = widget.item.produk;

    final placeholder = Container(
      color: tema.colorScheme.primaryContainer,
      alignment: Alignment.center,
      child: Icon(p.ikon, size: 26),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: p.gambar.isEmpty
                        ? placeholder
                        : Image.asset(
                            p.gambar,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) =>
                                placeholder,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Varian: ${widget.item.varian.label}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            const Text(
              'Bagaimana kualitas produknya?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => setState(() => _nilai = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: AnimatedScale(
                          scale: i <= _nilai ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 150),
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
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                _nilai == 0 ? 'Ketuk bintang untuk menilai' : _label[_nilai - 1],
                style: TextStyle(
                  fontWeight: _nilai == 0 ? FontWeight.normal : FontWeight.w700,
                  color: _nilai == 0 ? Colors.black45 : tema.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _komentar,
              maxLines: 4,
              maxLength: 300,
              decoration: const InputDecoration(
                hintText: 'Ceritakan pengalamanmu (opsional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _nilai == 0 ? null : _kirim,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Kirim Ulasan'),
            ),
          ],
        ),
      ),
    );
  }
}