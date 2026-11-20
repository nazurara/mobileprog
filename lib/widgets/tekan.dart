import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// =====================================================================
//  ANIMASI TEKAN & TOMBOL UTAMA
//  Tekan       : pembungkus apa saja -> mengecil saat ditekan, sedikit
//                naik saat kursor di atasnya (laptop/komputer).
//  TombolUtama : tombol marun lebar dengan animasi tekan + loading.
// =====================================================================

class Tekan extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  /// Skala saat ditekan (0.96 = mengecil 4%).
  final double skalaTekan;

  /// Naik berapa piksel saat kursor di atasnya.
  final double naikHover;
  final String? tooltip;

  const Tekan({
    super.key,
    required this.child,
    this.onTap,
    this.skalaTekan = 0.96,
    this.naikHover = 0,
    this.tooltip,
  });

  @override
  State<Tekan> createState() => _TekanState();
}

class _TekanState extends State<Tekan> {
  bool _tekan = false;
  bool _hover = false;

  void _atur({bool? tekan, bool? hover}) {
    if (!mounted) return;
    setState(() {
      _tekan = tekan ?? _tekan;
      _hover = hover ?? _hover;
    });
  }

  @override
  Widget build(BuildContext context) {
    final aktif = widget.onTap != null;
    Widget isi = AnimatedScale(
      scale: _tekan ? widget.skalaTekan : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _hover && aktif ? -widget.naikHover : 0),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        builder: (_, dy, child) =>
            Transform.translate(offset: Offset(0, dy), child: child),
        child: widget.child,
      ),
    );

    isi = MouseRegion(
      cursor: aktif ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => _atur(hover: true),
      onExit: (_) => _atur(hover: false, tekan: false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: aktif ? (_) => _atur(tekan: true) : null,
        onTapUp: aktif ? (_) => _atur(tekan: false) : null,
        onTapCancel: aktif ? () => _atur(tekan: false) : null,
        onTap: widget.onTap,
        child: isi,
      ),
    );

    if (widget.tooltip != null) {
      isi = Tooltip(message: widget.tooltip!, child: isi);
    }
    return isi;
  }
}

class TombolUtama extends StatelessWidget {
  final String teks;
  final VoidCallback? onPressed;
  final bool memuat;
  final IconData? ikon;
  final IconData? ikonAkhir;
  final double tinggi;

  /// true = gaya sekunder (latar krem, teks marun).
  final bool sekunder;

  const TombolUtama({
    super.key,
    required this.teks,
    required this.onPressed,
    this.memuat = false,
    this.ikon,
    this.ikonAkhir,
    this.tinggi = 54,
    this.sekunder = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final aktif = onPressed != null && !memuat;
    final latar = sekunder ? w.lembut : w.aksen;
    final depan = sekunder ? w.aksen : Colors.white;

    return Tekan(
      onTap: aktif ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: tinggi,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: aktif ? latar : latar.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          boxShadow: sekunder || !aktif
              ? null
              : [
                  BoxShadow(
                    color: WM.marun.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: memuat
              ? SizedBox(
                  key: const ValueKey('muat'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: depan,
                  ),
                )
              : Row(
                  key: const ValueKey('teks'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ikon != null) ...[
                      Icon(ikon, size: 19, color: depan),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        teks,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.isi(
                          context,
                          15,
                          warna: depan,
                          tebal: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (ikonAkhir != null) ...[
                      const SizedBox(width: 8),
                      Icon(ikonAkhir, size: 18, color: depan),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
