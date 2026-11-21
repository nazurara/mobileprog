import 'package:flutter/material.dart';

import '../data/chat_data.dart';
import '../data/favorit_data.dart';
import '../data/keranjang_data.dart';
import '../data/ulasan_data.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'akun_pages.dart';
import 'app_shell.dart' show TabToko, bukaTab;
import 'lacak_pesanan_page.dart' show TrackingModel;
import 'login_page.dart';
import 'pesan_page.dart' show bukaPesan;
import 'riwayat_pesanan_page.dart';

// =====================================================================
//  PROFIL
//  Kepala bergambar + statistik, pintasan "Pesanan ambo", pilihan tema
//  Terang/Gelap, Pesan sanak, alamat, voucher, keamanan, bantuan, keluar.
//  Tamu: ajakan masuk/daftar.
// =====================================================================

/// Bertambah setiap data profil berubah (lihat Penyegar).
int _versi = 0;

class ProfilPage extends StatelessWidget {
  /// true = dipakai sebagai tab di menu (tanpa tombol kembali).
  final bool sebagaiTab;

  const ProfilPage({super.key, this.sebagaiTab = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AuthService.instance,
          ProfilService.instance,
          PesananModel.instance,
          FavoritModel.instance,
          TrackingModel.instance,
          ChatModel.instance,
          UlasanModel.instance,
          TemaModel.instance,
        ]),
        builder: (context, _) {
          final lebar = !context.diHp;
          final tepi = context.tepi;

          final isi = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _PesananAmbo(),
              const SizedBox(height: 20),
              const _PilihTema(),
              const SizedBox(height: 14),
              const _PintasanPesan(),
              const SizedBox(height: 14),
              const _DaftarMenu(),
              const SizedBox(height: 30),
              Text(
                'Dari ranah, untuk sanak.',
                textAlign: TextAlign.center,
                style: Huruf.judul(context, 17, warna: context.wm.emas),
              ),
              const SizedBox(height: 4),
              Text(
                'Warung Minang • 6 UMKM pilihan Sumatera Barat',
                textAlign: TextAlign.center,
                style: Huruf.isi(context, 11.5, warna: context.wm.teksLembut),
              ),
              const SizedBox(height: 24),
            ],
          );

          return Penyegar(
            versi: ++_versi,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const _Kepala(),
                Transform.translate(
                  offset: const Offset(0, -46),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: tepi),
                    child: BatasLebar(
                      maks: lebar ? 1000 : 600,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _Statistik(),
                          const SizedBox(height: 22),
                          isi,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KEPALA
// ---------------------------------------------------------------------

class _Kepala extends StatelessWidget {
  const _Kepala();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final auth = AuthService.instance;
    final profil = ProfilService.instance;
    final atas = MediaQuery.paddingOf(context).top;
    final login = auth.sudahLogin;

    final lencana = !login
        ? 'Mode tamu'
        : profil.adalahAdmin
        ? 'Admin Warung Minang'
        : profil.adalahPenjual
        ? 'Penjual UMKM'
        : 'Sanak Warung Minang';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: SizedBox(
        height: 270 + atas,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/hero_ranah_minang.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(color: WM.marun),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    WM.marun.withValues(alpha: 0.72),
                    WM.marunTua.withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 66,
              child: BatasLebar(
                maks: 1000,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.tepi),
                  child: MunculPelan(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                login ? auth.namaTampil : 'Halo, sanak!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Huruf.judul(
                                  context,
                                  30,
                                  warna: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                login ? (auth.user?.email ?? '') : 'Masuk supaya pesanan & alamat tersimpan.',
                                style: Huruf.isi(
                                  context,
                                  13,
                                  warna: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  lencana,
                                  style: Huruf.isi(
                                    context,
                                    11.5,
                                    warna: Colors.white,
                                    tebal: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (login)
                          TombolBulat(
                            ikon: Icons.edit_outlined,
                            tooltip: 'Ubah profil',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const UbahProfilPage(),
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            width: 120,
                            child: TombolUtama(
                              teks: 'Masuk',
                              tinggi: 44,
                              sekunder: true,
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginPage(),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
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

class _Statistik extends StatelessWidget {
  const _Statistik();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final w = context.wm;

    Widget kolom(int angka, String label) => Expanded(
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: angka.toDouble()),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, n, _) => Text(
              '${n.round()}',
              style: Huruf.judul(context, 26, warna: w.aksen),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Huruf.isi(context, 12, warna: w.teksLembut)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: w.garis),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          kolom(PesananModel.instance.daftar.length, 'Pesanan'),
          kolom(FavoritModel.instance.jumlah, 'Favorit'),
          kolom(daftarVoucher.length, 'Voucher'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  PESANAN AMBO
// ---------------------------------------------------------------------

class _PesananAmbo extends StatelessWidget {
  const _PesananAmbo();

  void _buka(BuildContext context, int filter) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PesananSayaPage(filterAwal: filter)),
  );

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final w = context.wm;
    final daftar = PesananModel.instance.daftar;
    final t = TrackingModel.instance;
    final u = UlasanModel.instance;

    int hitung(bool Function(Pesanan) syarat) => daftar.where(syarat).length;
    bool dikemas(Pesanan p) => p.status == StatusPesanan.dikemas;

    final belumBayar = hitung(
      (p) => p.status == StatusPesanan.menungguPembayaran,
    );
    final sedangDikemas = hitung((p) => dikemas(p) && t.tahap(p) == 0);
    final dikirim = hitung((p) => dikemas(p) && t.tahap(p) == 1);
    final ulasan = hitung(
      (p) =>
          dikemas(p) &&
          t.tahap(p) == 2 &&
          p.barang.any((b) => u.ulasanDari(p.no, b.produk.id) == null),
    );

    Widget ikon(IconData i, String label, int n, int filter) => Expanded(
      child: Tekan(
        onTap: () => _buka(context, filter),
        child: Column(
          children: [
            Badge(
              isLabelVisible: n > 0,
              label: Text('$n'),
              backgroundColor: w.aksen,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: w.lembut,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(i, color: w.aksen),
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: Huruf.isi(context, 11.5, warna: w.teksLembut)),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Pesanan ambo', style: Huruf.judul(context, 22)),
            ),
            Tekan(
              onTap: () => _buka(context, 0),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  'Lihat semua',
                  style: Huruf.isi(
                    context,
                    13,
                    warna: w.aksen,
                    tebal: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            ikon(
              Icons.account_balance_wallet_outlined,
              'Belum bayar',
              belumBayar,
              1,
            ),
            ikon(Icons.inventory_2_outlined, 'Dikemas', sedangDikemas, 2),
            ikon(Icons.local_shipping_outlined, 'Dikirim', dikirim, 3),
            ikon(Icons.star_outline_rounded, 'Beri ulasan', ulasan, 4),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  TEMA TERANG / GELAP
// ---------------------------------------------------------------------

class _PilihTema extends StatelessWidget {
  const _PilihTema();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final w = context.wm;
    final gelap = TemaModel.instance.gelap;

    Widget tombol(String label, bool aktif, bool nilai) => Expanded(
      child: Tekan(
        onTap: () => TemaModel.instance.atur(nilai),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? w.aksen : w.lembut,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Huruf.isi(
                  context,
                  14,
                  warna: aktif ? Colors.white : w.teksLembut,
                  tebal: FontWeight.w700,
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: aktif
                    ? const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );

    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tampilan aplikasi',
            style: Huruf.isi(context, 15.5, tebal: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              tombol('Terang', !gelap, false),
              const SizedBox(width: 10),
              tombol('Gelap', gelap, true),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Nyaman dilihat, siang maupun malam.',
            style: Huruf.isi(context, 12, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

class _PintasanPesan extends StatelessWidget {
  const _PintasanPesan();

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final w = context.wm;
    final belum = ChatModel.instance.totalBelumDibaca;
    return Kartu(
      warna: w.lembut,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: () => bukaPesan(context),
      child: Row(
        children: [
          Text(
            'Pesan sanak',
            style: Huruf.isi(
              context,
              14.5,
              warna: w.aksen,
              tebal: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Chat dengan penjual',
              style: Huruf.isi(context, 12.5, warna: w.teksLembut),
            ),
          ),
          if (belum > 0)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: w.aksen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$belum',
                style: Huruf.isi(
                  context,
                  11,
                  warna: Colors.white,
                  tebal: FontWeight.w700,
                ),
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: w.aksen),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  MENU
// ---------------------------------------------------------------------

class _DaftarMenu extends StatelessWidget {
  const _DaftarMenu();

  Future<void> _keluar(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Keluar dari akun?', style: Huruf.judul(ctx, 20)),
        content: const Text(
          'Keranjang, favorit, dan pesananmu tetap tersimpan di akun.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    await AuthService.instance.keluar();
    // Gerbang otomatis kembali ke Halaman Masuk.
    if (context.mounted) bukaTab(context, TabToko.beranda);
  }

  void _voucher(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Voucher ambo', style: Huruf.judul(ctx, 22)),
                const SizedBox(height: 4),
                Text(
                  'Dipasang otomatis saat checkout kalau syaratnya terpenuhi.',
                  style: Huruf.isi(ctx, 12.5, warna: w.teksLembut),
                ),
                const SizedBox(height: 14),
                for (final v in daftarVoucher)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Kartu(
                      warna: w.lembut,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            color: w.aksen,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  v.kode,
                                  style: Huruf.isi(
                                    ctx,
                                    14,
                                    warna: w.aksen,
                                    tebal: FontWeight.w800,
                                    jarak: 1,
                                  ),
                                ),
                                Text(
                                  v.judul,
                                  style: Huruf.isi(
                                    ctx,
                                    13,
                                    tebal: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  v.syarat,
                                  style: Huruf.isi(
                                    ctx,
                                    11.5,
                                    warna: w.teksLembut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _bantuan(BuildContext context) {
    const tanya = [
      (
        'Siapa saja penjual di Warung Minang?',
        'Enam UMKM pilihan dari Sumatera Barat: satu untuk tiap kategori (keripik, makanan, minuman, camilan, pakaian, kerajinan). Semua sudah dikurasi.',
      ),
      (
        'Kenapa ongkirnya dihitung per toko?',
        'Tiap UMKM mengirim dari kotanya masing-masing, jadi satu pesanan bisa terdiri dari beberapa kiriman.',
      ),
      (
        'Bagaimana cara bertanya ke penjual?',
        'Buka produknya lalu ketuk "Chat penjual", atau lewat Profil > Pesan sanak.',
      ),
      (
        'Apakah pembayaran dan pengiriman sudah asli?',
        'Belum. Aplikasi ini masih prototipe, jadi pembayaran dan pelacakan masih simulasi.',
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bantuan sanak', style: Huruf.judul(ctx, 22)),
                const SizedBox(height: 8),
                for (final t in tanya)
                  Theme(
                    data: Theme.of(ctx)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(
                        t.$1,
                        style: Huruf.isi(ctx, 14, tebal: FontWeight.w600),
                      ),
                      childrenPadding: const EdgeInsets.only(bottom: 12),
                      children: [
                        Text(
                          t.$2,
                          style: Huruf.isi(
                            ctx,
                            13,
                            warna: w.teksLembut,
                            tinggi: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Penyegar.ikuti(context);
    final login = AuthService.instance.sudahLogin;
    final profil = ProfilService.instance;

    final menu = <Widget>[
      if (login)
        _Menu(
          ikon: Icons.location_on_outlined,
          judul: 'Alamat tersimpan',
          ket: profil.memuat ? '...' : '${profil.jumlahAlamat} alamat',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AlamatSayaPage()),
          ),
        ),
      _Menu(
        ikon: Icons.confirmation_number_outlined,
        judul: 'Voucher ambo',
        ket: '${daftarVoucher.length} tersedia',
        onTap: () => _voucher(context),
      ),
      if (login)
        _Menu(
          ikon: Icons.verified_user_outlined,
          judul: 'Keamanan akun',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const GantiSandiPage()),
          ),
        ),
      _Menu(
        ikon: Icons.help_outline_rounded,
        judul: 'Bantuan sanak',
        onTap: () => _bantuan(context),
      ),
      if (login)
        _Menu(
          ikon: Icons.logout_rounded,
          judul: 'Keluar',
          onTap: () => _keluar(context),
        )
      else
        _Menu(
          ikon: Icons.login_rounded,
          judul: 'Masuk atau daftar',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          ),
        ),
    ];

    return Column(
      children: [
        for (var i = 0; i < menu.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MunculPelan(jeda: i * 40, child: menu[i]),
          ),
      ],
    );
  }
}

class _Menu extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String? ket;
  final VoidCallback onTap;

  const _Menu({
    required this.ikon,
    required this.judul,
    this.ket,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Kartu(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Icon(ikon, color: w.teks, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              judul,
              style: Huruf.isi(context, 14.5, tebal: FontWeight.w500),
            ),
          ),
          if (ket != null)
            Text(ket!, style: Huruf.isi(context, 12, warna: w.teksLembut)),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: w.teksLembut),
        ],
      ),
    );
  }
}
