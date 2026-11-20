import 'package:flutter/material.dart';

/// Menampilkan gambar dari asset ("assets/images/...") ATAU dari internet
/// ("https://..."). Foto yang nanti diunggah penjual akan berupa URL.
class Gambar extends StatelessWidget {
  final String sumber;
  final BoxFit fit;
  final Widget cadangan;

  const Gambar(
    this.sumber, {
    super.key,
    this.fit = BoxFit.cover,
    this.cadangan = const SizedBox(),
  });

  @override
  Widget build(BuildContext context) {
    if (sumber.isEmpty) return cadangan;
    if (sumber.startsWith('http')) {
      return Image.network(
        sumber,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => cadangan,
        loadingBuilder: (context, child, progres) => progres == null
            ? child
            : ColoredBox(color: Colors.black.withValues(alpha: 0.04)),
      );
    }
    return Image.asset(
      sumber,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => cadangan,
    );
  }
}
