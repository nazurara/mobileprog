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
    duration: const Duration(milliseconds: 2000),
  );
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
    _keluar.dispose();
    _muat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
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
    );
  }

  Widget _layarPembuka(BuildContext context) {
    // Tema belum dimuat: ikuti terang/gelap perangkat (sama dengan web).
    final gelap = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final latar = gelap ? WM.gelapLatar : WM.krem;
    final logoWarna = gelap ? WM.emasMuda : null;
    final teksWarna = gelap ? WM.emasMuda : WM.teksLembut;

    return Material(
      color: latar,
      child: AnimatedBuilder(
        animation: Listenable.merge([_masuk, _keluar, _muat]),
        builder: (context, _) {
          final t = _masuk.value;
          final k = Curves.easeInCubic.transform(_keluar.value);

          double bagian(double a, double b, [Curve c = Curves.easeOutCubic]) =>
              c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

          final logo = bagian(0, 0.4, Curves.easeOutBack);
          final cahaya = bagian(0.05, 0.6);
          final teks = bagian(0.5, 0.85);

          return Opacity(
            opacity: 1 - k,
            child: Stack(
              alignment: Alignment.center,
              children: [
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
                                0.3 + i.abs() * 0.045,
                                0.5 + i.abs() * 0.045,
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
