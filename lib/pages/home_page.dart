import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/product.dart';
import '../widgets/hover_besar.dart';
import '../widgets/tombol_favorit.dart';
import '../widgets/ulasan_widgets.dart';

import '../services/auth_service.dart';
import 'login_page.dart';

import 'detail_page.dart';
import 'keranjang_page.dart';
import 'riwayat_pesanan_page.dart';

const Set<int> _idTerlaris = {1, 4, 9};

// Palet warna LapakKu yang kaya dan elegan
const Color _warnaMarun = Color(0xFF8B1E2D);
const Color _warnaMarunTua = Color(0xFF5E1520);
const Color _warnaEmas = Color(0xFFB8860B);
const Color _warnaEmasTerang = Color(0xFFD4AF37);
const Color _warnaEmasMuda = Color(0xFFF3E2B3);
const Color _warnaKrem = Color(0xFFFAF6F0);
const Color _warnaKremGelap = Color(0xFFF0E6D8);

// =====================================================================
//  BAR ATAS (dipakai halaman Beranda dan halaman Katalog)
// =====================================================================

PreferredSizeWidget _barAtas({required List<Widget> isi, double sisi = 28}) {
  return PreferredSize(
    preferredSize: const Size.fromHeight(75),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: _warnaMarun.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: sisi),
              child: Row(children: isi),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LogoLapakku extends StatelessWidget {
  const _LogoLapakku();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _warnaEmasMuda,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.storefront, color: _warnaMarun, size: 24),
        ),
        const SizedBox(width: 12),
        const Text(
          'WARUNG MINANG',
          style: TextStyle(
            color: _warnaMarun,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }
}

class _TombolRiwayat extends StatelessWidget {
  const _TombolRiwayat();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PesananModel.instance,
      builder: (context, _) {
        final jml = PesananModel.instance.daftar.length;
        return IconButton(
          tooltip: 'Riwayat Pesanan',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PesananSayaPage()),
          ),
          icon: Badge(
            isLabelVisible: jml > 0,
            label: Text('$jml'),
            child: const Icon(Icons.receipt_long_outlined, color: _warnaMarun),
          ),
        );
      },
    );
  }
}

// =====================================================================
//  HALAMAN BERANDA (landing): hero, About Us, Location. Tanpa menu bawah.
// =====================================================================

class HomePage extends StatefulWidget {
  /// Dipanggil saat "Belanja Sekarang" atau menu "Products" ditekan.
  final void Function(BuildContext context) onBukaToko;

  const HomePage({super.key, required this.onBukaToko});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _mainScroll = ScrollController();

  final GlobalKey _keyHome = GlobalKey();
  final GlobalKey _keyAbout = GlobalKey();
  final GlobalKey _keyLocation = GlobalKey();

  @override
  void dispose() {
    _mainScroll.dispose();
    super.dispose();
  }

