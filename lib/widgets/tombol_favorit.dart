import 'package:flutter/material.dart';

import '../data/favorit_data.dart';

/// Tombol hati bulat putih. Ditaruh di atas foto produk.
class TombolFavorit extends StatelessWidget {
  final int produkId;
  final double ukuran;

  const TombolFavorit({super.key, required this.produkId, this.ukuran = 36});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FavoritModel.instance,
      builder: (context, _) {
        final aktif = FavoritModel.instance.adalah(produkId);

        return Tooltip(
          message: aktif ? 'Hapus dari favorit' : 'Tambah ke favorit',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => FavoritModel.instance.toggle(produkId),
              child: Container(
                width: ukuran,
                height: ukuran,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    aktif ? Icons.favorite : Icons.favorite_border,
                    key: ValueKey(aktif),
                    size: ukuran * 0.55,
                    color: aktif ? const Color(0xFF8B1E2D) : Colors.black54,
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