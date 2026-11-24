import 'package:flutter/material.dart';

import '../services/foto_service.dart';
import '../theme/app_theme.dart';

/// Menampilkan gambar dari asset ("assets/images/..."), dari internet
/// ("https://..."), atau foto galeri penjual ("foto:{id}", lihat FotoService).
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
    if (FotoService.dariGaleri(sumber)) {
      return FutureBuilder(
        future: FotoService.muat(sumber),
        builder: (context, snap) {
          final bytes = snap.data;
          if (bytes == null) {
            return snap.connectionState == ConnectionState.done
                ? cadangan
                : ColoredBox(color: Colors.black.withValues(alpha: 0.04));
          }
          return Image.memory(
            bytes,
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => cadangan,
          );
        },
      );
    }
    if (sumber.startsWith('http')) {
      return Image.network(
        sumber,
        fit: fit,
        // Di web: kalau situs foto tidak mengizinkan (CORS), tetap tampil
        // memakai elemen <img> biasa.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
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

/// Pengganti foto yang seragam untuk produk/toko yang belum punya foto:
/// gradasi lembut + ikon kategori (+ nama kategori kalau ruangnya cukup).
class FotoCadangan extends StatelessWidget {
  final IconData ikon;
  final String? label;

  const FotoCadangan({super.key, required this.ikon, this.label});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return LayoutBuilder(
      builder: (context, c) {
        final sisi = c.biggest.shortestSide.isFinite
            ? c.biggest.shortestSide
            : 120.0;
        final besar = sisi >= 120 && label != null;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [w.lembut, w.emas.withValues(alpha: 0.18)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ikon besar samar di pojok sebagai motif.
              Positioned(
                right: -sisi * 0.12,
                bottom: -sisi * 0.12,
                child: Icon(
                  ikon,
                  size: sisi * 0.75,
                  color: w.aksen.withValues(alpha: 0.06),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(ikon, size: sisi * 0.32, color: w.aksen),
                    if (besar) ...[
                      SizedBox(height: sisi * 0.04),
                      Text(
                        label!.toUpperCase(),
                        style: Huruf.label(context, ukuran: 10),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
