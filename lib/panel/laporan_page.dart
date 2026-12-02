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

  /// Rentang pembanding (periode sebelumnya dengan panjang yang sama).
  (DateTime, DateTime)? _sebelumnya(DateTime a, DateTime b) {
    final hari = b.difference(a).inDays;
    switch (_periode) {
      case Periode.semua:
        return null;
      case Periode.bulanIni:
        final awal = DateTime(a.year, a.month - 1);
        return (awal, awal.add(Duration(days: hari)));
      case Periode.bulanLalu:
        return (DateTime(a.year, a.month - 1), a);
      case Periode.tahunIni:
        final awal = DateTime(a.year - 1);
        return (awal, awal.add(Duration(days: hari)));
      case Periode.hari7:
      case Periode.hari30:
        return (a.subtract(Duration(days: hari)), a);
    }
  }

  Future<void> _pilihPeriode() async {
    final hasil = await showModalBottomSheet<Periode>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Pilih periode', style: Huruf.judul(ctx, 20)),
                ),
              ),
              for (final p in Periode.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                  visualDensity: VisualDensity.compact,
                  title: Text(labelPeriode(p)),
                  trailing: p == _periode
                      ? Icon(Icons.check_rounded, color: ctx.wm.aksen)
                      : null,
                  onTap: () => Navigator.pop(ctx, p),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (hasil != null && mounted) {
      setState(() {
        _periode = hasil;
        _semuaTransaksi = false;
      });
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
        final admin = widget.umkmId == null;
        final (a, b) = rentangPeriode(_periode, DateTime.now());
        final r = RingkasanKeuangan.dari(m.daftar, a, b);
        final pemb = _sebelumnya(a, b);
        final lalu = pemb == null
            ? null
            : RingkasanKeuangan.dari(m.daftar, pemb.$1, pemb.$2);
        final utama = admin ? r.totalDiterima : r.pendapatanToko;
        final utamaLalu = lalu == null
            ? null
            : (admin ? lalu.totalDiterima : lalu.pendapatanToko);
        final transaksi = [...r.lunas]
          ..sort((x, y) => y.waktu.compareTo(x.waktu));
        final tampil = _semuaTransaksi ? transaksi : transaksi.take(6).toList();
        final rentang =
            '${_tgl(a)} - ${_tgl(b.subtract(const Duration(days: 1)))}';

        // ----- Bagian-bagian -----
        final kepala = Row(
          children: [
            Expanded(
              child: Tekan(
                onTap: _pilihPeriode,
                skalaTekan: 0.98,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: w.kartu,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: w.garis),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_month_outlined,
                        size: 20,
                        color: w.aksen,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labelPeriode(_periode),
                              style: Huruf.isi(
                                context,
                                14,
                                tebal: FontWeight.w700,
                              ),
                            ),
                            Text(
                              rentang,
                              style: Huruf.isi(
                                context,
                                11.5,
                                warna: w.teksLembut,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.expand_more_rounded, color: w.teksLembut),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 520 ? 104 : 190,
              child: TombolUtama(
                teks: MediaQuery.sizeOf(context).width < 520
                    ? 'PDF'
                    : 'Unduh PDF',
                ikon: Icons.download_rounded,
                sekunder: true,
                tinggi: 52,
                memuat: _mengunduh,
                onPressed: _mengunduh ? null : () => _unduh(r, a, b),
              ),
            ),
          ],
        );

        final ringkas = _KartuUtama(
          label: admin ? 'Total transaksi masuk' : 'Pendapatan toko',
          nilai: utama,
          lalu: utamaLalu,
          sub: '${r.lunas.length} transaksi lunas • ${r.barangTerjual} barang',
        );

        final menunggu =
            r.nilaiBelumKonfirmasi + r.nilaiCodBelum + r.nilaiBelumBayar;
        final kecil = Row(
          children: [
            Expanded(
              child: _AngkaKecil(
                ikon: Icons.trending_up_rounded,
                label: 'Rata-rata / transaksi',
                nilai: _ringkas(r.rataRata),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AngkaKecil(
                ikon: Icons.hourglass_bottom_rounded,
                label: 'Belum masuk',
                nilai: _ringkas(menunggu),
                warna: w.emas,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AngkaKecil(
                ikon: Icons.undo_rounded,
                label: 'Dikembalikan',
                nilai: _ringkas(r.refund),
                warna: r.refund > 0 ? Colors.red.shade400 : null,
              ),
            ),
          ],
        );

        final grafik = _Bagian(
          judul: 'Pemasukan',
          aksi: Text(
            _rp(r.totalDiterima),
            style: Huruf.isi(context, 13, warna: w.teksLembut),
          ),
          child: _Grafik(lunas: r.lunas, mulai: a, akhir: b),
        );

        final rincian = _Bagian(
          judul: 'Rincian uang',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SubJudul('Sudah masuk', Color(0xFF3E8E5E)),
              _Baris('Penjualan produk', _rp(r.penjualan)),
              _Baris('Ongkos kirim', _rp(r.ongkir)),
              _Baris('Potongan voucher', _rp(-r.diskon)),
              _Baris('Pendapatan toko', _rp(r.pendapatanToko), tebal: true),
              _Baris(
                admin
                    ? 'Biaya layanan (aplikasi)'
                    : 'Biaya layanan (untuk aplikasi)',
                _rp(r.layanan),
                redup: !admin,
              ),
              _Baris(
                'Total dibayar pembeli',
                _rp(r.totalDiterima),
                tebal: true,
              ),
              const SizedBox(height: 14),
              _SubJudul('Belum masuk', w.emas),
              _Baris(
                'Dibayar, belum dikonfirmasi',
                _rp(r.nilaiBelumKonfirmasi),
                jumlah: r.belumKonfirmasi.length,
              ),
              _Baris(
                'COD belum diterima',
                _rp(r.nilaiCodBelum),
                jumlah: r.codBelum.length,
              ),
              _Baris(
                'Menunggu pembayaran',
                _rp(r.nilaiBelumBayar),
                jumlah: r.belumBayar.length,
              ),
              const SizedBox(height: 14),
              _SubJudul('Dibatalkan', Colors.red.shade400),
              _Baris(
                'Dana dikembalikan',
                _rp(r.refund),
                jumlah: r.batal.length,
              ),
            ],
          ),
        );

        final terlaris = r.terlaris.take(5).toList();
        final perUmkm = r.perUmkm;
        final peringkat = _Bagian(
          judul: admin ? 'Pendapatan per UMKM' : 'Produk terlaris',
          child: (admin ? perUmkm.isEmpty : terlaris.isEmpty)
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'Belum ada penjualan di periode ini.',
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                )
              : Column(
                  children: [
                    if (admin)
                      for (final (i, u) in perUmkm.indexed)
                        _BarisPeringkat(
                          nomor: i + 1,
                          judul: u.$1,
                          sub: '${u.$2} transaksi',
                          nilai: u.$3,
                          maks: perUmkm.first.$3,
                        )
                    else
                      for (final (i, t) in terlaris.indexed)
                        _BarisPeringkat(
                          nomor: i + 1,
                          judul: t.$1,
                          sub: '${t.$2} terjual',
                          nilai: t.$3,
                          maks: terlaris.first.$3,
                        ),
                  ],
                ),
        );

        final daftar = _Bagian(
          judul: 'Transaksi masuk',
          aksi: Text(
            '${transaksi.length}',
            style: Huruf.isi(context, 13, warna: w.teksLembut),
          ),
          child: transaksi.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'Belum ada transaksi lunas di periode ini.',
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                )
              : Column(
                  children: [
                    for (final (i, p) in tampil.indexed) ...[
                      if (i > 0) Divider(height: 1, color: w.garis),
                      _BarisTransaksi(pesanan: p, tampilToko: admin),
                    ],
                    if (transaksi.length > 6)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: TextButton(
                          onPressed: () => setState(
                            () => _semuaTransaksi = !_semuaTransaksi,
                          ),
                          child: Text(
                            _semuaTransaksi
                                ? 'Tampilkan lebih sedikit'
                                : 'Lihat semua (${transaksi.length})',
                          ),
                        ),
                      ),
                  ],
                ),
        );

        return LayoutBuilder(
          builder: (context, c) {
            final lebar = c.maxWidth >= 900;
            const jarak = SizedBox(height: 16);
            if (!lebar) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kepala,
                  jarak,
                  MunculPelan(child: ringkas),
                  const SizedBox(height: 10),
                  kecil,
                  jarak,
                  grafik,
                  jarak,
                  rincian,
                  jarak,
                  peringkat,
                  jarak,
                  daftar,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                kepala,
                jarak,
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: MunculPelan(child: ringkas)),
                            const SizedBox(height: 10),
                            kecil,
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(flex: 7, child: grafik),
                    ],
                  ),
                ),
                jarak,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: rincian),
                    const SizedBox(width: 16),
                    Expanded(flex: 7, child: peringkat),
                  ],
                ),
                jarak,
                daftar,
              ],
            );
          },
        );
      },
    );
  }
}

