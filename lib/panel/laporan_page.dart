import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/keranjang_data.dart';
import '../data/umkm_data.dart' show umkmById;
import '../theme/app_theme.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'komponen_panel.dart';
import 'panel_data.dart';
import 'penjual/pesanan_masuk_page.dart' show bukaDetailPesananPanel;

// =====================================================================
//  LAPORAN KEUANGAN (panel penjual & admin)
//  Dihitung dari pesanan di Firestore (PanelPesanan).
//   - Pemasukan diakui setelah penjual MENGONFIRMASI pesanan:
//     non-COD sejak "dikemas" (sudah dibayar & diterima penjual),
//     COD saat pesanan "selesai" (uang dibayar ke kurir).
//     Pesanan yang sudah dibayar tapi belum dikonfirmasi dicatat
//     terpisah, karena penjual masih bisa menolaknya (dana dikembalikan).
//   - Bisa diunduh sebagai PDF (web: terunduh; HP: bagikan/simpan).
// =====================================================================

enum Periode { bulanIni, bulanLalu, hari7, hari30, tahunIni, semua }

String labelPeriode(Periode p) => switch (p) {
  Periode.bulanIni => 'Bulan ini',
  Periode.bulanLalu => 'Bulan lalu',
  Periode.hari7 => '7 hari terakhir',
  Periode.hari30 => '30 hari terakhir',
  Periode.tahunIni => 'Tahun ini',
  Periode.semua => 'Semua waktu',
};

/// Rentang [mulai, akhir) untuk periode.
(DateTime, DateTime) rentangPeriode(Periode p, DateTime sekarang) {
  final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
  final besok = hariIni.add(const Duration(days: 1));
  return switch (p) {
    Periode.bulanIni => (DateTime(sekarang.year, sekarang.month), besok),
    Periode.bulanLalu => (
      DateTime(sekarang.year, sekarang.month - 1),
      DateTime(sekarang.year, sekarang.month),
    ),
    Periode.hari7 => (hariIni.subtract(const Duration(days: 6)), besok),
    Periode.hari30 => (hariIni.subtract(const Duration(days: 29)), besok),
    Periode.tahunIni => (DateTime(sekarang.year), besok),
    Periode.semua => (DateTime(2000), besok),
  };
}

/// Pesanan ini sudah dihitung sebagai pemasukan?
bool sudahDibayar(Pesanan p) {
  if (p.cod) return p.status == StatusPesanan.selesai;
  return p.status == StatusPesanan.dikemas ||
      p.status == StatusPesanan.dikirim ||
      p.status == StatusPesanan.selesai;
}

/// Ringkasan angka untuk satu periode.
class RingkasanKeuangan {
  final List<Pesanan> lunas; // pemasukan
  final List<Pesanan> codBelum; // COD masih di jalan
  final List<Pesanan> belumBayar; // menunggu pembayaran
  final List<Pesanan> belumKonfirmasi; // sudah dibayar, belum dikonfirmasi
  final List<Pesanan> batal;

  RingkasanKeuangan._(
    this.lunas,
    this.codBelum,
    this.belumBayar,
    this.belumKonfirmasi,
    this.batal,
  );

  factory RingkasanKeuangan.dari(List<Pesanan> semua, DateTime a, DateTime b) {
    final dalam = semua
        .where((p) => !p.waktu.isBefore(a) && p.waktu.isBefore(b))
        .toList();
    return RingkasanKeuangan._(
      dalam.where(sudahDibayar).toList(),
      dalam
          .where(
            (p) =>
                p.cod &&
                p.status != StatusPesanan.selesai &&
                p.status != StatusPesanan.dibatalkan,
          )
          .toList(),
      dalam.where((p) => p.status == StatusPesanan.menunggu).toList(),
      dalam.where((p) => !p.cod && p.status == StatusPesanan.dibayar).toList(),
      dalam.where((p) => p.status == StatusPesanan.dibatalkan).toList(),
    );
  }

