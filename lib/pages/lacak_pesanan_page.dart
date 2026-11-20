import 'dart:async';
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
import 'pesan_page.dart';

// =====================================================================
//  LACAK PESANAN
//  Satu pesanan bisa berisi beberapa kiriman (satu per UMKM). Tiap
//  kiriman punya resi, peta ilustrasi, dan perjalanan sendiri.
//
//  Tracking masih SIMULASI: tahapnya dihitung dari waktu mulai dikemas
//  (Pesanan.mulaiKemas, tersimpan di Firebase), jadi tetap berjalan
//  walau aplikasi ditutup. Mau lebih cepat/lambat? Ubah dua angka ini.
//  Nanti, kalau panel penjual sudah ada, status asli dari penjual
//  tinggal menggantikan isi tahap() dan waktu().
// =====================================================================

/// Lama dari "Dikemas" sampai "Dijemput kurir".
const Duration _jedaKemas = Duration(minutes: 2);

/// Lama dari "Dijemput kurir" sampai "Tiba".
const Duration _jedaKirim = Duration(minutes: 5);

class TrackingModel extends ChangeNotifier {
  TrackingModel._() {
    Timer.periodic(const Duration(seconds: 10), (_) => notifyListeners());
  }
  static final TrackingModel instance = TrackingModel._();

  /// Cadangan untuk pesanan lama yang belum punya waktu mulai.
  void mulai(Pesanan p) {
    if (p.status != StatusPesanan.dikemas || p.mulaiKemas != null) return;
    p.mulaiKemas = DateTime.now();
    scheduleMicrotask(PesananModel.instance.perbarui);
  }

  /// 0 = dikemas, 1 = dikirim, 2 = tiba.
  int tahap(Pesanan p) {
    final m = p.mulaiKemas;
    if (m == null) return 0;
    final s = DateTime.now().difference(m);
    if (s >= _jedaKemas + _jedaKirim) return 2;
    return s >= _jedaKemas ? 1 : 0;
  }

  /// Waktu sebuah tahap tercapai (null kalau belum).
  DateTime? waktu(Pesanan p, int tahap) {
    final m = p.mulaiKemas;
    if (m == null) return null;
    final jeda = [Duration.zero, _jedaKemas, _jedaKemas + _jedaKirim];
    final t = m.add(jeda[tahap]);
    return t.isAfter(DateTime.now()) ? null : t;
  }

  /// Waktu paket tiba di hub kota tujuan (di tengah perjalanan).
  DateTime? waktuHub(Pesanan p) {
    final m = p.mulaiKemas;
    if (m == null) return null;
    final t = m.add(_jedaKemas + _jedaKirim * 0.6);
    return t.isAfter(DateTime.now()) ? null : t;
  }

  /// Posisi truk di peta: 0 (di toko) sampai 1 (sampai tujuan).
  double progres(Pesanan p) {
    final m = p.mulaiKemas;
    if (m == null) return 0;
    final jalan = DateTime.now().difference(m) - _jedaKemas;
    if (jalan.isNegative) return 0;
    return (jalan.inMilliseconds / _jedaKirim.inMilliseconds).clamp(0.0, 1.0);
  }
}

class LacakPesananPage extends StatefulWidget {
  final Pesanan pesanan;

  const LacakPesananPage({super.key, required this.pesanan});

  @override
  State<LacakPesananPage> createState() => _LacakPesananPageState();
}

class _LacakPesananPageState extends State<LacakPesananPage> {
  int _kiriman = 0;

  @override
  void initState() {
    super.initState();
    TrackingModel.instance.mulai(widget.pesanan);
  }

  void _hubungiKurir(Umkm umkm, String resi) {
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
                  'Pelacakan masih simulasi, jadi kurir belum bisa dihubungi '
                  'langsung. Tanyakan ke penjual atau salin nomor resi.',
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
                              resi,
                              style: Huruf.isi(ctx, 15, tebal: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Tekan(
                        tooltip: 'Salin',
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: resi));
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
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChatPage(umkm: umkm)),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final tepi = context.tepi;

