import 'package:flutter/material.dart';

import '../pages/login_page.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'tekan.dart';

// =====================================================================
//  MINTA MASUK
//  Tamu boleh melihat-lihat. Begitu mau belanja (keranjang, checkout,
//  favorit, chat penjual), muncul jendela ajakan masuk/daftar.
//
//  Cara pakai:
//    if (!await pastikanMasuk(context, alasan: 'menambah ke keranjang')) {
//      return;
//    }
//    ...lanjutkan aksi...
// =====================================================================

/// true kalau sudah masuk (atau berhasil masuk lewat jendela ini).
Future<bool> pastikanMasuk(
  BuildContext context, {
  required String alasan,
}) async {
  if (AuthService.instance.sudahLogin) return true;

  final pilihan = await showModalBottomSheet<bool>(
    context: context,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (ctx) => _JendelaMasuk(alasan: alasan),
  );
  if (pilihan == null || !context.mounted) return false;

  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => LoginPage(mulaiDaftar: pilihan)));
  return AuthService.instance.sudahLogin;
}

class _JendelaMasuk extends StatelessWidget {
  final String alasan;
  const _JendelaMasuk({required this.alasan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              builder: (_, s, c) => Transform.scale(scale: s, child: c),
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: w.lembut,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 38,
                  color: w.aksen,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Masuk dulu, sanak', style: Huruf.judul(context, 24)),
            const SizedBox(height: 8),
            Text(
              'Untuk $alasan, sanak perlu masuk ke akun. Keranjang, favorit, '
              'dan pesananmu akan tersimpan dengan aman.',
              textAlign: TextAlign.center,
              style: Huruf.isi(context, 13.5, warna: w.teksLembut, tinggi: 1.5),
            ),
            const SizedBox(height: 22),
            TombolUtama(
              teks: 'Masuk',
              onPressed: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 10),
            TombolUtama(
              teks: 'Daftar akun baru',
              sekunder: true,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Nanti saja, lihat-lihat dulu',
                style: Huruf.isi(
                  context,
                  13,
                  warna: w.teksLembut,
                  tebal: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak ajakan masuk untuk halaman yang butuh akun (Keranjang, Favorit).
class AjakanMasuk extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String teks;

  const AjakanMasuk({
    super.key,
    required this.ikon,
    required this.judul,
    required this.teks,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: w.lembut,
                  shape: BoxShape.circle,
                ),
                child: Icon(ikon, size: 44, color: w.aksen),
              ),
              const SizedBox(height: 18),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: Huruf.judul(context, 22),
              ),
              const SizedBox(height: 6),
              Text(
                teks,
                textAlign: TextAlign.center,
                style: Huruf.isi(
                  context,
                  13.5,
                  warna: w.teksLembut,
                  tinggi: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              TombolUtama(
                teks: 'Masuk',
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const LoginPage())),
              ),
              const SizedBox(height: 10),
              TombolUtama(
                teks: 'Daftar akun baru',
                sekunder: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(mulaiDaftar: true),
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