  void _scrollToSection(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final lebarLayar = MediaQuery.of(context).size.width;
    final isDesktop = lebarLayar >= 900;

    return Scaffold(
      backgroundColor: _warnaKrem,
      appBar: _barAtas(
        isi: [
          const _LogoLapakku(),
          const Spacer(),
          if (isDesktop) ...[
            _NavLink(label: 'Home', onTap: () => _scrollToSection(_keyHome)),
            _NavLink(
              label: 'About Us',
              onTap: () => _scrollToSection(_keyAbout),
            ),
            _NavLink(
              label: 'Location',
              onTap: () => _scrollToSection(_keyLocation),
            ),
            const Spacer(),
          ],
          ListenableBuilder(
            listenable: AuthService.instance,
            builder: (context, _) {
              final auth = AuthService.instance;
              if (auth.sudahLogin) {
                return PopupMenuButton<String>(
                  tooltip: 'Akun',
                  onSelected: (_) => auth.keluar(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'keluar',
                      child: Text('Keluar (${auth.user?.email ?? ''})'),
                    ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.person, size: 18),
                    label: Text(auth.namaTampil),
                  ),
                );
              }
              return HoverBesar(
                child: FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _warnaMarun,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Login'),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _mainScroll,
        child: Column(
          children: [
            // 1. HOME SECTION
            Container(
              key: _keyHome,
              constraints: BoxConstraints(
                minHeight: isDesktop
                    ? MediaQuery.of(context).size.height - 75
                    : 600,
              ),
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_warnaKrem, Colors.white],
                ),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: 32,
                vertical: isDesktop ? 60 : 40,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _HeroTeks(
                                onBelanja: () => widget.onBukaToko(context),
                              ),
                            ),
                            const SizedBox(width: 48),
                            const Expanded(flex: 5, child: _HeroGambar()),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _HeroTeks(
                              onBelanja: () => widget.onBukaToko(context),
                              rataTengah: true,
                            ),
                            const SizedBox(height: 36),
                            const _HeroGambar(),
                          ],
                        ),
                ),
              ),
            ),

            // 2. ABOUT US SECTION
            Container(
              key: _keyAbout,
              constraints: BoxConstraints(
                minHeight: isDesktop ? MediaQuery.of(context).size.height : 700,
              ),
              width: double.infinity,
              color: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: 32,
                vertical: isDesktop ? 60 : 40,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: isDesktop
                      ? const Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: _AboutGambar()),
                            SizedBox(width: 56),
                            Expanded(flex: 6, child: _AboutTeks()),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _AboutGambar(),
                            SizedBox(height: 36),
                            _AboutTeks(),
                          ],
                        ),
                ),
              ),
            ),

            // 3. STORE LOCATION SECTION
            Container(
              key: _keyLocation,
              constraints: BoxConstraints(
                minHeight: isDesktop ? MediaQuery.of(context).size.height : 700,
              ),
              width: double.infinity,
              color: _warnaKrem,
              padding: EdgeInsets.symmetric(
                horizontal: 24,
                vertical: isDesktop ? 60 : 40,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1050),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _warnaEmasMuda,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'KUNJUNGI KAMI',
                          style: TextStyle(
                            color: _warnaMarun,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text.rich(
                        TextSpan(
                          children: const [
                            TextSpan(
                              text: 'Store ',
                              style: TextStyle(color: _warnaMarunTua),
                            ),
                            TextSpan(
                              text: 'Location',
                              style: TextStyle(color: _warnaMarun),
                            ),
                          ],
                        ),
                        style: tema.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 34,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_on, color: _warnaMarun, size: 22),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Kampung Jua Nan XX, Lubuk Begalung, Kota Padang, Sumatera Barat',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const _PetaTokoCard(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
//  HALAMAN KATALOG (dibuka dari "Belanja Sekarang").
//  Dipakai sebagai tab pertama di area toko (lihat TokoPage di main.dart).
// =====================================================================

class KatalogPage extends StatefulWidget {
  const KatalogPage({super.key});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  final ScrollController _scrollTerlaris = ScrollController();

  String _kataKunci = '';
  String _kategoriDipilih = 'Semua';
  double _progress = 0;
  bool _bisaGeser = false;

  @override
  void initState() {
    super.initState();
    _scrollTerlaris.addListener(_updateProgress);
  }

  @override
  void dispose() {
    _scrollTerlaris.dispose();
    super.dispose();
  }

  void _updateProgress() {
    if (!_scrollTerlaris.hasClients) return;
    final pos = _scrollTerlaris.position;
    final total = pos.maxScrollExtent + pos.viewportDimension;
    final nilai = total <= 0
        ? 1.0
        : (pos.pixels + pos.viewportDimension) / total;
    final bersih = nilai.clamp(0.0, 1.0);
    final bisa = pos.maxScrollExtent > 0;
    if ((bersih - _progress).abs() > 0.001 || bisa != _bisaGeser) {
      setState(() {
        _progress = bersih;
        _bisaGeser = bisa;
      });
    }
  }

  List<Product> get _produkTerlaris =>
      _produkTampil.where((p) => _idTerlaris.contains(p.id)).toList();

  List<Product> get _produkTampil {
    return daftarProduk.where((p) {
      final cocokKategori =
          _kategoriDipilih == 'Semua' || p.kategori == _kategoriDipilih;
      final cocokCari = p.nama.toLowerCase().contains(_kataKunci.toLowerCase());
      return cocokKategori && cocokCari;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final terlaris = _produkTerlaris;
    final produk = _produkTampil;
    final tema = Theme.of(context);
    final lebarLayar = MediaQuery.of(context).size.width;

    final jumlah = terlaris.length;
    final lebarIsi = jumlah == 0 ? 0.0 : jumlah * 260.0 + (jumlah - 1) * 16.0;
    final sisiKartu = ((lebarLayar - lebarIsi) / 2)
        .clamp(24.0, double.infinity)
        .toDouble();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateProgress();
    });

    return Scaffold(
      backgroundColor: _warnaKrem,
      appBar: _barAtas(
        sisi: 12,
        isi: [
          IconButton(
            tooltip: 'Kembali ke Beranda',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back, color: _warnaMarun),
          ),
          const SizedBox(width: 4),
          const _LogoLapakku(),
          const Spacer(),
          const _TombolRiwayat(),
          const SizedBox(width: 4),
          const ThemeKeranjangNavbar(),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          color: _warnaKrem,
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _warnaMarun,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'RANCAK BANA',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Oleh-Oleh Khas Minang',
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: _warnaMarun,
                  fontSize: 34,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pilihan buah tangan autentik terbaik langsung dari Ranah Minang',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyLarge?.copyWith(
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 32),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: TextField(
                  onChanged: (nilai) => setState(() => _kataKunci = nilai),
                  decoration: InputDecoration(
                    hintText: 'Cari keripik sanjai, rendang, songket...',
                    prefixIcon: const Icon(Icons.search, color: _warnaMarun),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: _warnaEmasMuda),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: _warnaEmasMuda),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kategori in daftarKategori)
                    ChoiceChip(
                      label: Text(kategori),
                      selected: _kategoriDipilih == kategori,
                      selectedColor: _warnaEmasMuda,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: _kategoriDipilih == kategori
                            ? _warnaMarun
                            : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) =>
                          setState(() => _kategoriDipilih = kategori),
                    ),
                ],
              ),
              const SizedBox(height: 40),
              if (terlaris.isNotEmpty) ...[
                _JudulBagian(
                  ikon: Icons.star_rounded,
                  teks: 'Produk Terlaris Pilihan',
                  keterangan: _bisaGeser
                      ? 'Geser ke samping untuk melihat lainnya'
                      : null,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 470,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                        PointerDeviceKind.trackpad,
                      },
                    ),
                    child: ListView.separated(
                      controller: _scrollTerlaris,
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: sisiKartu),
                      itemCount: terlaris.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 20),
                      itemBuilder: (context, i) =>
                          _KartuProduk(produk: terlaris[i], lebar: 260),
                    ),
                  ),
                ),
                if (_bisaGeser) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 8,
                          color: _warnaEmas,
                          backgroundColor: _warnaKremGelap,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 48),
              ],
              const _JudulBagian(
                ikon: Icons.storefront_outlined,
                teks: 'Semua Produk Warung Minang',
              ),
              const SizedBox(height: 20),
              if (produk.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Text('Produk tidak ditemukan'),
                )
              else
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 300,
                            mainAxisExtent: 470,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 16,
                          ),
                      itemCount: produk.length,
                      itemBuilder: (context, i) =>
                          _KartuProduk(produk: produk[i]),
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

