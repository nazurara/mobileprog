import 'package:flutter/widgets.dart';

// =====================================================================
//  RESPONSIF: HP, TABLET, LAPTOP/KOMPUTER
//   - HP      : lebar < 600   -> menu bawah melayang, grid 2 kolom
//   - Tablet  : 600 - 1099    -> menu samping (rail), grid 3-4 kolom
//   - Desktop : >= 1100       -> sidebar lebar, grid 4-5 kolom
// =====================================================================

enum Layar { hp, tablet, desktop }

extension ResponsifX on BuildContext {
  double get lebarLayar => MediaQuery.sizeOf(this).width;

  Layar get layar {
    final w = lebarLayar;
    if (w >= 1100) return Layar.desktop;
    if (w >= 600) return Layar.tablet;
    return Layar.hp;
  }

  bool get diHp => layar == Layar.hp;
  bool get diTablet => layar == Layar.tablet;
  bool get diDesktop => layar == Layar.desktop;

  /// Jarak tepi kiri-kanan halaman.
  double get tepi => switch (layar) {
    Layar.hp => 20,
    Layar.tablet => 28,
    Layar.desktop => 40,
  };
}

/// Jumlah kolom grid produk berdasarkan lebar ruang yang tersedia
/// (bukan lebar layar, karena di tablet/desktop ada menu samping).
int kolomGrid(double lebarTersedia) {
  if (lebarTersedia >= 1150) return 5;
  if (lebarTersedia >= 880) return 4;
  if (lebarTersedia >= 560) return 3;
  return 2;
}

/// Membatasi lebar konten supaya tidak melar di layar lebar.
class BatasLebar extends StatelessWidget {
  final Widget child;
  final double maks;
  final AlignmentGeometry alignment;

  const BatasLebar({
    super.key,
    required this.child,
    this.maks = 1240,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maks),
        child: child,
      ),
    );
  }
}
