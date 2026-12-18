import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tekan.dart';
import 'app_shell.dart' show tabToko;

// =====================================================================
//  HALAMAN MASUK / DAFTAR
//  - HP     : foto rumah gadang di atas, lembar form melengkung di bawah.
//  - Lebar  : foto penuh di kiri, form di kanan.
//  Setelah berhasil masuk / daftar / pilih tamu, gerbang aplikasi di
//  main.dart otomatis menampilkan Beranda.
// =====================================================================

class LoginPage extends StatefulWidget {
  /// true = langsung tampil sebagai form Daftar.
  final bool mulaiDaftar;

  const LoginPage({super.key, this.mulaiDaftar = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static final RegExp _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _kunci = GlobalKey<FormState>();

  /// Untuk mengukur tinggi lembar form di HP, supaya foto mengisi sisa
  /// layar dan semua tombol terlihat tanpa menggulir.
  final _kunciLembar = GlobalKey();
  double? _tinggiLembar;
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();

  late bool _daftar = widget.mulaiDaftar;
  bool _lihatSandi = false;
  bool _memproses = false;
  String? _galat;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  /// Setelah berhasil masuk:
  ///  - dibuka dari jendela "Masuk dulu" -> kembali ke halaman tadi (mis.
  ///    detail produk) supaya belanjanya langsung berlanjut;
  ///  - halaman awal aplikasi -> Gerbang otomatis menampilkan Beranda.
  void _keToko() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      tabToko.value = 0;
    }
  }

