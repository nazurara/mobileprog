import 'package:flutter/material.dart';

import '../data/favorit_data.dart';
import '../theme/app_theme.dart';
import 'minta_masuk.dart';

/// Tombol hati bulat putih di atas foto produk.
/// Saat ditekan: hati "meletup" (membesar lalu kembali) dan berganti warna.
class TombolFavorit extends StatefulWidget {
  final int produkId;
  final double ukuran;

  const TombolFavorit({super.key, required this.produkId, this.ukuran = 36});

  @override
  State<TombolFavorit> createState() => _TombolFavoritState();
}

class _TombolFavoritState extends State<TombolFavorit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  late final Animation<double> _skala = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.35), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 0.9), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.9, end: 1), weight: 35),
  ]).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _tekan() async {
    if (!await pastikanMasuk(context, alasan: 'menyimpan favorit')) return;
    FavoritModel.instance.toggle(widget.produkId);
    if (mounted) _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.ukuran;

    return ListenableBuilder(
      listenable: FavoritModel.instance,
      builder: (context, _) {
        final aktif = FavoritModel.instance.adalah(widget.produkId);

        return Tooltip(
          message: aktif ? 'Hapus dari favorit' : 'Simpan ke favorit',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _tekan,
              child: Container(
                width: u,
                height: u,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ScaleTransition(
                  scale: _skala,
                  child: Icon(
                    aktif ? Icons.favorite : Icons.favorite_border,
                    size: u * 0.56,
                    color: WM.marun,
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