/// "232 rb", "1,2 jt"
String _ringkas(int n) {
  final neg = n < 0;
  final x = n.abs();
  String s;
  if (x >= 1000000) {
    s = 'Rp${(x / 1000000).toStringAsFixed(x >= 10000000 ? 0 : 1).replaceAll('.', ',')} jt';
  } else if (x >= 1000) {
    s = 'Rp${(x / 1000).round()} rb';
  } else {
    s = 'Rp$x';
  }
  return neg ? '-$s' : s;
}

/// Kartu besar berwarna: angka utama periode ini + perbandingan.
class _KartuUtama extends StatelessWidget {
  final String label;
  final int nilai;
  final int? lalu;
  final String sub;

  const _KartuUtama({
    required this.label,
    required this.nilai,
    required this.lalu,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    String? tren;
    bool naik = true;
    if (lalu != null) {
      if (lalu == 0) {
        tren = nilai > 0 ? 'Baru ada pemasukan' : null;
      } else {
        final persen = ((nilai - lalu!) / lalu! * 100).round();
        naik = persen >= 0;
        tren = '${naik ? '▲' : '▼'} ${persen.abs()}% dari periode sebelumnya';
      }
    }
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8C2443), Color(0xFF5A1229)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF771E36).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            style: Huruf.label(context).copyWith(color: WM.emasMuda),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: nilai.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatRupiah(v.round()),
                style: Huruf.judul(context, 36, warna: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(sub, style: Huruf.isi(context, 13, warna: Colors.white70)),
          if (tren != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tren,
                style: Huruf.isi(
                  context,
                  12,
                  warna: naik
                      ? const Color(0xFFB9F0C8)
                      : const Color(0xFFFFC2C2),
                  tebal: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AngkaKecil extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final Color? warna;

  const _AngkaKecil({
    required this.ikon,
    required this.label,
    required this.nilai,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final c = warna ?? w.aksen;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: w.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: c),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              nilai,
              style: Huruf.isi(context, 16, tebal: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Huruf.isi(context, 11.5, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

/// Kartu putih dengan judul untuk satu bagian laporan.
class _Bagian extends StatelessWidget {
  final String judul;
  final Widget? aksi;
  final Widget child;

  const _Bagian({required this.judul, required this.child, this.aksi});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: w.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(judul, style: Huruf.judul(context, 18))),
              ?aksi,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _SubJudul extends StatelessWidget {
  final String teks;
  final Color warna;

  const _SubJudul(this.teks, this.warna);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          teks.toUpperCase(),
          style: Huruf.label(context).copyWith(color: warna),
        ),
      ],
    ),
  );
}

class _Baris extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  final bool redup;
  final int? jumlah;

  const _Baris(
    this.label,
    this.nilai, {
    this.tebal = false,
    this.redup = false,
    this.jumlah,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final warna = redup ? w.teksLembut : w.teks;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: tebal
          ? BoxDecoration(
              border: Border(top: BorderSide(color: w.garis)),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: label,
                children: [
                  if (jumlah != null)
                    TextSpan(
                      text: '  ($jumlah)',
                      style: TextStyle(color: w.teksLembut),
                    ),
                ],
              ),
              style: Huruf.isi(
                context,
                13.5,
                warna: warna,
                tebal: tebal ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            nilai,
            style: Huruf.isi(
              context,
              13.5,
              warna: warna,
              tebal: tebal ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisPeringkat extends StatelessWidget {
  final int nomor;
  final String judul;
  final String sub;
  final int nilai;
  final int maks;

  const _BarisPeringkat({
    required this.nomor,
    required this.judul,
    required this.sub,
    required this.nilai,
    required this.maks,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: nomor == 1 ? w.emas : w.lembut,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$nomor',
              style: Huruf.isi(
                context,
                12.5,
                warna: nomor == 1 ? Colors.white : w.aksen,
                tebal: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w600),
                      ),
                    ),
                    Text(
                      _rp(nilai),
                      style: Huruf.isi(context, 13, tebal: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: maks == 0 ? 0 : nilai / maks),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, _) => LinearProgressIndicator(
                      value: t,
                      minHeight: 6,
                      color: w.aksen,
                      backgroundColor: w.lembut,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(sub, style: Huruf.isi(context, 11.5, warna: w.teksLembut)),
              ],
            ),
          ),
        ],
      ),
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
    final pembeli = p.namaPembeli.isEmpty ? p.alamat.nama : p.namaPembeli;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => bukaDetailPesananPanel(context, p),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: w.lembut,
              child: Text(
                pembeli.isEmpty ? '?' : pembeli[0].toUpperCase(),
                style: Huruf.isi(
                  context,
                  13,
                  warna: w.aksen,
                  tebal: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pembeli,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                  ),
                  Text(
                    [
                      _tgl(p.waktu),
                      if (tampilToko) umkmById(p.umkmId).nama,
                      '$barang barang',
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
                  _rp(p.total),
                  style: Huruf.isi(context, 13.5, tebal: FontWeight.w800),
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
    var a = mulai;
    if (a.year < 2001 && lunas.isNotEmpty) {
      final pertama = lunas
          .map((p) => p.waktu)
          .reduce((x, y) => x.isBefore(y) ? x : y);
      a = DateTime(pertama.year, pertama.month);
    }
    final perHari = akhir.difference(a).inDays <= 31;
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

    final label = <String>[];
    final nilai = <int>[];
    if (perHari) {
      for (var d = a; d.isBefore(akhir); d = d.add(const Duration(days: 1))) {
        label.add('${d.day} ${bln[d.month - 1]}');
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
      return SizedBox(
        height: 170,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bar_chart_rounded, size: 40, color: w.garis),
              const SizedBox(height: 8),
              Text(
                'Belum ada pemasukan di periode ini.',
                style: Huruf.isi(context, 13, warna: w.teksLembut),
              ),
            ],
          ),
        ),
      );
    }
    const tinggi = 150.0;
    final tiapLabel = (label.length / 7).ceil().clamp(1, 99);
    final gayaSumbu = Huruf.isi(context, 10, warna: w.teksLembut);

    return SizedBox(
      height: tinggi + 26,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sumbu Y: 0, setengah, puncak.
          SizedBox(
            width: 52,
            height: tinggi,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_ringkas(maks), style: gayaSumbu),
                Text(_ringkas(maks ~/ 2), style: gayaSumbu),
                Text('0', style: gayaSumbu),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Stack(
              children: [
                // Garis bantu.
                for (final f in [0.0, 0.5, 1.0])
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (tinggi - 1) * f,
                    child: Container(height: 1, color: w.garis),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < nilai.length; i++)
                      Expanded(
                        child: Column(
                          children: [
                            SizedBox(
                              height: tinggi,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 22,
                                    ),
                                    child: Tooltip(
                                      message: '${label[i]}: ${_rp(nilai[i])}',
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween(
                                          begin: 0,
                                          end: nilai[i] / maks,
                                        ),
                                        duration: Duration(
                                          milliseconds: 500 + i * 12,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, t, _) => Container(
                                          width: double.infinity,
                                          height: nilai[i] == 0
                                              ? 2
                                              : (tinggi - 4) * t + 4,
                                          decoration: BoxDecoration(
                                            gradient: nilai[i] == 0
                                                ? null
                                                : LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      w.aksen,
                                                      w.aksen.withValues(
                                                        alpha: 0.7,
                                                      ),
                                                    ],
                                                  ),
                                            color: nilai[i] == 0
                                                ? w.garis
                                                : null,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(6),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 16,
                              child: i % tiapLabel == 0
                                  ? Text(
                                      label[i],
                                      maxLines: 1,
                                      overflow: TextOverflow.visible,
                                      softWrap: false,
                                      style: gayaSumbu,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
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