  int _jumlah(int Function(Pesanan) f) => lunas.fold(0, (s, p) => s + f(p));

  int get penjualan => _jumlah((p) => p.subtotal);
  int get ongkir => _jumlah((p) => p.ongkir);
  int get diskon => _jumlah((p) => p.diskon);
  int get layanan => _jumlah((p) => p.layanan);
  int get totalDiterima => _jumlah((p) => p.total);

  /// Pendapatan toko = penjualan + ongkir - voucher (biaya layanan untuk
  /// pengelola aplikasi).
  int get pendapatanToko => penjualan + ongkir - diskon;
  int get barangTerjual =>
      _jumlah((p) => p.barang.fold(0, (s, b) => s + b.jumlah));
  int get rataRata => lunas.isEmpty ? 0 : totalDiterima ~/ lunas.length;
  int get nilaiCodBelum => codBelum.fold(0, (s, p) => s + p.total);
  int get nilaiBelumBayar => belumBayar.fold(0, (s, p) => s + p.total);
  int get nilaiBelumKonfirmasi =>
      belumKonfirmasi.fold(0, (s, p) => s + p.total);
  int get refund => batal.fold(0, (s, p) => s + (p.refund?.jumlah ?? 0));

  /// Produk terlaris: (nama, jumlah, nilai).
  List<(String, int, int)> get terlaris {
    final m = <String, (int, int)>{};
    for (final p in lunas) {
      for (final b in p.barang) {
        final k = '${b.produk.nama} (${b.varian.label})';
        final l = m[k] ?? (0, 0);
        m[k] = (l.$1 + b.jumlah, l.$2 + b.subtotal);
      }
    }
    final d = m.entries.map((e) => (e.key, e.value.$1, e.value.$2)).toList()
      ..sort((x, y) => y.$3.compareTo(x.$3));
    return d;
  }

  /// Pendapatan per UMKM (untuk admin).
  List<(String, int, int)> get perUmkm {
    final m = <String, (int, int)>{};
    for (final p in lunas) {
      final l = m[p.umkmId] ?? (0, 0);
      m[p.umkmId] = (l.$1 + 1, l.$2 + p.subtotal + p.ongkir - p.diskon);
    }
    final d =
        m.entries
            .map((e) => (umkmById(e.key).nama, e.value.$1, e.value.$2))
            .toList()
          ..sort((x, y) => y.$3.compareTo(x.$3));
    return d;
  }
}

String _rp(int n) => n < 0 ? '-${formatRupiah(-n)}' : formatRupiah(n);

