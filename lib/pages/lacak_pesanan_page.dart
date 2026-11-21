import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/keranjang_data.dart';
import '../data/umkm_data.dart';
import '../models/umkm.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import '../widgets/ulasan_widgets.dart' show TombolUlasan;
import 'pesan_page.dart' show bukaChat;

// =====================================================================
//  LACAK PESANAN
//  Satu checkout bisa berisi beberapa kiriman (satu per UMKM). Status
//  tiap kiriman diubah oleh PENJUAL dari panel "Toko saya" dan langsung
//  terlihat di sini (real-time dari Firestore).
// =====================================================================

/// Posisi truk di peta menurut status (0 = di toko, 1 = sampai).
double progresStatus(StatusPesanan s) => switch (s) {
  StatusPesanan.menunggu ||
  StatusPesanan.dibayar ||
  StatusPesanan.dibatalkan => 0,
  StatusPesanan.dikemas => 0.06,
  StatusPesanan.dikirim => 0.58,
  StatusPesanan.selesai => 1,
};

class LacakPesananPage extends StatefulWidget {
  /// Salah satu kiriman; kiriman lain dengan nomor sama tampil sebagai tab.
  final Pesanan pesanan;

  const LacakPesananPage({super.key, required this.pesanan});

  @override
  State<LacakPesananPage> createState() => _LacakPesananPageState();
}

class _LacakPesananPageState extends State<LacakPesananPage> {
  late String _idAktif = widget.pesanan.id;
  bool _memproses = false;

