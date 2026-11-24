import 'package:flutter/material.dart';

import '../data/favorit_data.dart';
import '../panel/admin/panel_admin_page.dart';
import '../panel/penjual/toko_saya_page.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import 'favorit_page.dart';
import 'home_page.dart';
import 'jelajah_page.dart';
import 'keranjang_page.dart';
import 'profil_page.dart';

// =====================================================================
//  KERANGKA APLIKASI (setelah masuk / sebagai tamu)
//  5 tab: Beranda, Jelajah, Favorit, Keranjang, Profil.
//   - HP      : menu bawah marun melayang, tab aktif "naik" jadi lingkaran
//   - Tablet  : menu samping ramping (ikon + label kecil)
//   - Desktop : sidebar lebar dengan logo dan nama akun
// =====================================================================

/// Tab yang sedang aktif. Bisa diubah dari halaman mana saja.
final ValueNotifier<int> tabToko = ValueNotifier<int>(0);

class TabToko {
  TabToko._();
  static const beranda = 0;
  static const jelajah = 1;
  static const favorit = 2;
  static const keranjang = 3;
  static const profil = 4;

  /// Tab tambahan: "Toko" (penjual) atau "Admin" (admin).
  static const panel = 5;
}

/// Tutup semua halaman di atas kerangka, lalu pindah ke tab tertentu.
void bukaTab(BuildContext context, int tab) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  tabToko.value = tab;
}

/// Pindah ke Jelajah dengan kategori / urutan / fokus pencarian tertentu.
void bukaJelajah(
  BuildContext context, {
  String? kategori,
  UrutJelajah? urut,
  bool fokusCari = false,
}) {
  permintaanJelajah.value = PermintaanJelajah(
    kategori: kategori,
    urut: urut,
    fokusCari: fokusCari,
  );
  bukaTab(context, TabToko.jelajah);
}

class _Menu {
  /// Id tab (lihat TabToko), bukan posisi di menu.
  final int id;
  final String label;
  final IconData ikon;
  final IconData ikonAktif;
  const _Menu(this.id, this.label, this.ikon, this.ikonAktif);
}

const _beranda = _Menu(
  TabToko.beranda,
  'Beranda',
  Icons.home_outlined,
  Icons.home_rounded,
);
const _jelajah = _Menu(
  TabToko.jelajah,
  'Jelajah',
  Icons.grid_view_outlined,
  Icons.grid_view_rounded,
);
const _favorit = _Menu(
  TabToko.favorit,
  'Favorit',
  Icons.favorite_border,
  Icons.favorite,
);
const _keranjang = _Menu(
  TabToko.keranjang,
  'Keranjang',
  Icons.shopping_cart_outlined,
  Icons.shopping_cart,
);
const _profil = _Menu(
  TabToko.profil,
  'Profil',
  Icons.person_outline,
  Icons.person,
);

/// Menu sesuai peran akun:
///  - pembeli/tamu : Beranda, Jelajah, Favorit, Keranjang, Profil
///  - penjual      : Toko, Profil
///  - admin        : Admin, Profil
List<_Menu> _menuUntukPeran() {
  final p = ProfilService.instance;
  if (AuthService.instance.sudahLogin && p.adalahAdmin) {
    return const [
      _Menu(
        TabToko.panel,
        'Admin',
        Icons.admin_panel_settings_outlined,
        Icons.admin_panel_settings,
      ),
      _profil,
    ];
  }
  if (AuthService.instance.sudahLogin && p.adalahPenjual) {
    return const [
      _Menu(TabToko.panel, 'Toko', Icons.storefront_outlined, Icons.storefront),
      _profil,
    ];
  }
  return const [_beranda, _jelajah, _favorit, _keranjang, _profil];
}

/// Tab pertama untuk peran ini (dipakai setelah masuk/keluar).
int tabAwalPeran() => _menuUntukPeran().first.id;

/// Angka kecil di ikon (favorit & keranjang).
int _lencana(int id) => switch (id) {
  TabToko.favorit => FavoritModel.instance.jumlah,
  TabToko.keranjang => CartModel.instance.totalItem,
  _ => 0,
};

final Listenable _sumberLencana = Listenable.merge([
  FavoritModel.instance,
  CartModel.instance,
]);

class TokoPage extends StatefulWidget {
  const TokoPage({super.key});

  @override
  State<TokoPage> createState() => _TokoPageState();
}