String _tgl(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class LaporanPage extends StatefulWidget {
  final PanelPesanan model;

  /// null = laporan semua UMKM (admin).
  final String? umkmId;

  const LaporanPage({super.key, required this.model, this.umkmId});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  Periode _periode = Periode.bulanIni;
  bool _mengunduh = false;
  bool _semuaTransaksi = false;

  String get _namaLaporan => widget.umkmId == null
      ? 'Semua UMKM Warung Minang'
      : umkmById(widget.umkmId!).nama;

  Future<void> _unduh(RingkasanKeuangan r, DateTime a, DateTime b) async {
    setState(() => _mengunduh = true);
    try {
      final bytes = await buatPdfLaporan(
        nama: _namaLaporan,
        periode:
            '${labelPeriode(_periode)} (${_tgl(a)} - ${_tgl(b.subtract(const Duration(days: 1)))})',
        r: r,
        admin: widget.umkmId == null,
      );
      final bulan = '${a.year}-${a.month.toString().padLeft(2, '0')}';
      final id = widget.umkmId ?? 'semua-umkm';
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'laporan-keuangan-$id-$bulan.pdf',
      );
    } catch (e) {
      debugPrint('laporan pdf: $e');
      if (mounted) kabar(context, 'Gagal membuat PDF. Coba lagi.');
    } finally {
      if (mounted) setState(() => _mengunduh = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final m = widget.model;
        if (m.memuat) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (m.galat != null) {
          return KosongPanel(ikon: Icons.cloud_off_outlined, teks: m.galat!);
        }
        final (a, b) = rentangPeriode(_periode, DateTime.now());
        final r = RingkasanKeuangan.dari(m.daftar, a, b);
        final transaksi = [...r.lunas]
          ..sort((x, y) => y.waktu.compareTo(x.waktu));
        final tampil = _semuaTransaksi ? transaksi : transaksi.take(8).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ----- Periode + unduh -----
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final p in Periode.values)
                  ChipPilih(
                    label: labelPeriode(p),
                    aktif: _periode == p,
                    onTap: () => setState(() {
                      _periode = p;
                      _semuaTransaksi = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_tgl(a)} - ${_tgl(b.subtract(const Duration(days: 1)))}',
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: TombolUtama(
                    teks: 'Unduh PDF',
                    ikon: Icons.download_rounded,
                    tinggi: 46,
                    memuat: _mengunduh,
                    onPressed: _mengunduh ? null : () => _unduh(r, a, b),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ----- Angka utama -----
            GridAngka(
              anak: [
                KartuAngka(
                  ikon: Icons.payments_outlined,
                  label: widget.umkmId == null
                      ? 'Total transaksi masuk'
                      : 'Pendapatan toko',
                  nilai: _rp(
                    widget.umkmId == null ? r.totalDiterima : r.pendapatanToko,
                  ),
                  warna: w.hijau,
                ),
                KartuAngka(
                  ikon: Icons.receipt_long_outlined,
                  label: 'Transaksi lunas',
                  nilai: '${r.lunas.length}',
                ),
                KartuAngka(
                  ikon: Icons.shopping_bag_outlined,
                  label: 'Barang terjual',
                  nilai: '${r.barangTerjual}',
                ),
                KartuAngka(
                  ikon: Icons.trending_up_rounded,
                  label: 'Rata-rata per transaksi',
                  nilai: _rp(r.rataRata),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ----- Grafik -----
            Kartu(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Grafik pemasukan', style: Huruf.judul(context, 18)),
                  const SizedBox(height: 14),
                  _Grafik(lunas: r.lunas, mulai: a, akhir: b),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ----- Rincian -----
            Kartu(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rincian keuangan', style: Huruf.judul(context, 18)),
                  const SizedBox(height: 10),
                  BarisRincian('Penjualan produk', _rp(r.penjualan)),
                  BarisRincian('Ongkos kirim', _rp(r.ongkir)),
                  BarisRincian('Potongan voucher', _rp(-r.diskon)),
                  BarisRincian(
                    'Pendapatan toko',
                    _rp(r.pendapatanToko),
                    tebal: true,
                  ),
                  Divider(height: 22, color: w.garis),
                  BarisRincian(
                    widget.umkmId == null
                        ? 'Biaya layanan (pendapatan aplikasi)'
                        : 'Biaya layanan (untuk aplikasi)',
                    _rp(r.layanan),
                  ),
                  BarisRincian(
                    'Total dibayar pembeli',
                    _rp(r.totalDiterima),
                    tebal: true,
                  ),
                  Divider(height: 22, color: w.garis),
                  BarisRincian(
                    'Sudah dibayar, belum dikonfirmasi (${r.belumKonfirmasi.length})',
                    _rp(r.nilaiBelumKonfirmasi),
                  ),
                  BarisRincian(
                    'COD belum diterima (${r.codBelum.length})',
                    _rp(r.nilaiCodBelum),
                  ),
                  BarisRincian(
                    'Menunggu pembayaran (${r.belumBayar.length})',
                    _rp(r.nilaiBelumBayar),
                  ),
                  BarisRincian(
                    'Dibatalkan (${r.batal.length}) • dana dikembalikan',
                    _rp(-r.refund),
                    warnaNilai: r.refund > 0 ? Colors.red.shade400 : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ----- Per UMKM (admin) / produk terlaris -----
            if (widget.umkmId == null && r.perUmkm.isNotEmpty) ...[
              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pendapatan per UMKM',
                      style: Huruf.judul(context, 18),
                    ),
                    const SizedBox(height: 10),
                    for (final u in r.perUmkm)
                      BarisRincian('${u.$1} (${u.$2} transaksi)', _rp(u.$3)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (r.terlaris.isNotEmpty) ...[
              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Produk terlaris', style: Huruf.judul(context, 18)),
                    const SizedBox(height: 10),
                    for (final (i, t) in r.terlaris.take(5).indexed)
                      BarisRincian('${i + 1}. ${t.$1} × ${t.$2}', _rp(t.$3)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ----- Daftar transaksi -----
            Text(
              'Transaksi masuk (${transaksi.length})',
              style: Huruf.judul(context, 18),
            ),
            const SizedBox(height: 10),
            if (transaksi.isEmpty)
              const KosongPanel(
                ikon: Icons.receipt_long_outlined,
                teks: 'Belum ada transaksi lunas di periode ini.',
              )
            else ...[
              for (final (i, p) in tampil.indexed)
                MunculPelan(
                  key: ValueKey('lap-${p.id}-$_periode'),
                  jeda: (i * 30).clamp(0, 240),
                  child: _BarisTransaksi(
                    pesanan: p,
                    tampilToko: widget.umkmId == null,
                  ),
                ),
              if (transaksi.length > 8)
                Center(
                  child: TextButton(
                    onPressed: () =>
                        setState(() => _semuaTransaksi = !_semuaTransaksi),
                    child: Text(
                      _semuaTransaksi
                          ? 'Tampilkan lebih sedikit'
                          : 'Lihat semua (${transaksi.length})',
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _BarisTransaksi extends StatelessWidget {
  final Pesanan pesanan;
  final bool tampilToko;

  const _BarisTransaksi({required this.pesanan, required this.tampilToko});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final barang = p.barang.fold<int>(0, (s, b) => s + b.jumlah);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tekan(
        onTap: () => bukaDetailPesananPanel(context, p),
        skalaTekan: 0.99,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: w.garis),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: w.hijauLatar,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.south_west_rounded, color: w.hijau, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.namaPembeli.isEmpty ? p.alamat.nama : p.namaPembeli} • $barang barang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        formatTanggal(p.waktu),
                        if (tampilToko) umkmById(p.umkmId).nama,
                        p.metodeBayar,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '+${_rp(p.total)}',
                    style: Huruf.isi(
                      context,
                      13.5,
                      warna: w.hijau,
                      tebal: FontWeight.w800,
                    ),
                  ),
                  Text(
                    labelStatusPendek(p.status),
                    style: Huruf.isi(
                      context,
                      11,
                      warna: warnaStatus(p.status),
                      tebal: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Batang pemasukan: per hari (periode pendek) atau per bulan.
class _Grafik extends StatelessWidget {
  final List<Pesanan> lunas;
  final DateTime mulai;
  final DateTime akhir;

  const _Grafik({
    required this.lunas,
    required this.mulai,
    required this.akhir,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    // Periode "semua": mulai dari transaksi pertama.
    var a = mulai;
    if (a.year < 2001 && lunas.isNotEmpty) {
      final pertama = lunas
          .map((p) => p.waktu)
          .reduce((x, y) => x.isBefore(y) ? x : y);
      a = DateTime(pertama.year, pertama.month);
    }
    final hari = akhir.difference(a).inDays;
    final perHari = hari <= 31;

    final label = <String>[];
    final nilai = <int>[];
    if (perHari) {
      for (var d = a; d.isBefore(akhir); d = d.add(const Duration(days: 1))) {
        label.add('${d.day}');
        nilai.add(
          lunas
              .where(
                (p) =>
                    p.waktu.year == d.year &&
                    p.waktu.month == d.month &&
                    p.waktu.day == d.day,
              )
              .fold(0, (s, p) => s + p.total),
        );
      }
    } else {
      const bln = [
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
      for (
        var d = DateTime(a.year, a.month);
        d.isBefore(akhir);
        d = DateTime(d.year, d.month + 1)
      ) {
        label.add(bln[d.month - 1]);
        nilai.add(
          lunas
              .where((p) => p.waktu.year == d.year && p.waktu.month == d.month)
              .fold(0, (s, p) => s + p.total),
        );
      }
    }
    final maks = nilai.isEmpty ? 0 : nilai.reduce((x, y) => x > y ? x : y);
    if (maks == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'Belum ada pemasukan di periode ini.',
            style: Huruf.isi(context, 13, warna: w.teksLembut),
          ),
        ),
      );
    }
    final tiapLabel = (label.length / 8).ceil().clamp(1, 99);

    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < nilai.length; i++)
            Expanded(
              child: Tooltip(
                message: '${label[i]}: ${_rp(nilai[i])}',
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: nilai.length > 20 ? 1 : 3,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: nilai[i] / maks),
                        duration: Duration(milliseconds: 500 + i * 15),
                        curve: Curves.easeOutCubic,
                        builder: (_, t, _) => Container(
                          height: 4 + 130 * t,
                          decoration: BoxDecoration(
                            color: nilai[i] == 0 ? w.lembut : w.aksen,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 16,
                        child: i % tiapLabel == 0
                            ? Text(
                                label[i],
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: Huruf.isi(
                                  context,
                                  10,
                                  warna: w.teksLembut,
                                ),
                              )
                            : null,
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

// ---------------------------------------------------------------------
//  PDF (teks ASCII saja supaya aman dengan huruf bawaan PDF)
// ---------------------------------------------------------------------

Future<Uint8List> buatPdfLaporan({
  required String nama,
  required String periode,
  required RingkasanKeuangan r,
  required bool admin,
}) async {
  const marun = PdfColor.fromInt(0xFF771E36);
  const lembut = PdfColor.fromInt(0xFFF6EEE9);
  const abu = PdfColor.fromInt(0xFF6B6466);
  final judul = pw.TextStyle(
    fontSize: 20,
    fontWeight: pw.FontWeight.bold,
    color: marun,
  );
  final sub = pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold);
  const kecil = pw.TextStyle(fontSize: 9, color: abu);
  String bersih(String s) => s
      .replaceAll('•', '-')
      .replaceAll('×', 'x')
      .replaceAll('–', '-')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '');

  pw.Widget baris(String a, String b, {bool tebal = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Text(bersih(a))),
        pw.Text(
          b,
          style: pw.TextStyle(
            fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    ),
  );

  pw.Widget kotak(String label, String nilai) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.only(right: 6),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: lembut,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: kecil),
          pw.SizedBox(height: 4),
          pw.Text(
            nilai,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  final headerTabel = pw.TextStyle(
    fontSize: 9,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.white,
  );
  const isiTabel = pw.TextStyle(fontSize: 9);
  final dekorHeader = const pw.BoxDecoration(color: marun);
  final dekorGanjil = const pw.BoxDecoration(color: lembut);

  final doc = pw.Document(title: 'Laporan Keuangan', author: 'Warung Minang');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      maxPages: 100,
      footer: (ctx) => pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              'Dicetak ${_tgl(DateTime.now())} dari aplikasi Warung Minang',
              style: kecil,
            ),
          ),
          pw.Text(
            'Halaman ${ctx.pageNumber} / ${ctx.pagesCount}',
            style: kecil,
          ),
        ],
      ),
      build: (ctx) => [
        pw.Text('LAPORAN KEUANGAN', style: judul),
        pw.SizedBox(height: 4),
        pw.Text(bersih(nama), style: sub),
        pw.Text('Periode: ${bersih(periode)}', style: kecil),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            kotak(
              admin ? 'Total transaksi masuk' : 'Pendapatan toko',
              _rp(admin ? r.totalDiterima : r.pendapatanToko),
            ),
            kotak('Transaksi lunas', '${r.lunas.length}'),
            kotak('Barang terjual', '${r.barangTerjual}'),
            kotak('Rata-rata', _rp(r.rataRata)),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text('Rincian keuangan', style: sub),
        pw.Divider(color: marun, thickness: 1),
        baris('Penjualan produk', _rp(r.penjualan)),
        baris('Ongkos kirim', _rp(r.ongkir)),
        baris('Potongan voucher', _rp(-r.diskon)),
        baris('Pendapatan toko', _rp(r.pendapatanToko), tebal: true),
        baris('Biaya layanan (untuk aplikasi)', _rp(r.layanan)),
        baris('Total dibayar pembeli', _rp(r.totalDiterima), tebal: true),
        pw.SizedBox(height: 6),
        baris(
          'Sudah dibayar, belum dikonfirmasi (${r.belumKonfirmasi.length})',
          _rp(r.nilaiBelumKonfirmasi),
        ),
        baris(
          'COD belum diterima (${r.codBelum.length})',
          _rp(r.nilaiCodBelum),
        ),
        baris(
          'Menunggu pembayaran (${r.belumBayar.length})',
          _rp(r.nilaiBelumBayar),
        ),
        baris(
          'Dibatalkan (${r.batal.length}) - dana dikembalikan',
          _rp(-r.refund),
        ),
        if (admin && r.perUmkm.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          pw.Text('Pendapatan per UMKM', style: sub),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['UMKM', 'Transaksi', 'Pendapatan'],
            data: [
              for (final u in r.perUmkm) [bersih(u.$1), '${u.$2}', _rp(u.$3)],
            ],
            headerStyle: headerTabel,
            headerDecoration: dekorHeader,
            cellStyle: isiTabel,
            oddRowDecoration: dekorGanjil,
            border: null,
            cellAlignments: {
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
            },
          ),
        ],
        if (r.terlaris.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          pw.Text('Produk terlaris', style: sub),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Produk', 'Jumlah', 'Nilai'],
            data: [
              for (final t in r.terlaris.take(10))
                [bersih(t.$1), '${t.$2}', _rp(t.$3)],
            ],
            headerStyle: headerTabel,
            headerDecoration: dekorHeader,
            cellStyle: isiTabel,
            oddRowDecoration: dekorGanjil,
            border: null,
            cellAlignments: {
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
            },
          ),
        ],
        pw.SizedBox(height: 16),
        pw.Text('Daftar transaksi masuk (${r.lunas.length})', style: sub),
        pw.SizedBox(height: 6),
        if (r.lunas.isEmpty)
          pw.Text('Belum ada transaksi lunas di periode ini.', style: kecil)
        else
          pw.TableHelper.fromTextArray(
            headers: [
              'Tanggal',
              'No. pesanan',
              if (admin) 'UMKM',
              'Pembeli',
              'Metode',
              'Status',
              'Total',
            ],
            data: [
              for (final p in [
                ...r.lunas,
              ]..sort((x, y) => x.waktu.compareTo(y.waktu)))
                [
                  _tgl(p.waktu),
                  bersih(p.no),
                  if (admin) bersih(umkmById(p.umkmId).nama),
                  bersih(p.namaPembeli.isEmpty ? p.alamat.nama : p.namaPembeli),
                  bersih(p.metodeBayar),
                  bersih(labelStatusPendek(p.status)),
                  _rp(p.total),
                ],
            ],
            headerStyle: headerTabel,
            headerDecoration: dekorHeader,
            cellStyle: const pw.TextStyle(fontSize: 8),
            oddRowDecoration: dekorGanjil,
            border: null,
            cellAlignments: {admin ? 6 : 5: pw.Alignment.centerRight},
          ),
      ],
    ),
  );
  return doc.save();
}