  Future<void> _ubah(
    Pesanan p,
    StatusPesanan s,
    String ket,
    String pesan,
  ) async {
    setState(() => _memproses = true);
    try {
      await PesananService.ubahStatus(p, s, ket: ket);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(pesan)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui pesanan. Coba lagi.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _batalkan(Pesanan p) async {
    final nama = umkmById(p.umkmId).nama;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan pesanan?', style: Huruf.judul(ctx, 20)),
        content: Text(
          p.perluRefund
              ? 'Kiriman dari $nama akan dibatalkan. Dana ${formatRupiah(p.total)} '
                    'dikembalikan ke ${p.metodeBayar} dalam 1–3 hari kerja.'
              : 'Kiriman dari $nama akan dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    setState(() => _memproses = true);
    try {
      final refund = await PesananService.batalkan(
        p,
        ket: 'Dibatalkan pembeli',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              refund == null
                  ? 'Pesanan dibatalkan'
                  : 'Pesanan dibatalkan. Dana ${formatRupiah(refund.jumlah)} sedang dikembalikan.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal membatalkan pesanan. Coba lagi.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  void _hubungiKurir(Pesanan p, Umkm umkm) {
    showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hubungi kurir', style: Huruf.judul(ctx, 22)),
                const SizedBox(height: 6),
                Text(
                  'Kurir belum terhubung langsung ke aplikasi. Gunakan nomor resi '
                  'untuk melacak di situs ekspedisi, atau tanyakan ke penjual.',
                  style: Huruf.isi(ctx, 13, warna: w.teksLembut, tinggi: 1.45),
                ),
                const SizedBox(height: 16),
                Kartu(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No. resi',
                              style: Huruf.isi(ctx, 11.5, warna: w.teksLembut),
                            ),
                            Text(
                              p.resi,
                              style: Huruf.isi(ctx, 15, tebal: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Tekan(
                        tooltip: 'Salin',
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: p.resi));
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(content: Text('No. resi disalin')),
                            );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.copy_rounded, color: w.aksen),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TombolUtama(
                  teks: 'Tanya ${umkm.nama}',
                  ikon: Icons.chat_bubble_outline_rounded,
                  onPressed: () {
                    Navigator.pop(ctx);
                    bukaChat(context, umkm);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tombolBawah(Pesanan p, Umkm umkm) {
    Widget dua(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    final tanya = TombolUtama(
      teks: 'Tanya penjual',
      sekunder: true,
      onPressed: () => bukaChat(context, umkm),
    );

    switch (p.status) {
      case StatusPesanan.menunggu:
        return dua(
          TombolUtama(
            teks: 'Batalkan',
            sekunder: true,
            onPressed: _memproses ? null : () => _batalkan(p),
          ),
          TombolUtama(
            teks: 'Sudah bayar',
            memuat: _memproses,
            onPressed: () => _ubah(
              p,
              StatusPesanan.dibayar,
              'Pembayaran diterima',
              'Pembayaran diterima',
            ),
          ),
        );
      case StatusPesanan.dikirim:
        return dua(
          TombolUtama(
            teks: 'Hubungi kurir',
            sekunder: true,
            onPressed: () => _hubungiKurir(p, umkm),
          ),
          TombolUtama(
            teks: 'Pesanan diterima',
            memuat: _memproses,
            onPressed: () => _ubah(
              p,
              StatusPesanan.selesai,
              'Diterima pembeli',
              'Terima kasih! Jangan lupa beri ulasan, ya.',
            ),
          ),
        );
      case StatusPesanan.dibayar:
      case StatusPesanan.dikemas:
        return dua(
          TombolUtama(
            teks: 'Batalkan pesanan',
            sekunder: true,
            memuat: _memproses,
            onPressed: _memproses ? null : () => _batalkan(p),
          ),
          TombolUtama(
            teks: 'Tanya penjual',
            onPressed: () => bukaChat(context, umkm),
          ),
        );
      default:
        return tanya;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;

    return ListenableBuilder(
      listenable: PesananModel.instance,
      builder: (context, _) {
        final model = PesananModel.instance;
        final grup = model.grup(widget.pesanan.no);
        final daftar = grup.isEmpty ? [widget.pesanan] : grup;
        final p = daftar.firstWhere(
          (x) => x.id == _idAktif,
          orElse: () => daftar.first,
        );
        final umkm = umkmById(p.umkmId);
        final lebar = context.lebarLayar >= 900;

        final kiri = <Widget>[
          _KartuStatus(pesanan: p, umkm: umkm),
          if (p.refund != null) ...[
            const SizedBox(height: 14),
            _KartuRefund(refund: p.refund!),
          ],
          const SizedBox(height: 14),
          _KartuPeta(pesanan: p, umkm: umkm),
        ];
        final kanan = <Widget>[
          _Perjalanan(pesanan: p, umkm: umkm),
          const SizedBox(height: 18),
          _KartuAlamat(alamat: p.alamat),
          const SizedBox(height: 14),
          _KartuBarang(pesanan: p),
        ];

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              children: [
                BatasLebar(
                  maks: 1100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JudulHalaman('Lacak pesanan', sub: 'No. ${p.no}'),
                      const SizedBox(height: 12),
                      if (daftar.length > 1) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var k = 0; k < daftar.length; k++)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _ChipKiriman(
                                    label:
                                        'Kiriman ${k + 1} • ${daftar[k].barang.first.produk.nama.split(' ').last}',
                                    aktif: daftar[k].id == p.id,
                                    onTap: () =>
                                        setState(() => _idAktif = daftar[k].id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: KeyedSubtree(
                          key: ValueKey(p.id),
                          child: lebar
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: Column(children: kiri)),
                                    const SizedBox(width: 24),
                                    Expanded(child: Column(children: kanan)),
                                  ],
                                )
                              : Column(
                                  children: [
                                    ...kiri,
                                    const SizedBox(height: 22),
                                    ...kanan,
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _tombolBawah(p, umkm),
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
//  KOMPONEN
// ---------------------------------------------------------------------

class _ChipKiriman extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipKiriman({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: aktif ? w.aksen : w.lembut,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: Huruf.isi(
            context,
            12.5,
            warna: aktif ? Colors.white : w.aksen,
            tebal: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _KartuStatus extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _KartuStatus({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final kurir = kurirDariNama(p.kurir);
    final perkiraan = (p.waktuStatus(StatusPesanan.dikirim) ?? p.waktu).add(
      Duration(days: kurir.hari),
    );

    final judul = switch (p.status) {
      StatusPesanan.menunggu => 'Bayar sebelum ${formatTanggal(p.batasBayar)}',
      StatusPesanan.dibayar => 'Menunggu konfirmasi ${umkm.nama}',
      StatusPesanan.dikemas || StatusPesanan.dikirim =>
        'Tiba ${formatTanggalPendek(perkiraan)}, sebelum 18.00',
      StatusPesanan.selesai =>
        'Diterima ${formatTanggal(p.waktuStatus(StatusPesanan.selesai) ?? p.waktu)}',
      StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
    };
    final warna = warnaStatus(p.status);

    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              labelStatus(p.status),
              style: Huruf.isi(
                context,
                11.5,
                warna: warna,
                tebal: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(judul, style: Huruf.judul(context, 21)),
          const SizedBox(height: 6),
          Text(
            '${kurir.nama}  •  ${p.resi.isEmpty ? 'No. resi menyusul' : p.resi}',
            style: Huruf.isi(context, 12.5, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

class _KartuPeta extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _KartuPeta({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tujuan = pesanan.alamat.kota.replaceFirst(
      RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
      '',
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 2.0,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progresStatus(pesanan.status)),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) => CustomPaint(
            painter: _PetaPainter(
              progres: t,
              asal: umkm.kota,
              tujuan: tujuan.isEmpty ? 'Tujuan' : tujuan,
              gelap: context.modeGelap,
              warnaRute: w.aksen,
              warnaTeks: w.teks,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'Peta ilustrasi • bukan lokasi langsung',
                  style: Huruf.isi(context, 10, warna: w.teksLembut),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PetaPainter extends CustomPainter {
  final double progres;
  final String asal;
  final String tujuan;
  final bool gelap;
  final Color warnaRute;
  final Color warnaTeks;

  _PetaPainter({
    required this.progres,
    required this.asal,
    required this.tujuan,
    required this.gelap,
    required this.warnaRute,
    required this.warnaTeks,
  });

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..color = gelap ? const Color(0xFF2B2326) : const Color(0xFFEDE6DC),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s.width * 0.16, s.height),
      Paint()
        ..color = gelap ? const Color(0xFF263437) : const Color(0xFFC9DCD8),
    );

    final jalan = Paint()
      ..color = gelap ? const Color(0xFF3B3034) : Colors.white
      ..strokeWidth = s.height * 0.07
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final x = s.width * (0.28 + i * 0.2);
      canvas.drawLine(
        Offset(x, s.height * 1.1),
        Offset(x + s.width * 0.12, -s.height * 0.1),
        jalan,
      );
    }
    for (final y in [0.22, 0.55, 0.85]) {
      canvas.drawLine(
        Offset(s.width * 0.16, s.height * y),
        Offset(s.width, s.height * (y - 0.06)),
        jalan,
      );
    }

    final titik = [
      Offset(s.width * 0.86, s.height * 0.16),
      Offset(s.width * 0.80, s.height * 0.40),
      Offset(s.width * 0.58, s.height * 0.46),
      Offset(s.width * 0.52, s.height * 0.78),
      Offset(s.width * 0.26, s.height * 0.80),
    ];
    final rute = Path()..moveTo(titik.first.dx, titik.first.dy);
    for (final t in titik.skip(1)) {
      rute.lineTo(t.dx, t.dy);
    }

    final cat = Paint()
      ..color = warnaRute
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final m in rute.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 10, m.length)), cat);
        d += 18;
      }
    }

    void pin(Offset o, String label, bool kanan) {
      canvas.drawCircle(o, 9, Paint()..color = Colors.white);
      canvas.drawCircle(
        o,
        9,
        Paint()
          ..color = warnaRute
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(o, 3.5, Paint()..color = warnaRute);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: hurufIsi,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: warnaTeks,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: s.width * 0.4);
      final x = kanan ? o.dx - tp.width - 14 : o.dx + 14;
      tp.paint(canvas, Offset(x, o.dy - tp.height / 2));
    }

    pin(titik.first, asal, true);
    pin(titik.last, tujuan, false);

    final metrik = rute.computeMetrics().first;
    final pos =
        metrik.getTangentForOffset(metrik.length * progres)?.position ??
        titik.first;
    canvas.drawCircle(
      pos,
      18,
      Paint()..color = warnaRute.withValues(alpha: 0.2),
    );
    canvas.drawCircle(pos, 14, Paint()..color = warnaRute);
    final ikon = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.local_shipping_rounded.codePoint),
        style: TextStyle(
          fontSize: 16,
          fontFamily: Icons.local_shipping_rounded.fontFamily,
          package: Icons.local_shipping_rounded.fontPackage,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    ikon.paint(canvas, pos - Offset(ikon.width / 2, ikon.height / 2));
  }

  @override
  bool shouldRepaint(_PetaPainter old) =>
      old.progres != progres ||
      old.gelap != gelap ||
      old.asal != asal ||
      old.tujuan != tujuan;
}

/// "Perjalanan oleh-olehmu": dari riwayat status, terbaru di atas.
class _Perjalanan extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _Perjalanan({required this.pesanan, required this.umkm});

  String _judul(StatusPesanan s) => switch (s) {
    StatusPesanan.menunggu => 'Pesanan dibuat',
    StatusPesanan.dibayar => 'Pembayaran dikonfirmasi',
    StatusPesanan.dikemas => 'Dikemas oleh ${umkm.nama}',
    StatusPesanan.dikirim => 'Dijemput kurir di ${umkm.kota}',
    StatusPesanan.selesai => 'Pesanan diterima',
    StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final langkah =
        (p.riwayat.isEmpty
                ? [RiwayatStatus(StatusPesanan.menunggu, p.waktu)]
                : p.riwayat)
            .reversed
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Perjalanan oleh-olehmu', style: Huruf.judul(context, 21)),
        const SizedBox(height: 14),
        for (var i = 0; i < langkah.length; i++)
          MunculPelan(
            jeda: i * 60,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 26,
                    child: Column(
                      children: [
                        Container(
                          width: i == 0 ? 22 : 16,
                          height: i == 0 ? 22 : 16,
                          margin: EdgeInsets.only(top: i == 0 ? 0 : 3),
                          decoration: BoxDecoration(
                            color: i == 0 ? w.aksen : w.lembut,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            langkah[i].status == StatusPesanan.dibatalkan
                                ? Icons.close_rounded
                                : Icons.check_rounded,
                            size: i == 0 ? 14 : 11,
                            color: i == 0 ? Colors.white : w.aksen,
                          ),
                        ),
                        if (i < langkah.length - 1)
                          Expanded(child: Container(width: 2, color: w.garis)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _judul(langkah[i].status),
                            style: Huruf.isi(
                              context,
                              14,
                              tebal: i == 0 ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              formatTanggal(langkah[i].waktu),
                              if (langkah[i].ket.isNotEmpty) langkah[i].ket,
                            ].join(' • '),
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: w.teksLembut,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _KartuAlamat extends StatelessWidget {
  final Alamat alamat;
  const _KartuAlamat({required this.alamat});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Kartu(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.location_on_outlined, color: w.aksen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${alamat.nama} • ${alamat.label}',
                  style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  alamat.lengkap,
                  style: Huruf.isi(
                    context,
                    12.5,
                    warna: w.teksLembut,
                    tinggi: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuBarang extends StatelessWidget {
  final Pesanan pesanan;

  const _KartuBarang({required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final selesai = p.status == StatusPesanan.selesai;
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selesai) ...[
            Text(
              'Pesanan sudah diterima. Bagikan kato sanak lewat ulasan!',
              style: Huruf.isi(
                context,
                12.5,
                warna: w.emas,
                tebal: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final b in p.barang) ...[
            Row(
              children: [
                FotoProduk(produk: b.produk, ukuran: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.produk.nama,
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                      ),
                      Text(
                        '${b.varian.label} × ${b.jumlah}',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatRupiah(b.subtotal),
                  style: Huruf.isi(
                    context,
                    13.5,
                    warna: w.aksen,
                    tebal: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (selesai) ...[
              const SizedBox(height: 8),
              TombolUlasan(pesanan: p, item: b),
            ],
            const SizedBox(height: 12),
          ],
          Divider(height: 8, color: w.garis),
          BarisRincian('Ongkir', formatRupiah(p.ongkir)),
          if (p.diskon > 0)
            BarisRincian(
              'Potongan',
              '−${formatRupiah(p.diskon)}',
              warnaNilai: w.hijau,
            ),
          BarisRincian(
            'Total kiriman ini',
            formatRupiah(p.total),
            tebal: true,
            warnaNilai: w.aksen,
          ),
        ],
      ),
    );
  }
}

/// Info pengembalian dana (simulasi) untuk pesanan yang dibatalkan.
class _KartuRefund extends StatelessWidget {
  final Refund refund;

  const _KartuRefund({required this.refund});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final selesai = DateTime.now().difference(refund.waktu).inDays >= 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: w.hijauLatar,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.currency_exchange_rounded, color: w.hijau),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selesai
                      ? 'Dana sudah dikembalikan'
                      : 'Dana sedang dikembalikan',
                  style: Huruf.isi(
                    context,
                    14,
                    tebal: FontWeight.w700,
                    warna: w.hijau,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatRupiah(refund.jumlah)} ke ${refund.tujuan} • '
                  '${selesai ? 'selesai' : '1–3 hari kerja'} (simulasi)',
                  style: Huruf.isi(context, 12.5, warna: w.teks, tinggi: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
