import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
//  TEMA WARUNG MINANG (terang & gelap)
//  Semua warna, huruf, dan gaya dasar komponen ada di sini.
//
//  Cara pakai di halaman:
//    final w = context.wm;            // warna yang ikut mode terang/gelap
//    Text('Halo', style: Huruf.judul(context, 28));
// =====================================================================

/// Warna dasar (tetap, tidak ikut mode).
class WM {
  WM._();
  static const marun = Color(0xFF771E36);
  static const marunTua = Color(0xFF5A1528);
  static const marunMuda = Color(0xFFB0496A); // dipakai di mode gelap
  static const emas = Color(0xFFA7782C);
  static const emasMuda = Color(0xFFF1D9A6);
  static const krem = Color(0xFFFAF7F2);
  static const kremTua = Color(0xFFEFE5DA);
  static const pasir = Color(0xFFE6D8C8);
  static const hijau = Color(0xFF4F6B3A);
  static const hijauMuda = Color(0xFFE5EEDD);
  static const teks = Color(0xFF2A1A1E);
  static const teksLembut = Color(0xFF7A6B6E);

  static const gelapLatar = Color(0xFF1C1316);
  static const gelapKartu = Color(0xFF2A1E22);
  static const gelapKartu2 = Color(0xFF35262B);
  static const gelapGaris = Color(0xFF45333A);
}

/// Warna yang berubah sesuai mode terang/gelap.
@immutable
class WarnaTema extends ThemeExtension<WarnaTema> {
  final Color latar; // latar halaman
  final Color kartu; // kartu putih
  final Color lembut; // chip, kotak kategori, kolom sekunder
  final Color garis; // garis tepi tipis
  final Color teks;
  final Color teksLembut;
  final Color aksen; // marun (lebih terang di mode gelap)
  final Color emas;
  final Color hijau;
  final Color hijauLatar;
  final Color nav; // latar menu bawah

  const WarnaTema({
    required this.latar,
    required this.kartu,
    required this.lembut,
    required this.garis,
    required this.teks,
    required this.teksLembut,
    required this.aksen,
    required this.emas,
    required this.hijau,
    required this.hijauLatar,
    required this.nav,
  });

  static const terang = WarnaTema(
    latar: WM.krem,
    kartu: Colors.white,
    lembut: WM.kremTua,
    garis: Color(0xFFEDE3D8),
    teks: WM.teks,
    teksLembut: WM.teksLembut,
    aksen: WM.marun,
    emas: WM.emas,
    hijau: WM.hijau,
    hijauLatar: WM.hijauMuda,
    nav: WM.marun,
  );

  static const gelap = WarnaTema(
    latar: WM.gelapLatar,
    kartu: WM.gelapKartu,
    lembut: WM.gelapKartu2,
    garis: WM.gelapGaris,
    teks: Color(0xFFF5ECEE),
    teksLembut: Color(0xFFB9A8AD),
    aksen: WM.marunMuda,
    emas: Color(0xFFD9A955),
    hijau: Color(0xFF9DBB86),
    hijauLatar: Color(0xFF2B3326),
    nav: Color(0xFF8E2D49),
  );

  @override
  WarnaTema copyWith() => this;

  @override
  WarnaTema lerp(ThemeExtension<WarnaTema>? other, double t) {
    if (other is! WarnaTema) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return WarnaTema(
      latar: c(latar, other.latar),
      kartu: c(kartu, other.kartu),
      lembut: c(lembut, other.lembut),
      garis: c(garis, other.garis),
      teks: c(teks, other.teks),
      teksLembut: c(teksLembut, other.teksLembut),
      aksen: c(aksen, other.aksen),
      emas: c(emas, other.emas),
      hijau: c(hijau, other.hijau),
      hijauLatar: c(hijauLatar, other.hijauLatar),
      nav: c(nav, other.nav),
    );
  }
}

extension WarnaTemaX on BuildContext {
  /// Warna tema aktif: context.wm.latar, context.wm.aksen, dst.
  WarnaTema get wm => Theme.of(this).extension<WarnaTema>() ?? WarnaTema.terang;
  bool get modeGelap => Theme.of(this).brightness == Brightness.dark;
}

/// Nama keluarga huruf (file-nya di assets/fonts, terdaftar di pubspec.yaml).
/// Huruf disimpan di dalam aplikasi, jadi tidak perlu internet.
const String hurufJudul = 'Lora';
const String hurufIsi = 'Inter';

/// Gaya huruf: judul serif (Lora), isi sans (Inter).
class Huruf {
  Huruf._();

  static TextStyle judul(
    BuildContext context,
    double ukuran, {
    Color? warna,
    FontWeight tebal = FontWeight.w700,
  }) => TextStyle(
    fontFamily: hurufJudul,
    fontSize: ukuran,
    fontWeight: tebal,
    height: 1.2,
    color: warna ?? context.wm.teks,
  );