class _TokoPageState extends State<TokoPage>
    with SingleTickerProviderStateMixin {
  // Animasi pudar + geser kecil setiap pindah tab.
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );

  int _tab = tabToko.value;

  @override
  void initState() {
    super.initState();
    tabToko.addListener(_tabBerubah);
    ProfilService.instance.addListener(_peranBerubah);
    AuthService.instance.addListener(_peranBerubah);
    WidgetsBinding.instance.addPostFrameCallback((_) => _peranBerubah());
  }

  @override
  void dispose() {
    tabToko.removeListener(_tabBerubah);
    ProfilService.instance.removeListener(_peranBerubah);
    AuthService.instance.removeListener(_peranBerubah);
    _anim.dispose();
    super.dispose();
  }

  void _tabBerubah() {
    if (tabToko.value == _tab) return;
    setState(() => _tab = tabToko.value);
    _anim.forward(from: 0);
  }

  /// Peran berubah (masuk/keluar, diatur admin): menu ikut berubah.
  void _peranBerubah() {
    if (!mounted) return;
    final menu = _menuUntukPeran();
    if (!menu.any((m) => m.id == tabToko.value)) {
      tabToko.value = menu.first.id;
    }
    setState(() {});
  }

  /// Posisi tab aktif di menu peran ini.
  int get _posisi {
    final i = _menuUntukPeran().indexWhere((m) => m.id == _tab);
    return i == -1 ? 0 : i;
  }

  void _pilih(int posisi) => tabToko.value = _menuUntukPeran()[posisi].id;

  Widget _halaman(int id) => switch (id) {
    TabToko.beranda => const BerandaPage(),
    TabToko.jelajah => const JelajahPage(),
    TabToko.favorit => const FavoritPage(sebagaiTab: true),
    TabToko.keranjang => const KeranjangPage(),
    TabToko.profil => const ProfilPage(sebagaiTab: true),
    // Panel (folder lib/panel/) hanya untuk penjual/admin.
    _ =>
      ProfilService.instance.adalahAdmin
          ? const PanelAdminPage()
          : const TokoSayaPage(),
  };

  Widget _isi() {
    final kurva = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: kurva,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(kurva),
        // IndexedStack menjaga posisi scroll & isian di tiap tab.
        child: IndexedStack(
          index: _posisi,
          children: [
            for (final m in _menuUntukPeran())
              KeyedSubtree(key: ValueKey('tab-${m.id}'), child: _halaman(m.id)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layar = context.layar;

    if (layar == Layar.hp) {
      return Scaffold(
        body: _isi(),
        bottomNavigationBar: _MenuBawah(
          menu: _menuUntukPeran(),
          terpilih: _posisi,
          onPilih: _pilih,
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _MenuSamping(
            menu: _menuUntukPeran(),
            terpilih: _posisi,
            onPilih: _pilih,
            lebar: layar == Layar.desktop,
          ),
          Expanded(child: _isi()),
        ],
      ),
    );
  }
}

// =====================================================================
//  MENU BAWAH (HP)
// =====================================================================

class _MenuBawah extends StatelessWidget {
  final List<_Menu> menu;
  final int terpilih;
  final ValueChanged<int> onPilih;

  const _MenuBawah({
    required this.menu,
    required this.terpilih,
    required this.onPilih,
  });

  static const double _tinggiBar = 70;
  static const double _bulat = 62;

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    return Container(
      color: w.latar,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 22, 14, 10),
          child: SizedBox(
            height: _tinggiBar,
            child: LayoutBuilder(
              builder: (context, c) {
                final lebarButir = c.maxWidth / menu.length;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Bar marun berbentuk pil
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: w.nav,
                          borderRadius: BorderRadius.circular(36),
                          boxShadow: [
                            BoxShadow(
                              color: WM.marun.withValues(alpha: 0.30),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Lingkaran tab aktif, bergeser halus antar tab
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      left: lebarButir * terpilih + (lebarButir - _bulat) / 2,
                      top: -26,
                      child: _LingkaranAktif(
                        key: ValueKey(terpilih),
                        ikon: menu[terpilih].ikonAktif,
                        ukuran: _bulat,
                      ),
                    ),

                    // Label dan ikon tiap tab
                    ListenableBuilder(
                      listenable: _sumberLencana,
                      builder: (context, _) => Row(
                        children: [
                          for (var i = 0; i < menu.length; i++)
                            Expanded(
                              child: _ButirBawah(
                                menu: menu[i],
                                aktif: i == terpilih,
                                lencana: _lencana(menu[i].id),
                                onTap: () => onPilih(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Lingkaran marun berbingkai krem yang "melompat" saat tab berganti.
class _LingkaranAktif extends StatelessWidget {
  final IconData ikon;
  final double ukuran;

  const _LingkaranAktif({super.key, required this.ikon, required this.ukuran});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          color: w.nav,
          shape: BoxShape.circle,
          border: Border.all(color: w.latar, width: 5),
          boxShadow: [
            BoxShadow(
              color: WM.marun.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: WM.emasMuda.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Icon(ikon, color: WM.emasMuda, size: 25),
        ),
      ),
    );
  }
}

class _ButirBawah extends StatelessWidget {
  final _Menu menu;
  final bool aktif;
  final int lencana;
  final VoidCallback onTap;

  const _ButirBawah({
    required this.menu,
    required this.aktif,
    required this.lencana,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final warna = Colors.white.withValues(alpha: aktif ? 1 : 0.78);

    return Semantics(
      button: true,
      selected: aktif,
      label: menu.label,
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        highlightColor: Colors.transparent,
        splashColor: Colors.white24,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Ikon disembunyikan saat aktif (sudah tampil di lingkaran).
            AnimatedOpacity(
              opacity: aktif ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: Badge(
                isLabelVisible: lencana > 0,
                label: Text('$lencana'),
                child: Icon(menu.ikon, color: warna, size: 24),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: Huruf.isi(
                context,
                11.5,
                warna: warna,
                tebal: aktif ? FontWeight.w800 : FontWeight.w500,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(menu.label, maxLines: 1),
              ),
            ),
            const SizedBox(height: 11),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
//  MENU SAMPING (TABLET & DESKTOP)
// =====================================================================

class _MenuSamping extends StatelessWidget {
  final List<_Menu> menu;
  final int terpilih;
  final ValueChanged<int> onPilih;

  /// true = sidebar lebar (desktop), false = rail ramping (tablet).
  final bool lebar;

  const _MenuSamping({
    required this.menu,
    required this.terpilih,
    required this.onPilih,
    required this.lebar,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: lebar ? 250 : 96,
      decoration: BoxDecoration(
        color: w.kartu,
        border: Border(right: BorderSide(color: w.garis)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: lebar ? 24 : 12),
              child: Image.asset(
                'assets/images/logo_warung_minang.png',
                height: lebar ? 64 : 40,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.storefront, color: w.aksen, size: 36),
              ),
            ),
            if (lebar) ...[
              const SizedBox(height: 6),
              Text(
                'Oleh-oleh dari 6 UMKM pilihan',
                style: Huruf.isi(context, 11.5, warna: w.teksLembut),
              ),
            ],
            const SizedBox(height: 28),
            Expanded(
              child: ListenableBuilder(
                listenable: _sumberLencana,
                builder: (context, _) => ListView(
                  padding: EdgeInsets.symmetric(horizontal: lebar ? 16 : 10),
                  children: [
                    for (var i = 0; i < menu.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _ButirSamping(
                          menu: menu[i],
                          aktif: i == terpilih,
                          lebar: lebar,
                          lencana: _lencana(menu[i].id),
                          onTap: () => onPilih(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (lebar) const _KartuAkun(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ButirSamping extends StatefulWidget {
  final _Menu menu;
  final bool aktif;
  final bool lebar;
  final int lencana;
  final VoidCallback onTap;

  const _ButirSamping({
    required this.menu,
    required this.aktif,
    required this.lebar,
    required this.lencana,
    required this.onTap,
  });

  @override
  State<_ButirSamping> createState() => _ButirSampingState();
}

class _ButirSampingState extends State<_ButirSamping> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final aktif = widget.aktif;
    final warnaIsi = aktif ? Colors.white : w.teks;

    final ikon = Badge(
      isLabelVisible: widget.lencana > 0,
      label: Text('${widget.lencana}'),
      child: Icon(
        aktif ? widget.menu.ikonAktif : widget.menu.ikon,
        color: aktif ? WM.emasMuda : w.teksLembut,
        size: 24,
      ),
    );

    final isi = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.lebar ? 16 : 0,
            vertical: widget.lebar ? 14 : 12,
          ),
          decoration: BoxDecoration(
            color: aktif ? w.nav : (_hover ? w.lembut : Colors.transparent),
            borderRadius: BorderRadius.circular(18),
            boxShadow: aktif
                ? [
                    BoxShadow(
                      color: WM.marun.withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: widget.lebar
              ? Row(
                  children: [
                    ikon,
                    const SizedBox(width: 14),
                    Text(
                      widget.menu.label,
                      style: Huruf.isi(
                        context,
                        14.5,
                        warna: warnaIsi,
                        tebal: aktif ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    ikon,
                    const SizedBox(height: 4),
                    Text(
                      widget.menu.label,
                      style: Huruf.isi(
                        context,
                        10.5,
                        warna: warnaIsi,
                        tebal: aktif ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
    return widget.lebar ? isi : Tooltip(message: widget.menu.label, child: isi);
  }
}

/// Kartu kecil nama akun di bawah sidebar desktop.
class _KartuAkun extends StatelessWidget {
  const _KartuAkun();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final auth = AuthService.instance;
        final nama = auth.sudahLogin ? auth.namaTampil : 'Tamu';
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: w.lembut,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => tabToko.value = TabToko.profil,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: w.aksen,
                      child: Text(
                        nama.isEmpty ? '?' : nama[0].toUpperCase(),
                        style: Huruf.isi(
                          context,
                          14,
                          warna: Colors.white,
                          tebal: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Huruf.isi(
                              context,
                              13.5,
                              tebal: FontWeight.w700,
                            ),
                          ),
                          Text(
                            !auth.sudahLogin
                                ? 'Mode tamu'
                                : ProfilService.instance.adalahAdmin
                                ? 'Admin'
                                : ProfilService.instance.adalahPenjual
                                ? 'Penjual'
                                : 'Sanak Warung Minang',
                            style: Huruf.isi(context, 11, warna: w.teksLembut),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
