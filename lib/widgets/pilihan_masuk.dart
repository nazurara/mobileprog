import 'package:flutter/material.dart';

import '../pages/login_page.dart';
import '../services/auth_service.dart';

// =====================================================================
//  PILIHAN MASUK (muncul saat "Belanja Sekarang" ditekan)
//  Masuk  |  Daftar dengan email  |  Lanjut sebagai tamu
// =====================================================================

enum _Pilihan { masuk, daftar, tamu }

/// Memastikan pengguna sudah punya akses ke toko.
/// Mengembalikan true kalau boleh lanjut (sudah login, atau pilih tamu).
Future<bool> pastikanAkses(BuildContext context) async {
  final auth = AuthService.instance;
  if (auth.punyaAkses) return true;

  final pilihan = await showModalBottomSheet<_Pilihan>(
    context: context,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 480),
    builder: (_) => const _IsiPilihan(),
  );

  if (pilihan == null || !context.mounted) return false;

  if (pilihan == _Pilihan.tamu) {
    auth.lanjutSebagaiTamu();
    return true;
  }

  final berhasil = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => LoginPage(mulaiDaftar: pilihan == _Pilihan.daftar),
    ),
  );
  return berhasil == true;
}

class _IsiPilihan extends StatelessWidget {
  const _IsiPilihan();

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.storefront, size: 40, color: warna),
            const SizedBox(height: 8),
            const Text(
              'Mau belanja bagaimana?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masuk supaya riwayat pesanan dan alamatmu tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _Pilihan.masuk),
              icon: const Icon(Icons.login),
              label: const Text('Masuk'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, _Pilihan.daftar),
              icon: const Icon(Icons.email_outlined),
              label: const Text('Daftar dengan Email'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(context, _Pilihan.tamu),
              child: const Text('Lanjut sebagai Tamu'),
            ),
            const Text(
              'Sebagai tamu kamu tetap bisa belanja, tetapi riwayat '
              'pesanan dan alamat tidak tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }
}