  static TextStyle isi(
    BuildContext context,
    double ukuran, {
    Color? warna,
    FontWeight tebal = FontWeight.w400,
    double? tinggi,
    double? jarak,
  }) => TextStyle(
    fontFamily: hurufIsi,
    fontSize: ukuran,
    fontWeight: tebal,
    height: tinggi,
    letterSpacing: jarak,
    color: warna ?? context.wm.teks,
  );

  /// Label kecil huruf kapital berwarna emas, mis. "KERIPIK • BUKITTINGGI".
  static TextStyle label(BuildContext context, {double ukuran = 10.5}) =>
      TextStyle(
        fontFamily: hurufIsi,
        fontSize: ukuran,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: context.wm.emas,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData _buat(Brightness b) {
    final gelap = b == Brightness.dark;
    final w = gelap ? WarnaTema.gelap : WarnaTema.terang;

    final skema = ColorScheme.fromSeed(seedColor: WM.marun, brightness: b)
        .copyWith(
          primary: w.aksen,
          onPrimary: Colors.white,
          secondary: w.emas,
          tertiary: WM.emasMuda,
          surface: w.kartu,
          onSurface: w.teks,
          // halaman lama memakai inversePrimary untuk AppBar
          inversePrimary: WM.marun,
          primaryContainer: gelap ? WM.gelapKartu2 : WM.kremTua,
          onPrimaryContainer: gelap ? Colors.white : WM.marunTua,
          surfaceContainerLow: w.kartu,
          outlineVariant: w.garis,
        );

    final dasar = ThemeData(
      brightness: b,
      useMaterial3: true,
      fontFamily: hurufIsi,
    );
    final teks = dasar.textTheme.apply(bodyColor: w.teks, displayColor: w.teks);

    OutlineInputBorder garis(Color c, [double tebal = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: tebal),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      fontFamily: hurufIsi,
      colorScheme: skema,
      scaffoldBackgroundColor: w.latar,
      canvasColor: w.latar,
      textTheme: teks.copyWith(
        headlineLarge: TextStyle(
          fontFamily: hurufJudul,
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: w.teks,
        ),
        headlineMedium: TextStyle(
          fontFamily: hurufJudul,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: w.teks,
        ),
        headlineSmall: TextStyle(
          fontFamily: hurufJudul,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: w.teks,
        ),
      ),
      extensions: [w],
      appBarTheme: AppBarTheme(
        backgroundColor: WM.marun,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 2,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: hurufJudul,
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: w.aksen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: TextStyle(
            fontFamily: hurufIsi,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: w.aksen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: w.garis, width: 1.2),
          textStyle: TextStyle(
            fontFamily: hurufIsi,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: w.aksen,
          textStyle: TextStyle(
            fontFamily: hurufIsi,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: w.kartu,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: w.garis),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: w.lembut,
        selectedColor: w.aksen,
        checkmarkColor: Colors.white,
        shape: const StadiumBorder(),
        side: BorderSide.none,
        labelStyle: TextStyle(
          fontFamily: hurufIsi,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: w.teks,
        ),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: WM.emas,
        textColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: w.kartu,
        hintStyle: TextStyle(
          fontFamily: hurufIsi,
          color: w.teksLembut,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: garis(w.garis),
        enabledBorder: garis(w.garis),
        focusedBorder: garis(w.aksen, 1.6),
        errorBorder: garis(Colors.red.shade400),
        focusedErrorBorder: garis(Colors.red.shade400, 1.6),
      ),
      dividerTheme: DividerThemeData(color: w.garis, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: w.aksen,
        linearTrackColor: w.lembut,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: w.latar,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: w.latar,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF3A1A22),
        contentTextStyle: TextStyle(fontFamily: hurufIsi, color: Colors.white),
        actionTextColor: WM.emasMuda,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  static final ThemeData terang = _buat(Brightness.light);
  static final ThemeData gelap = _buat(Brightness.dark);
}

// =====================================================================
//  PILIHAN TEMA (Terang / Gelap), tersimpan di perangkat.
// =====================================================================

class TemaModel extends ChangeNotifier {
  TemaModel._();
  static final TemaModel instance = TemaModel._();

  static const _kunci = 'tema_gelap';
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get gelap => _mode == ThemeMode.dark;

  /// Dipanggil sekali di main() sebelum runApp.
  Future<void> muat() async {
    try {
      final p = await SharedPreferences.getInstance();
      _mode = (p.getBool(_kunci) ?? false) ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      _mode = ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> atur(bool gelap) async {
    _mode = gelap ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kunci, gelap);
    } catch (_) {
      // gagal menyimpan tidak mengganggu tampilan
    }
  }
}

// =====================================================================
//  WARNA UNTUK HALAMAN LAMA (tanpa context)
//  Ikut pilihan Terang/Gelap di TemaModel.
// =====================================================================
WarnaTema get _aktif =>
    TemaModel.instance.gelap ? WarnaTema.gelap : WarnaTema.terang;
Color get latarHalaman => _aktif.latar;
Color get latarKartu => _aktif.kartu;
Color get latarLembut => _aktif.lembut;
Color get garisTipis => _aktif.garis;
Color get teksUtama => _aktif.teks;
Color get teksRedup => _aktif.teksLembut;
