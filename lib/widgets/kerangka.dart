import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// =====================================================================
//  KERANGKA (skeleton loading)
//  Kotak-kotak abu lembut dengan kilau yang berjalan, sebagai tanda isi
//  sedang dimuat. Bungkus beberapa [KotakKerangka] dengan [Kilau].
// =====================================================================

class Kilau extends StatefulWidget {
  final Widget child;
  const Kilau({super.key, required this.child});

  @override
  State<Kilau> createState() => _KilauState();
}

class _KilauState extends State<Kilau> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final dasar = w.lembut;
    final terang = context.modeGelap
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.75);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, anak) {
        final x = -1.5 + 3 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(x - 0.6, -0.3),
            end: Alignment(x + 0.6, 0.3),
            colors: [dasar, Color.alphaBlend(terang, dasar), dasar],
            stops: const [0.1, 0.5, 0.9],
          ).createShader(r),
          child: anak,
        );
      },
    );
  }
}

/// Satu kotak kerangka.
class KotakKerangka extends StatelessWidget {
  final double? lebar;
  final double tinggi;
  final double sudut;
  final bool bulat;

  const KotakKerangka({
    super.key,
    this.lebar,
    required this.tinggi,
    this.sudut = 10,
    this.bulat = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        color: context.wm.lembut,
        shape: bulat ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: bulat ? null : BorderRadius.circular(sudut),
      ),
    );
  }
}
