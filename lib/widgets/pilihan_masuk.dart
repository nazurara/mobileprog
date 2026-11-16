import 'package:flutter/material.dart';

import '../pages/login_page.dart';
import '../services/auth_service.dart';

// =====================================================================
//  PILIHAN MASUK (muncul saat "Belanja Sekarang" ditekan)
//  Masuk  |  Daftar dengan email  |  Lanjut sebagai tamu
// =====================================================================

const Color _marun = Color(0xFF8B1E2D);
const Color _marunTua = Color(0xFF5E1520);
const Color _emas = Color(0xFFB8860B);
const Color _emasMuda = Color(0xFFF3E2B3);

enum _Pilihan { masuk, daftar, tamu }

/// Memastikan pengguna boleh masuk ke toko.
/// - Sudah login atau memilih tamu: mengembalikan true (pemanggil membuka toko).
/// - Memilih masuk/daftar: halaman login sendiri yang membuka katalog setelah
///   berhasil, jadi fungsi ini mengembalikan false.
Future<bool> pastikanAkses(BuildContext context) async {
  final auth = AuthService.instance;
  if (auth.punyaAkses) return true;

  final pilihan = await showModalBottomSheet<_Pilihan>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: const BoxConstraints(maxWidth: 480),
    builder: (_) => const _IsiPilihan(),
  );

  if (pilihan == null || !context.mounted) return false;

  if (pilihan == _Pilihan.tamu) {
    auth.lanjutSebagaiTamu();
    return true;
  }

  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => LoginPage(mulaiDaftar: pilihan == _Pilihan.daftar),
    ),
  );
  return false;
}

class _IsiPilihan extends StatelessWidget {
  const _IsiPilihan();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _emasMuda,
                  border: Border.all(color: _emas, width: 1.5),
                ),
                child: const Icon(Icons.storefront, size: 30, color: _marun),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Selamat datang di Warung Minang',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _marunTua,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masuk atau daftar agar riwayat pesanan dan alamatmu tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.4),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _Pilihan.masuk),
              icon: const Icon(Icons.login, size: 20),
              label: const Text('Masuk'),
              style: FilledButton.styleFrom(
                backgroundColor: _marun,
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, _Pilihan.daftar),
              icon: const Icon(Icons.mail_outline, size: 20),
              label: const Text('Daftar dengan Email'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: _marun,
                side: BorderSide(color: _emas.withValues(alpha: 0.7)),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: TextStyle(color: Colors.black45, fontSize: 12.5),
                  ),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _Pilihan.tamu),
              icon: const Icon(Icons.shopping_bag_outlined, size: 20),
              label: const Text('Lanjut sebagai Tamu'),
              style: FilledButton.styleFrom(
                backgroundColor: _emasMuda,
                foregroundColor: _marunTua,
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _emasMuda.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: _emas),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sebagai tamu kamu tetap bisa belanja, tetapi riwayat '
                      'pesanan dan alamat tidak tersimpan.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}