    return ListenableBuilder(
      listenable: Listenable.merge([
        TrackingModel.instance,
        PesananModel.instance,
      ]),
      builder: (context, _) {
        final kiriman = p.kiriman.entries.toList();
        final i = _kiriman.clamp(0, kiriman.length - 1);
        final umkm = umkmById(kiriman[i].key);
        final barang = kiriman[i].value;
        final resi = p.resi(umkm.id);
        final lebar = context.lebarLayar >= 900;

        final kiri = <Widget>[
          _KartuStatus(pesanan: p, resi: resi),
          const SizedBox(height: 14),
          _KartuPeta(pesanan: p, umkm: umkm),
        ];
        final kanan = <Widget>[
          _Perjalanan(pesanan: p, umkm: umkm),
          const SizedBox(height: 18),
          _KartuAlamat(alamat: p.alamat),
          const SizedBox(height: 14),
          _KartuBarang(pesanan: p, barang: barang),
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
                      const JudulHalaman('Lacak pesanan'),
                      const SizedBox(height: 12),
                      if (kiriman.length > 1) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var k = 0; k < kiriman.length; k++)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _ChipKiriman(
                                    label:
                                        'Kiriman ${k + 1} • ${kiriman[k].value.first.produk.nama.split(' ').last}',
                                    aktif: k == i,
                                    onTap: () => setState(() => _kiriman = k),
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
                          key: ValueKey(i),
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
                  child: TombolUtama(
                    teks: 'Hubungi kurir',
                    sekunder: true,
                    onPressed: () => _hubungiKurir(umkm, resi),
                  ),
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

/// Status, perkiraan tiba, layanan + no. resi.
class _KartuStatus extends StatelessWidget {
  final Pesanan pesanan;
  final String resi;

  const _KartuStatus({required this.pesanan, required this.resi});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final model = TrackingModel.instance;
    final kurir = kurirDariNama(p.kurir);
    final tahap = model.tahap(p);

    late final String status;
    late final Color warna;
    late final String judul;
    if (p.status == StatusPesanan.menungguPembayaran) {
      status = 'Menunggu pembayaran';
      warna = Colors.orange.shade800;
      judul = 'Bayar sebelum ${formatTanggal(p.batasBayar)}';
    } else if (p.status == StatusPesanan.dibatalkan) {
      status = 'Dibatalkan';
      warna = Colors.grey;
      judul = 'Pesanan dibatalkan';
    } else if (tahap == 2) {
      status = 'Sudah tiba';
      warna = w.hijau;
      judul = 'Tiba ${formatTanggal(model.waktu(p, 2)!)}';
    } else {
      status = tahap == 1 ? 'Dalam perjalanan' : 'Sedang dikemas';
      warna = w.hijau;
      final perkiraan = p.waktu.add(Duration(days: kurir.hari));
      judul = 'Tiba ${formatTanggalPendek(perkiraan)}, sebelum 18.00';
    }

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
              status,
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
            '${kurir.nama}  •  $resi',
            style: Huruf.isi(context, 12.5, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

/// Peta ilustrasi: rute putus-putus dari kota UMKM ke kota tujuan, truk
/// bergerak sesuai progres.
class _KartuPeta extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _KartuPeta({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final progres = TrackingModel.instance.progres(pesanan);
    final tujuan = pesanan.alamat.kota.replaceFirst(
      RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
      '',
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 2.0,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progres),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) => CustomPaint(
            painter: _PetaPainter(
              progres: t,
              asal: umkm.kota,
              tujuan: tujuan,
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
    // Latar dan "sungai"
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

    // Jalan-jalan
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

    // Titik rute: asal (kanan atas) -> tujuan (kiri bawah)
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

    // Garis putus-putus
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

    // Pin asal & tujuan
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

    // Truk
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

class _Langkah {
  final String judul;
  final String ket;
  final DateTime waktu;
  const _Langkah(this.judul, this.ket, this.waktu);
}

/// "Perjalanan oleh-olehmu": langkah yang sudah terjadi, terbaru di atas.
class _Perjalanan extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _Perjalanan({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final m = TrackingModel.instance;
    final tujuan = p.alamat.kota;

    final langkah = <_Langkah>[
      _Langkah('Pesanan dibuat', p.metodeBayar, p.waktu),
      if (p.status == StatusPesanan.dikemas && p.mulaiKemas != null) ...[
        _Langkah(
          'Pembayaran dikonfirmasi',
          'Terima kasih, sanak',
          p.mulaiKemas!,
        ),
        _Langkah(
          'Dikemas oleh ${umkm.nama}',
          'Dikemas rapi dengan tangan',
          p.mulaiKemas!.add(const Duration(seconds: 20)),
        ),
        if (m.waktu(p, 1) != null)
          _Langkah(
            'Dijemput kurir di ${umkm.kota}',
            'Paket dalam perjalanan',
            m.waktu(p, 1)!,
          ),
        if (m.waktuHub(p) != null)
          _Langkah(
            'Paket tiba di hub $tujuan',
            'Sedang disortir',
            m.waktuHub(p)!,
          ),
        if (m.waktu(p, 2) != null)
          _Langkah(
            'Tiba di alamat sanak',
            'Selamat menikmati oleh-olehnya!',
            m.waktu(p, 2)!,
          ),
      ],
      if (p.status == StatusPesanan.dibatalkan)
        _Langkah('Pesanan dibatalkan', 'Tidak ada biaya yang ditagih', p.waktu),
    ].reversed.toList();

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
                            Icons.check_rounded,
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
                            langkah[i].judul,
                            style: Huruf.isi(
                              context,
                              14,
                              tebal: i == 0 ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${formatTanggal(langkah[i].waktu)} • ${langkah[i].ket}',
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
  final List<CartItem> barang;

  const _KartuBarang({required this.pesanan, required this.barang});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tiba =
        pesanan.status == StatusPesanan.dikemas &&
        TrackingModel.instance.tahap(pesanan) == 2;
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tiba) ...[
            Text(
              'Paket sudah tiba. Bagikan kato sanak lewat ulasan!',
              style: Huruf.isi(
                context,
                12.5,
                warna: w.emas,
                tebal: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final b in barang) ...[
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
            if (tiba) ...[
              const SizedBox(height: 8),
              TombolUlasan(pesanan: pesanan, item: b),
            ],
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
