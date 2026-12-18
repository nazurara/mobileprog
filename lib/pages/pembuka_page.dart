import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// =====================================================================
//  PEMBUKA (animasi saat aplikasi dibuka)
//  Logo Warung Minang muncul, wajik emas berkembang dari tengah, lalu
//  tulisan pembuka. Sementara itu Firebase & data disiapkan di belakang.
//  Setelah keduanya selesai -> Halaman Masuk (belum login) atau Beranda
//  (sudah login). Animasinya sama untuk keduanya.
// =====================================================================

class PembukaAplikasi extends StatefulWidget {
  /// Pekerjaan yang ditunggu (Firebase, sesi login, data awal).
  final Future<void> Function() siapkan;

  /// Halaman sesudah pembuka (gerbang Masuk / Beranda).
  final WidgetBuilder lanjut;

  const PembukaAplikasi({
    super.key,
    required this.siapkan,
    required this.lanjut,
  });

  @override
  State<PembukaAplikasi> createState() => _PembukaAplikasiState();
}

class _PembukaAplikasiState extends State<PembukaAplikasi>
    with TickerProviderStateMixin {
  // Animasi masuk (sekali) & animasi keluar.
  late final AnimationController _masuk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  // Jam untuk sinar berputar & wajik jatuh (berulang terus).
  late final AnimationController _gerak = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();
  late final AnimationController _keluar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  // Garis emas berjalan, hanya tampil kalau persiapan masih lama.
  late final AnimationController _muat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  bool _siap = false;
  bool _selesai = false;
  bool _lama = false;
  Object? _galat;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    // Warna pembuka ikut pilihan Terang/Gelap di aplikasi (bukan setelan
    // HP). Pilihan itu dibaca dulu (sekejap) sebelum animasi dimulai.
    await TemaModel.instance.muat();
    if (mounted) setState(() {});
    final kerja = () async {
      try {
        await widget.siapkan();
      } catch (e) {
        debugPrint('pembuka: $e');
        _galat = e;
      }
      _siap = true;
    }();
    await _masuk.forward();
    if (!_siap && mounted) {
      setState(() => _lama = true);
      _muat.repeat();
    }
    await kerja;
    if (!mounted) return;
    if (_galat != null) {
      setState(() {});
      return;
    }
    _muat.stop();
    await _keluar.forward();
    if (mounted) setState(() => _selesai = true);
  }

  Future<void> _ulangi() async {
    setState(() {
      _galat = null;
      _siap = false;
    });
    _masuk.reset();
    _keluar.reset();
    await _mulai();
  }

  @override
  void dispose() {
    _masuk.dispose();
    _gerak.dispose();
    _keluar.dispose();
    _muat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Latar di belakang transisi, supaya saat berganti ke halaman berikutnya
    // tidak sempat terlihat hitam (di web tertutup latar HTML).
    final gelap = TemaModel.instance.gelap;
    return ColoredBox(
      color: gelap ? WM.gelapLatar : WM.krem,
      child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (anak, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.98, end: 1.0).animate(a),
          child: anak,
        ),
      ),
      child: _selesai
          ? KeyedSubtree(
              key: const ValueKey('lanjut'),
              child: Builder(builder: widget.lanjut),
            )
          : KeyedSubtree(
              key: const ValueKey('pembuka'),
              child: _layarPembuka(context),
            ),
      ),
    );
  }

  Widget _layarPembuka(BuildContext context) {
    // Ikut pilihan Terang/Gelap di aplikasi, bukan setelan HP.
    final gelap = TemaModel.instance.gelap;
    final latar = gelap ? WM.gelapLatar : WM.krem;
    final logoWarna = gelap ? WM.emasMuda : null;
    final teksWarna = gelap ? WM.emasMuda : WM.teksLembut;

    // SizedBox.expand: latar memenuhi seluruh layar (di Android tidak
    // ada latar HTML di belakangnya, jadi tanpa ini sisanya hitam).
    return Material(
      color: latar,
      child: SizedBox.expand(
        child: AnimatedBuilder(
        animation: Listenable.merge([_masuk, _keluar, _muat, _gerak]),
        builder: (context, _) {
          final t = _masuk.value;
          final k = Curves.easeInCubic.transform(_keluar.value);

          double bagian(double a, double b, [Curve c = Curves.easeOutCubic]) =>
              c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

          final logo = bagian(0, 0.3, Curves.easeOutBack);
          final cahaya = bagian(0.05, 0.45);
          final teks = bagian(0.38, 0.62);
          // Sinar & wajik jatuh muncul pelan SETELAH logo tampil.
          final sinar = bagian(0.3, 0.75, Curves.easeInOut);
          final partikel = bagian(0.42, 0.85, Curves.easeInOut);
          final detik = _gerak.value * 40;

          return Opacity(
            opacity: 1 - k,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Sinar emas berputar pelan.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _Sinar(
                        sudut: _gerak.value * 2 * math.pi,
                        kekuatan: sinar * (gelap ? 0.5 : 1),
                      ),
                    ),
                  ),
                ),
                // Wajik emas berjatuhan sambil berputar.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _WajikJatuh(detik: detik, kekuatan: partikel),
                    ),
                  ),
                ),
                // Cahaya emas lembut di belakang logo.
                Transform.scale(
                  scale: 0.6 + 0.6 * cahaya + 0.4 * k,
                  child: Opacity(
                    opacity: 0.55 * cahaya,
                    child: Container(
                      width: 360,
                      height: 360,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            WM.emasMuda.withValues(alpha: gelap ? 0.18 : 0.7),
                            WM.emasMuda.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo: membesar memantul sambil naik.
                    Transform.translate(
                      offset: Offset(0, 24 * (1 - logo) - 10 * k),
                      child: Transform.scale(
                        scale: 0.7 + 0.3 * logo + 0.12 * k,
                        child: Opacity(
                          opacity: logo.clamp(0.0, 1.0),
                          child: Image.asset(
                            'assets/images/logo_warung_minang.png',
                            width: 210,
                            color: logoWarna,
                            errorBuilder: (_, _, _) => Text(
                              'Warung Minang',
                              style: Huruf.judul(context, 34, warna: WM.marun),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    // Wajik emas berkembang dari tengah.
                    SizedBox(
                      height: 14,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = -4; i <= 4; i++)
                            _Wajik(
                              nilai: bagian(
                                0.22 + i.abs() * 0.03,
                                0.36 + i.abs() * 0.03,
                                Curves.easeOutBack,
                              ),
                              besar: i == 0,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Transform.translate(
                      offset: Offset(0, 10 * (1 - teks)),
                      child: Opacity(
                        opacity: teks,
                        child: Text(
                          'OLEH-OLEH DARI RANAH MINANG',
                          style: Huruf.isi(
                            context,
                            11.5,
                            warna: teksWarna,
                            tebal: FontWeight.w700,
                            jarak: 2.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Garis muat (hanya kalau masih menunggu) / galat.
                    SizedBox(
                      height: 44,
                      child: _galat != null
                          ? TextButton.icon(
                              onPressed: _ulangi,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Gagal memuat. Coba lagi'),
                            )
                          : AnimatedOpacity(
                              opacity: _lama ? 1 : 0,
                              duration: const Duration(milliseconds: 300),
                              child: _GarisMuat(nilai: _muat.value),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
        ),
      ),
    );
  }
}

class _Wajik extends StatelessWidget {
  final double nilai;
  final bool besar;
  const _Wajik({required this.nilai, this.besar = false});

  @override
  Widget build(BuildContext context) {
    final s = besar ? 11.0 : 7.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Transform.scale(
        scale: nilai.clamp(0.0, 1.3),
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: s,
            height: s,
            color: besar ? WM.marun : WM.emas,
          ),
        ),
      ),
    );
  }
}

/// Garis tipis dengan kilau emas yang berjalan.
class _GarisMuat extends StatelessWidget {
  final double nilai;
  const _GarisMuat({required this.nilai});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 120,
          height: 3,
          child: Stack(
            children: [
              Container(color: WM.emas.withValues(alpha: 0.2)),
              FractionallySizedBox(
                widthFactor: 0.4,
                child: Transform.translate(
                  offset: Offset(-48 + 168 * nilai, 0),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0x00A7782C), WM.emas, Color(0x00A7782C)],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sinar emas dari tengah layar, memudar ke pinggir (kanvas, ringan).
class _Sinar extends CustomPainter {
  final double sudut;
  final double kekuatan;
  const _Sinar({required this.sudut, required this.kekuatan});

  @override
  void paint(Canvas canvas, Size size) {
    if (kekuatan <= 0) return;
    final pusat = Offset(size.width / 2, size.height * 0.47);
    final r = math.max(size.width, size.height) * 0.75;
    final cat = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD6AA5A).withValues(alpha: 0.16 * kekuatan),
          const Color(0xFFD6AA5A).withValues(alpha: 0),
        ],
        stops: const [0.08, 0.75],
      ).createShader(Rect.fromCircle(center: pusat, radius: r));
    const jumlah = 18;
    const lebar = (2 * math.pi / jumlah) * 0.42;
    for (var i = 0; i < jumlah; i++) {
      final a = sudut + i * 2 * math.pi / jumlah;
      final jalur = Path()
        ..moveTo(pusat.dx, pusat.dy)
        ..lineTo(
          pusat.dx + r * math.cos(a - lebar / 2),
          pusat.dy + r * math.sin(a - lebar / 2),
        )
        ..lineTo(
          pusat.dx + r * math.cos(a + lebar / 2),
          pusat.dy + r * math.sin(a + lebar / 2),
        )
        ..close();
      canvas.drawPath(jalur, cat);
    }
  }

  @override
  bool shouldRepaint(_Sinar l) => l.sudut != sudut || l.kekuatan != kekuatan;
}

/// Wajik emas kecil yang jatuh pelan, bergoyang, dan membalik.
class _WajikJatuh extends CustomPainter {
  final double detik;
  final double kekuatan;
  const _WajikJatuh({required this.detik, required this.kekuatan});

  static final _data = List.generate(12, (i) {
    final acak = math.Random(i * 7919 + 3);
    return (
      x: 0.04 + acak.nextDouble() * 0.92,
      lama: 10 + acak.nextDouble() * 5, // detik untuk sekali jatuh
      fase: acak.nextDouble(),
      ukuran: 6 + acak.nextDouble() * 4,
      balik: 5 + acak.nextDouble() * 4, // detik sekali membalik
      goyang: 3 + acak.nextDouble() * 2,
      warna: const [
        Color(0xFFF1D9A6),
        Color(0xFFE3BE74),
        Color(0xFFC9933E),
      ][i % 3],
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (kekuatan <= 0) return;
    for (final d in _data) {
      final f = (detik / d.lama + d.fase) % 1.0;
      final y = -20 + f * (size.height + 40);
      final x =
          d.x * size.width +
          14 * math.sin((detik / d.goyang + d.fase) * 2 * math.pi);
      // Muncul & hilang pelan di atas dan bawah layar.
      final tepi = f < 0.12 ? f / 0.12 : (f > 0.85 ? (1 - f) / 0.15 : 1.0);
      final jauh = d.ukuran < 7.5;
      final alfa = (jauh ? 0.6 : 0.9) * tepi * kekuatan;
      final balik = math.cos((detik / d.balik + d.fase) * 2 * math.pi);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.pi / 4 + detik / d.balik * math.pi);
      canvas.scale(1, balik.abs() < 0.15 ? 0.15 : balik.abs());
      final kotak = Rect.fromCenter(
        center: Offset.zero,
        width: d.ukuran,
        height: d.ukuran,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kotak.inflate(2), const Radius.circular(3)),
        Paint()
          ..color = const Color(0xFFC9933E).withValues(alpha: 0.25 * alfa)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(kotak, const Radius.circular(1.5)),
        Paint()..color = d.warna.withValues(alpha: alfa),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_WajikJatuh l) =>
      l.detik != detik || l.kekuatan != kekuatan;
}