// =====================================================================
//  KOMPONEN
// =====================================================================

class _NavLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _NavLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

class ThemeKeranjangNavbar extends StatelessWidget {
  const ThemeKeranjangNavbar({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartModel.instance,
      builder: (context, _) {
        final jumlah = CartModel.instance.totalItem;
        return IconButton(
          tooltip: 'Keranjang',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const KeranjangPage()),
          ),
          icon: Badge(
            isLabelVisible: jumlah > 0,
            label: Text('$jumlah'),
            child: const Icon(Icons.shopping_cart_outlined, color: _warnaMarun),
          ),
        );
      },
    );
  }
}

class _HeroTeks extends StatelessWidget {
  final VoidCallback onBelanja;
  final bool rataTengah;

  const _HeroTeks({required this.onBelanja, this.rataTengah = false});

  @override
  Widget build(BuildContext context) {
    final align = rataTengah
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = rataTengah ? TextAlign.center : TextAlign.left;

    return Column(
      crossAxisAlignment: align,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: _warnaEmasMuda,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            '🌟 OLEH-OLEH KHAS MINANG TERBAIK',
            style: TextStyle(
              color: _warnaMarun,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            children: const [
              TextSpan(
                text: 'Cita Rasa Asli\n',
                style: TextStyle(color: _warnaMarunTua),
              ),
              TextSpan(
                text: 'Ranah Minang',
                style: TextStyle(color: _warnaMarun),
              ),
            ],
          ),
          textAlign: textAlign,
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Hadirkan kehangatan kampung halaman lewat oleh-oleh khas Sumatera Barat pilihan terbaik, mulai dari Keripik Sanjai pedas manis, Rendang daging lezat, hingga Songket tenun berbenang emas.',
          textAlign: textAlign,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black87,
            height: 1.65,
          ),
        ),
        const SizedBox(height: 36),
        HoverBesar(
          skala: 1.04,
          child: FilledButton.icon(
            onPressed: onBelanja,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: const Text(
              'Belanja Sekarang',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _warnaMarun,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroGambar extends StatelessWidget {
  const _HeroGambar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 380,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _warnaEmasMuda, width: 3),
        boxShadow: [
          BoxShadow(
            color: _warnaMarun.withValues(alpha: 0.18),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Image.asset(
          'assets/images/rumahgadang.jpeg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: _warnaEmasMuda,
            child: const Center(
              child: Icon(Icons.storefront, size: 90, color: _warnaMarun),
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutGambar extends StatelessWidget {
  const _AboutGambar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _warnaEmasMuda, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Image.asset(
          'assets/images/AboutUs.jpeg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: _warnaEmasMuda,
            child: const Center(
              child: Icon(Icons.auto_awesome, size: 90, color: _warnaMarun),
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutTeks extends StatelessWidget {
  const _AboutTeks();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: _warnaEmasMuda,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'TENTANG KAMI',
            style: TextStyle(
              color: _warnaMarun,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Mengenal Lebih Dekat Warung Minang',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: _warnaMarun,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Warung Minang adalah platform pusat oleh-oleh dan kerajinan tradisional khas Minangkabau yang berpusat di Kota Padang, Sumatera Barat. Kami berkomitmen untuk menjembatani cita rasa kampung halaman bagi para perantau dan wisatawan.',
          style: TextStyle(fontSize: 16, color: Colors.black87, height: 1.7),
        ),
        const SizedBox(height: 14),
        const Text(
          'Seluruh produk dikurasi langsung dari UMKM lokal terbaik, dibuat dengan bahan-bahan rempah pilihan berkualitas tinggi, serta dikemas secara higienis agar aman dikirim ke seluruh penjuru nusantara.',
          style: TextStyle(fontSize: 16, color: Colors.black87, height: 1.7),
        ),
        const SizedBox(height: 28),
        Row(
          children: const [
            Expanded(
              child: _KotakKeunggulan(
                ikon: Icons.verified,
                judul: '100% Autentik Minang',
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _KotakKeunggulan(
                ikon: Icons.local_shipping,
                judul: 'Pengiriman Aman Cepat',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KotakKeunggulan extends StatelessWidget {
  final IconData ikon;
  final String judul;

  const _KotakKeunggulan({required this.ikon, required this.judul});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: _warnaKrem,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _warnaEmasMuda, width: 1.5),
      ),
      child: Column(
        children: [
          Icon(ikon, color: _warnaMarun, size: 30),
          const SizedBox(height: 10),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: _warnaMarunTua,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetaTokoCard extends StatelessWidget {
  const _PetaTokoCard();

  // Menggunakan Navigator/Snackbar tanpa perlu package url_launcher eksternal
  void _bukaGoogleMaps(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Navigasi ke Google Maps'),
        content: const Text('Buka tautan Google Maps lokasi toko di browser?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _warnaMarun),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Membuka: https://maps.app.goo.gl/nyxX1D79WezEzKiR8',
                  ),
                ),
              );
            },
            child: const Text('Buka'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 420,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEFE8E1),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _warnaEmasTerang, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: _warnaMarun.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _PetaGridPainter())),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: const Column(
                  children: [
                    Text(
                      'Toko Pusat Warung Minang, Padang',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _warnaMarunTua,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Buka Setiap Hari: 08.00 - 21.00 WIB',
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Icon(
                Icons.location_on_rounded,
                size: 60,
                color: _warnaMarun,
              ),
            ],
          ),
          Positioned(
            bottom: 24,
            right: 24,
            child: HoverBesar(
              child: FilledButton.icon(
                onPressed: () => _bukaGoogleMaps(context),
                icon: const Icon(Icons.directions, size: 18),
                label: const Text('Buka Petunjuk Arah'),
                style: FilledButton.styleFrom(
                  backgroundColor: _warnaMarun,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PetaGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintJalan = Paint()
      ..color = Colors.white
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke;

    final paintKecil = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height * 0.3),
      Offset(size.width, size.height * 0.5),
      paintJalan,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, 0),
      Offset(size.width * 0.6, size.height),
      paintJalan,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.7),
      Offset(size.width, size.height * 0.65),
      paintKecil,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _JudulBagian extends StatelessWidget {
  final IconData ikon;
  final String teks;
  final String? keterangan;

  const _JudulBagian({required this.ikon, required this.teks, this.keterangan});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, color: _warnaEmas, size: 24),
              const SizedBox(width: 8),
              Text(
                teks,
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: _warnaMarunTua,
                ),
              ),
            ],
          ),
          if (keterangan != null) ...[
            const SizedBox(height: 6),
            Text(
              keterangan!,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(color: Colors.black54),
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuProduk extends StatelessWidget {
  final Product produk;
  final double? lebar;

  const _KartuProduk({required this.produk, this.lebar});

  void _bukaDetail(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailPage(produk: produk)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return SizedBox(
      width: lebar,
      child: Card(
        elevation: 3,
        shadowColor: _warnaMarun.withValues(alpha: 0.1),
        margin: const EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 170,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GambarProduk(produk: produk),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: TombolFavorit(produkId: produk.id),
                      ),
                      if (_idTerlaris.contains(produk.id))
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _warnaMarun,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Terlaris',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    produk.nama,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                produk.kategori,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              RingkasUlasan(produkId: produk.id),
              const SizedBox(height: 8),
              Text(
                produk.hargaRupiah,
                textAlign: TextAlign.center,
                style: tema.textTheme.titleLarge?.copyWith(
                  color: _warnaMarun,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              HoverBesar(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _warnaMarun,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add_shopping_cart, size: 18),
                  label: const Text('Tambah ke keranjang'),
                  onPressed: () => tambahKeKeranjang(context, produk),
                ),
              ),
              const SizedBox(height: 8),
              HoverBesar(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    side: const BorderSide(color: _warnaEmas),
                  ),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('Detail Produk'),
                  onPressed: () => _bukaDetail(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GambarProduk extends StatelessWidget {
  final Product produk;

  const GambarProduk({super.key, required this.produk});

  @override
  Widget build(BuildContext context) {
    if (produk.gambar.isNotEmpty) {
      return Image.asset(
        produk.gambar,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      color: _warnaEmasMuda,
      child: Icon(produk.ikon, size: 56, color: _warnaMarun),
    );
  }
}
