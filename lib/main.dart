import 'dart:ui' show PointerDeviceKind;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'firebase_options.dart';
import 'pages/app_shell.dart';
import 'pages/login_page.dart';
import 'services/auth_service.dart';
import 'services/data_akun.dart';
import 'services/katalog_service.dart';
import 'services/pesan_global.dart';
import 'services/profil_service.dart';
import 'theme/app_theme.dart';

// =====================================================================
//  WARUNG MINANG
//  Platform oleh-oleh dari 6 UMKM pilihan Sumatera Barat.
//
//  Alur:
//    Aplikasi dibuka -> Halaman Masuk (Masuk / Daftar / Lihat-lihat dulu)
//    Tamu mau belanja -> jendela "Masuk dulu, sanak" -> Masuk / Daftar
//  Tema terang/gelap: lib/theme/app_theme.dart
//  Ukuran layar   : lib/theme/responsive.dart
// =====================================================================

Future<void> main() async {
  usePathUrlStrategy(); // alamat web tanpa tanda #
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Tunggu sesi login lama dipulihkan sebelum aplikasi tampil.
  await FirebaseAuth.instance.authStateChanges().first;
  await TemaModel.instance.muat();
  ProfilService.instance;
  KatalogService.instance.mulai(); // produk & UMKM dari Firestore
  pasangDataAkun(); // keranjang, favorit, pesanan mengikuti akun
  runApp(const WarungMinangApp());
}

class WarungMinangApp extends StatelessWidget {
  const WarungMinangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TemaModel.instance,
      builder: (context, _) => MaterialApp(
        title: 'Warung Minang',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: kunciPesan,
        theme: AppTheme.terang,
        darkTheme: AppTheme.gelap,
        themeMode: TemaModel.instance.mode,
        // Daftar yang bisa digeser juga bisa diseret dengan mouse/trackpad.
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        home: const Gerbang(),
      ),
    );
  }
}

/// Halaman paling bawah:
///  - belum masuk & belum pilih tamu -> Halaman Masuk
///  - sudah masuk / "Lihat-lihat dulu" -> Toko
/// Tamu yang mau belanja diminta masuk lewat jendela "Masuk dulu, sanak"
/// (lihat widgets/minta_masuk.dart).
class Gerbang extends StatelessWidget {
  const Gerbang({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final masuk = AuthService.instance.punyaAkses;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: masuk
              ? const TokoPage(key: ValueKey('toko'))
              : const LoginPage(key: ValueKey('masuk')),
        );
      },
    );
  }
}
