import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../widgets/hover_besar.dart';
import 'akun_pages.dart';
import 'login_page.dart';

// =====================================================================
//  HALAMAN PROFIL
//  Sudah login : info akun, ubah profil, alamat tersimpan, ganti kata
//                sandi, tentang aplikasi, keluar.
//  Tamu/belum  : ajakan masuk + tentang aplikasi.
// =====================================================================

// Warna emas (sama dengan palet di main.dart).
const Color _emas = Color(0xFFB8860B);
const Color _emasTerang = Color(0xFFD4AF37);
const Color _emasMuda = Color(0xFFF3E2B3);

class ProfilPage extends StatelessWidget {
  /// true = dipakai sebagai tab di menu bawah (tanpa tombol kembali).
  final bool sebagaiTab;

  const ProfilPage({super.key, this.sebagaiTab = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Di Chrome, bagian luar kolom ini abu-abu supaya terlihat seperti HP.
      backgroundColor: const Color(0xFFE9E2DC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Material(
            color: const Color(0xFFF7F2EE),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                AuthService.instance,
                ProfilService.instance,
              ]),
              builder: (context, _) {
                final auth = AuthService.instance;

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          // Tanpa const supaya ikut berubah saat login/keluar.
                          _HeaderProfil(),
                          if (auth.sudahLogin) ...[
                            _infoAkun(),
                            const _JudulBagian('PENGATURAN AKUN'),
                            _menuAkun(context),
                          ] else
                            _ajakMasuk(context),
                          const _JudulBagian('LAINNYA'),
                          _menuLain(context),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(24, 20, 24, 16),
                            child: Text(
                              'Aplikasi demo, pembayaran dan pengiriman simulasi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Tombol kembali hanya muncul kalau BUKAN tab.
                    if (!sebagaiTab) _barBawah(context),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ----- Ringkasan data akun -----
  Widget _infoAkun() {
    final auth = AuthService.instance;
    final profil = ProfilService.instance;

    Widget baris(IconData ikon, String label, String nilai) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(ikon, size: 20, color: Colors.black45),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ),
            Expanded(
              child: Text(
                nilai,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    return _Kotak(
      child: Column(
        children: [
          baris(Icons.person_outline, 'Nama', auth.namaTampil),
          const Divider(height: 1),
          baris(Icons.mail_outline, 'Email', auth.user?.email ?? '-'),
          const Divider(height: 1),
          baris(
            Icons.phone_outlined,
            'Telepon',
            profil.memuat
                ? 'Memuat...'
                : (profil.telepon.isEmpty ? 'Belum diisi' : profil.telepon),
          ),
        ],
      ),
    );
  }

  // ----- Ajakan masuk (tamu / belum login) -----
  Widget _ajakMasuk(BuildContext context) {
    final tamu = AuthService.instance.tamu;

    return _Kotak(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: _emas, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tamu
                      ? 'Kamu belanja sebagai tamu. Masuk atau daftar supaya '
                            'profil, nomor telepon, dan alamat tersimpan.'
                      : 'Masuk atau daftar untuk menyimpan profil, nomor '
                            'telepon, dan alamatmu.',
                  style: const TextStyle(color: Colors.black54, height: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
            ),
            icon: const Icon(Icons.login, size: 20),
            label: const Text('Masuk atau Daftar'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ],
      ),
    );
  }

  // ----- Menu akun (hanya untuk yang sudah login) -----
  Widget _menuAkun(BuildContext context) {
    final profil = ProfilService.instance;

    return _Kotak(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _MenuTile(
            ikon: Icons.edit_outlined,
            judul: 'Ubah Profil',
            ket: 'Nama dan nomor telepon',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UbahProfilPage()),
            ),
          ),
          const Divider(height: 1, indent: 72),
          _MenuTile(
            ikon: Icons.location_on_outlined,
            judul: 'Alamat Tersimpan',
            ket: profil.memuat
                ? 'Memuat...'
                : (profil.jumlahAlamat == 0
                      ? 'Belum ada alamat'
                      : '${profil.jumlahAlamat} alamat tersimpan'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AlamatSayaPage()),
            ),
          ),
          const Divider(height: 1, indent: 72),
          _MenuTile(
            ikon: Icons.lock_outline,
            judul: 'Ganti Kata Sandi',
            ket: 'Perbarui kata sandi akunmu',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GantiSandiPage()),
            ),
          ),
        ],
      ),
    );
  }

  // ----- Keluar dari akun -----
  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu akan kembali ke beranda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya != true) return;

    await AuthService.instance.keluar();
    if (context.mounted) {
      Navigator.popUntil(context, (r) => r.isFirst);
    }
  }

  // ----- Menu lain -----
  Widget _menuLain(BuildContext context) {
    final auth = AuthService.instance;

    return _Kotak(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _MenuTile(
            ikon: Icons.info_outline,
            judul: 'Tentang Aplikasi',
            ket: 'Versi dan informasi',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Warung Minang',
              applicationVersion: '1.0.0 (demo)',
              children: const [
                SizedBox(height: 8),
                Text(
                  'Warung Minang hadir untuk membawa cita rasa dan kerajinan '
                  'Ranah Minang ke rumahmu, di mana pun kamu berada.\n\n'
                  'Yang bisa kamu temukan di sini:\n'
                  '• Keripik dan kerupuk\n'
                  '• Lauk kemasan\n'
                  '• Kue dan camilan\n'
                  '• Minuman\n'
                  '• Kerajinan\n'
                  '• Hewan ternak\n\n'
                  'Pilih ukuran yang pas, pakai voucher, lacak pesananmu '
                  'lalu bagikan ulasan setelah '
                  'paket sampai.\n\n'
                  'Terima kasih sudah berbelanja di Warung Minang.\n\n'
                  'Versi prototipe untuk tugas kuliah, pembayaran dan '
                  'pengiriman masih simulasi.',
                  style: TextStyle(height: 1.4),
                ),
              ],
            ),
          ),
          if (auth.sudahLogin) ...[
            const Divider(height: 1, indent: 72),
            _MenuTile(
              ikon: Icons.logout,
              judul: 'Keluar',
              ket: auth.user?.email ?? 'Keluar dari akun',
              onTap: () => _konfirmasiKeluar(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barBawah(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: HoverBesar(
          skala: 1.03,
          child: FilledButton.icon(
            onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Kembali ke Beranda'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  HEADER (avatar dengan cincin emas)
// ---------------------------------------------------------------------

class _HeaderProfil extends StatelessWidget {
  _HeaderProfil();

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;
    final auth = AuthService.instance;
    final inisial = auth.namaTampil.isEmpty
        ? '?'
        : auth.namaTampil[0].toUpperCase();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [warna, Color.lerp(warna, Colors.black, 0.3)!],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
          child: Column(
            children: [
              // Cincin emas bergradasi
              Container(
                padding: const EdgeInsets.all(3.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_emasMuda, _emasTerang, _emas],
                  ),
                ),
                child: Container(
                  width: 84,
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.lerp(warna, Colors.black, 0.25),
                  ),
                  child: auth.sudahLogin
                      ? Text(
                          inisial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : const Icon(Icons.person, size: 44, color: Colors.white),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                auth.sudahLogin
                    ? auth.namaTampil
                    : (auth.tamu
                          ? 'Tamu Warung Minang'
                          : 'Pengunjung Warung Minang'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _emasTerang),
                ),
                child: Text(
                  auth.sudahLogin
                      ? (auth.user?.email ?? '')
                      : (auth.tamu
                            ? 'Mode tamu, data tidak disimpan'
                            : 'Belum masuk'),
                  style: const TextStyle(
                    color: _emasMuda,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

// ---------------------------------------------------------------------
//  KOMPONEN KECIL
// ---------------------------------------------------------------------

/// Judul kecil di atas sekelompok menu.
class _JudulBagian extends StatelessWidget {
  final String teks;

  const _JudulBagian(this.teks);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: Colors.black45,
        ),
      ),
    );
  }
}

/// Kotak putih membulat dengan bayangan lembut.
class _Kotak extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Kotak({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Satu baris menu: ikon emas muda, judul, keterangan, panah.
class _MenuTile extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String ket;
  final VoidCallback onTap;

  const _MenuTile({
    required this.ikon,
    required this.judul,
    required this.ket,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _emasMuda,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(ikon, size: 22, color: warna),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ket,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}