  /// "Lihat-lihat dulu": di awal aplikasi -> masuk sebagai tamu;
  /// kalau halaman ini dibuka dari jendela "Masuk dulu" -> tutup saja.
  void _lanjutTamu() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      AuthService.instance.lanjutSebagaiTamu();
    }
  }

  Future<void> _masukGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _memproses = true;
      _galat = null;
    });
    try {
      final berhasil = await AuthService.instance.masukGoogle();
      if (!mounted) return;
      if (berhasil) {
        _keToko();
      } else {
        setState(() => _memproses = false); // dibatalkan
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = AuthService.pesanGalat(e);
        _memproses = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Gagal masuk dengan Google. Coba lagi.';
        _memproses = false;
      });
    }
  }

  void _gantiMode() {
    setState(() {
      _daftar = !_daftar;
      _galat = null;
    });
    _kunci.currentState?.reset();
  }

  String? _cekSandiBaru(String s) {
    if (s.length < 8) return 'Kata sandi minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(s)) return 'Harus mengandung huruf';
    if (!RegExp(r'\d').hasMatch(s)) return 'Harus mengandung angka';
    return null;
  }

  Future<void> _kirim() async {
    FocusScope.of(context).unfocus();
    if (!_kunci.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _galat = null;
    });

    try {
      final auth = AuthService.instance;
      if (_daftar) {
        await auth.daftar(
          nama: _nama.text,
          email: _email.text,
          sandi: _sandi.text,
        );
      } else {
        await auth.masuk(_email.text, _sandi.text);
      }
      if (!mounted) return;
      if (_daftar) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Akun dibuat! Link verifikasi dikirim ke ${_email.text.trim()}.',
              ),
            ),
          );
      }
      _keToko();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = AuthService.pesanGalat(e);
        _memproses = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Terjadi kesalahan. Coba lagi.';
        _memproses = false;
      });
    }
  }

  Future<void> _lupaSandi() async {
    final email = _email.text.trim();
    if (!_polaEmail.hasMatch(email)) {
      setState(
        () => _galat = 'Isi email yang valid dulu, lalu tekan Lupa kata sandi.',
      );
      return;
    }
    try {
      await AuthService.instance.kirimResetSandi(email);
      if (!mounted) return;
      setState(() => _galat = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tautan atur ulang kata sandi dikirim ke $email'),
          ),
        );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _galat = AuthService.pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width >= 860;

    // Tanpa tombol tutup: untuk kembali melihat-lihat, pakai tombol
    // "Lihat-lihat dulu" di bawah form.
    return Scaffold(body: lebar ? _tataLebar() : _tataHp());
  }

  // ----- Tata letak HP -----
  // Foto di atas, lembar form di bawah, TANPA bisa digulir di ukuran HP
  // apa pun. Form diukur tinggi aslinya; foto mengisi sisa layar. Kalau
  // layar terlalu pendek (atau keyboard terbuka), foto mengecil/hilang
  // dan form diperkecil sedikit supaya tetap muat utuh.
  Widget _tataHp() {
    final w = context.wm;
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom > 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = _kunciLembar.currentContext?.size?.height;
      if (!mounted || h == null) return;
      if ((h - (_tinggiLembar ?? 0)).abs() > 1) {
        setState(() => _tinggiLembar = h);
      }
    });

    return LayoutBuilder(
      builder: (context, c) {
        final tinggi = c.maxHeight;
        final asli = _tinggiLembar ?? 600;
        // Sisakan foto minimal 170 px supaya rumah gadang tampak.
        final fotoMin = keyboard ? 0.0 : math.min(170.0, tinggi * 0.22);
        final tinggiLembar = math.min(asli, tinggi - fotoMin);
        final tinggiFoto = tinggi - tinggiLembar;
        final adaTeks = !keyboard && tinggiFoto >= 330;

        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: tinggiFoto + 40,
              child: _FotoPembuka(ringan: !adaTeks),
            ),
            if (adaTeks)
              Positioned(
                left: 22,
                right: 22,
                top: tinggiFoto - 130,
                child: const _TeksPembuka(ukuran: 26),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: tinggiLembar,
              child: Container(
                decoration: BoxDecoration(
                  color: w.latar,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    key: _kunciLembar,
                    width: c.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 16),
                        const _BarisWajik(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                          child: _form(),
                        ),
                        SizedBox(height: keyboard ? 0 : mq.padding.bottom),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ----- Tata letak tablet/laptop -----
  Widget _tataLebar() {
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const _FotoPembuka(),
              Positioned(
                left: 48,
                top: 40,
                child: Image.asset(
                  'assets/images/logo_warung_minang.png',
                  height: 70,
                  color: Colors.white,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
              const Positioned(
                left: 48,
                right: 48,
                bottom: 56,
                child: _TeksPembuka(ukuran: 44),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 5,
          // Tanpa gulir: form diperkecil sedikit kalau jendela pendek.
          child: LayoutBuilder(
            builder: (context, c) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: math.min(420.0, math.max(280.0, c.maxWidth - 80)),
                    child: _form(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ----- Form -----
  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(teks, style: Huruf.isi(context, 13, tebal: FontWeight.w700)),
  );

  Widget _syarat(String teks, bool ok) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              ok ? Icons.check_circle : Icons.radio_button_unchecked,
              key: ValueKey(ok),
              size: 16,
              color: ok ? w.hijau : w.teksLembut,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            teks,
            style: Huruf.isi(context, 12.5, warna: ok ? w.hijau : w.teksLembut),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    final w = context.wm;
    // Versi ringkas untuk HP supaya semua tombol muat satu layar.
    final padat = MediaQuery.sizeOf(context).width < 860;

    return _MasukHalus(
      child: Form(
        key: _kunci,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Column(
                  key: ValueKey(_daftar),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _daftar ? 'Jadi sanak baru' : 'Salamaik datang!',
                      style: Huruf.judul(context, padat ? 28 : 30),
                    ),
                    SizedBox(height: padat ? 4 : 8),
                    Text(
                      _daftar
                          ? 'Daftar supaya pesanan, alamat, dan favoritmu '
                                'tersimpan.'
                          : 'Rindu kampung? Bawa pulang rasanya.\n'
                                'Masuk untuk mulai berbelanja.',
                      style: Huruf.isi(
                        context,
                        14,
                        warna: w.teksLembut,
                        tinggi: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: padat ? 16 : 24),

              // Kolom nama hanya saat mendaftar.
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _daftar
                    ? Padding(
                        padding: EdgeInsets.only(bottom: padat ? 12 : 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _label('Nama lengkap'),
                            TextFormField(
                              controller: _nama,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.name],
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Nama wajib diisi'
                                  : null,
                              decoration: const InputDecoration(
                                hintText: 'Contoh: Aisyah Putri',
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),

              _label('Email'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: (v) => _polaEmail.hasMatch((v ?? '').trim())
                    ? null
                    : 'Masukkan email yang valid',
                decoration: const InputDecoration(hintText: 'nama@email.com'),
              ),
              SizedBox(height: padat ? 12 : 16),

              _label('Kata sandi'),
              TextFormField(
                controller: _sandi,
                obscureText: !_lihatSandi,
                autofillHints: [
                  _daftar ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _memproses ? null : _kirim(),
                validator: (v) {
                  final s = v ?? '';
                  if (!_daftar) {
                    return s.isEmpty ? 'Kata sandi wajib diisi' : null;
                  }
                  return _cekSandiBaru(s);
                },
                decoration: InputDecoration(
                  hintText: _daftar
                      ? 'Buat kata sandi yang kuat'
                      : 'Masukkan kata sandi',
                  suffixIcon: IconButton(
                    tooltip: _lihatSandi ? 'Sembunyikan' : 'Tampilkan',
                    icon: Icon(
                      _lihatSandi
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 21,
                      color: w.teksLembut,
                    ),
                    onPressed: () => setState(() => _lihatSandi = !_lihatSandi),
                  ),
                ),
              ),

              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                alignment: Alignment.topCenter,
                child: _daftar
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _syarat(
                              'Minimal 8 karakter',
                              _sandi.text.length >= 8,
                            ),
                            _syarat(
                              'Mengandung huruf',
                              RegExp(r'[A-Za-z]').hasMatch(_sandi.text),
                            ),
                            _syarat(
                              'Mengandung angka',
                              RegExp(r'\d').hasMatch(_sandi.text),
                            ),
                          ],
                        ),
                      )
                    : Align(
                        alignment: Alignment.centerRight,
                        child: Tekan(
                          onTap: _memproses ? null : _lupaSandi,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              8,
                              padat ? 10 : 12,
                              2,
                              padat ? 12 : 16,
                            ),
                            child: Text(
                              'Lupa kata sandi?',
                              style: Huruf.isi(
                                context,
                                13,
                                warna: w.aksen,
                                tebal: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),

              // Pesan galat (muncul dengan animasi).
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _galat == null
                    ? const SizedBox(width: double.infinity)
                    : Container(
                        key: ValueKey(_galat),
                        margin: const EdgeInsets.only(bottom: 12, top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 18,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _galat!,
                                style: Huruf.isi(
                                  context,
                                  13,
                                  warna: Colors.red.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),

              const SizedBox(height: 6),
              TombolUtama(
                teks: _daftar ? 'Buat akun' : 'Masuk',
                memuat: _memproses,
                onPressed: _kirim,
              ),
              SizedBox(height: padat ? 10 : 12),
              _TombolGoogle(
                teks: _daftar ? 'Daftar dengan Google' : 'Masuk dengan Google',
                onTap: _memproses ? null : _masukGoogle,
              ),
              SizedBox(height: padat ? 12 : 18),

              // Belum punya akun? Daftar di sini
              Center(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _daftar ? 'Sudah punya akun?  ' : 'Belum punya akun?  ',
                      style: Huruf.isi(context, 13.5, warna: w.teksLembut),
                    ),
                    Tekan(
                      onTap: _memproses ? null : _gantiMode,
                      child: Text(
                        _daftar ? 'Masuk di sini' : 'Daftar di sini',
                        style: Huruf.isi(
                          context,
                          13.5,
                          warna: w.aksen,
                          tebal: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Tamu
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'atau',
                      style: Huruf.isi(context, 12, warna: w.teksLembut),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 14),
              TombolUtama(
                teks: 'Lihat-lihat dulu',
                ikon: Icons.storefront_outlined,
                sekunder: true,
                tinggi: 50,
                onPressed: _memproses ? null : _lanjutTamu,
              ),
              SizedBox(height: padat ? 10 : 18),
              Text(
                'Dengan masuk, kamu menyetujui Syarat & Privasi.',
                textAlign: TextAlign.center,
                style: Huruf.isi(context, 11.5, warna: w.teksLembut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  KOMPONEN
// ---------------------------------------------------------------------

/// Foto rumah gadang yang perlahan membesar (efek "Ken Burns"),
/// dengan gradasi gelap supaya teks putih terbaca.
class _FotoPembuka extends StatefulWidget {
  /// true = gradasi tipis (foto pendek tanpa teks besar), supaya rumah
  /// gadang tetap terang.
  final bool ringan;
  const _FotoPembuka({this.ringan = false});

  @override
  State<_FotoPembuka> createState() => _FotoPembukaState();
}

class _FotoPembukaState extends State<_FotoPembuka>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, child) => Transform.scale(
              scale: 1 + 0.08 * Curves.easeInOut.transform(_c.value),
              child: child,
            ),
            child: Image.asset(
              'assets/images/hero_ranah_minang.jpg',
              fit: BoxFit.cover,
              // Fokus ke rumah gadang (agak ke kiri, tengah foto).
              alignment: const Alignment(-0.2, -0.1),
              errorBuilder: (_, _, _) => Container(color: WM.marunTua),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: widget.ringan
                    ? [
                        Colors.transparent,
                        Colors.transparent,
                        const Color(0xFF3A1420).withValues(alpha: 0.35),
                      ]
                    : [
                        Colors.black.withValues(alpha: 0.05),
                        const Color(0xFF2C1414).withValues(alpha: 0.35),
                        const Color(0xFF3A1420).withValues(alpha: 0.85),
                      ],
                stops: const [0, 0.6, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeksPembuka extends StatelessWidget {
  final double ukuran;
  const _TeksPembuka({required this.ukuran});

  @override
  Widget build(BuildContext context) {
    return _MasukHalus(
      geser: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'OLEH-OLEH DARI RANAH MINANG',
            style: Huruf.isi(
              context,
              11,
              warna: WM.emasMuda,
              tebal: FontWeight.w700,
              jarak: 2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Dari ranah Minang,\nsampai ke hati.',
            style: Huruf.judul(context, ukuran, warna: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Deretan wajik emas kecil, motif khas di bawah foto.
class _BarisWajik extends StatelessWidget {
  const _BarisWajik();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 12,
      child: LayoutBuilder(
        builder: (context, c) {
          final jumlah = (c.maxWidth / 32).floor().clamp(1, 60);
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < jumlah; i++)
                Transform.rotate(
                  angle: 0.785398, // 45 derajat
                  child: Container(width: 8, height: 8, color: context.wm.emas),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Muncul pudar sambil naik pelan.
class _MasukHalus extends StatelessWidget {
  final Widget child;
  final double geser;
  const _MasukHalus({required this.child, this.geser = 16});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, geser * (1 - t)),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

/// Tombol "Masuk dengan Google": latar putih, garis tipis, logo G.
class _TombolGoogle extends StatelessWidget {
  final String teks;
  final VoidCallback? onTap;

  const _TombolGoogle({required this.teks, this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: context.modeGelap ? w.kartu : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: w.garis),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CustomPaint(painter: _LogoG()),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  teks,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Huruf "G" empat warna sederhana.
class _LogoG extends CustomPainter {
  const _LogoG();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final tebal = s * 0.2;
    final kotak = Rect.fromLTWH(tebal / 2, tebal / 2, s - tebal, s - tebal);
    Paint kuas(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal;
    const derajat = math.pi / 180;
    // Merah (atas), kuning (kiri), hijau (bawah), biru (kanan).
    canvas.drawArc(
      kotak,
      -140 * derajat,
      100 * derajat,
      false,
      kuas(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      kotak,
      140 * derajat,
      80 * derajat,
      false,
      kuas(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      kotak,
      45 * derajat,
      95 * derajat,
      false,
      kuas(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      kotak,
      0,
      45 * derajat,
      false,
      kuas(const Color(0xFF4285F4)),
    );
    // Palang biru ke tengah.
    canvas.drawRect(
      Rect.fromLTWH(s * 0.5, s * 0.5 - tebal / 2, s * 0.5, tebal),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
