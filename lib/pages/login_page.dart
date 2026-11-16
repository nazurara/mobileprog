import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart' show TokoPage;
import '../services/auth_service.dart';

// =====================================================================
//  HALAMAN MASUK / DAFTAR
//  - Layar lebar (Chrome/tablet): panel merek di kiri, form di kanan.
//  - Layar sempit (HP): header merek di atas, form di bawahnya.
//  Setelah berhasil masuk (atau pilih tamu), langsung ke katalog toko.
// =====================================================================

const Color _marun = Color(0xFF8B1E2D);
const Color _marunTua = Color(0xFF5E1520);
const Color _emas = Color(0xFFB8860B);
const Color _emasMuda = Color(0xFFF3E2B3);
const Color _krem = Color(0xFFF7F2EE);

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

  /// Ke katalog toko, dan buang semua halaman login di belakangnya.
  void _keKatalog() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/toko'),
        builder: (_) => const TokoPage(),
      ),
      (r) => r.isFirst,
    );
  }

  void _lanjutTamu() {
    AuthService.instance.lanjutSebagaiTamu();
    _keKatalog();
  }

  String? _cekSandiBaru(String s) {
    if (s.length < 8) return 'Kata sandi minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(s)) return 'Harus mengandung huruf';
    if (!RegExp(r'\d').hasMatch(s)) return 'Harus mengandung angka';
    return null;
  }

  Widget _syarat(String teks, bool ok) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: ok ? Colors.green.shade600 : Colors.black26,
          ),
          const SizedBox(width: 6),
          Text(
            teks,
            style: TextStyle(
              fontSize: 12.5,
              color: ok ? Colors.green.shade700 : Colors.black45,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _kirim() async {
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
      _keKatalog();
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

  // ----- Gaya kolom isian -----

  OutlineInputBorder _garis(Color warna, [double tebal = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: warna, width: tebal),
    );
  }

  InputDecoration _hiasan(String hint, IconData ikon, {Widget? akhir}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      prefixIcon: Icon(ikon, size: 20, color: Colors.black45),
      suffixIcon: akhir,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 14),
      border: _garis(const Color(0xFFE6DCD2)),
      enabledBorder: _garis(const Color(0xFFE6DCD2)),
      focusedBorder: _garis(_marun, 1.6),
      errorBorder: _garis(Colors.red.shade400),
      focusedErrorBorder: _garis(Colors.red.shade400, 1.6),
    );
  }

  Widget _label(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _marunTua,
        ),
      ),
    );
  }

  /// Tab pil "Masuk | Daftar".
  Widget _tabMode() {
    Widget tab(String teks, bool aktif, VoidCallback onTap) {
      return Expanded(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _memproses ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? _marun : Colors.transparent,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Text(
                teks,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: aktif ? Colors.white : _marunTua,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _emas.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          tab('Masuk', !_daftar, () {
            setState(() {
              _daftar = false;
              _galat = null;
            });
          }),
          tab('Daftar', _daftar, () {
            setState(() {
              _daftar = true;
              _galat = null;
            });
          }),
        ],
      ),
    );
  }

  Widget _form() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Form(
        key: _kunci,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tabMode(),
            const SizedBox(height: 28),
            Text(
              _daftar ? 'Buat akun baru' : 'Selamat datang kembali',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _marunTua,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _daftar
                  ? 'Daftar agar riwayat pesanan dan alamatmu tersimpan.'
                  : 'Masuk untuk melihat riwayat pesanan dan alamatmu.',
              style: const TextStyle(color: Colors.black54, height: 1.4),
            ),
            const SizedBox(height: 24),

            // Kolom nama hanya muncul saat mendaftar.
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_daftar) ...[
                    _label('Nama lengkap'),
                    TextFormField(
                      controller: _nama,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi'
                          : null,
                      decoration: _hiasan(
                        'Contoh: Siti Rahma',
                        Icons.person_outline,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),

            _label('Email'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (v) => _polaEmail.hasMatch((v ?? '').trim())
                  ? null
                  : 'Masukkan email yang valid',
              decoration: _hiasan('nama@email.com', Icons.mail_outline),
            ),
            const SizedBox(height: 16),

            _label('Kata sandi'),
            TextFormField(
              controller: _sandi,
              obscureText: !_lihatSandi,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _memproses ? null : _kirim(),
              validator: (v) {
                final s = v ?? '';
                if (!_daftar) {
                  return s.isEmpty ? 'Kata sandi wajib diisi' : null;
                }
                return _cekSandiBaru(s);
              },
              decoration: _hiasan(
                _daftar ? 'Buat kata sandi yang kuat' : 'Masukkan kata sandi',
                Icons.lock_outline,
                akhir: IconButton(
                  tooltip: _lihatSandi ? 'Sembunyikan' : 'Tampilkan',
                  icon: Icon(
                    _lihatSandi
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _lihatSandi = !_lihatSandi),
                ),
              ),
            ),

            if (!_daftar)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _memproses ? null : _lupaSandi,
                  child: const Text('Lupa kata sandi?'),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _syarat('Minimal 8 karakter', _sandi.text.length >= 8),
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
              ),

            if (_galat != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade100),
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
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 4),
            FilledButton(
              onPressed: _memproses ? null : _kirim,
              style: FilledButton.styleFrom(
                backgroundColor: _marun,
                minimumSize: const Size.fromHeight(54),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: _memproses
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(_daftar ? 'Buat Akun' : 'Masuk'),
            ),

            const SizedBox(height: 20),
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
            const SizedBox(height: 20),

            OutlinedButton.icon(
              onPressed: _memproses ? null : _lanjutTamu,
              icon: const Icon(Icons.shopping_bag_outlined, size: 20),
              label: const Text('Lanjut sebagai Tamu'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: _marun,
                side: BorderSide(color: _emas.withValues(alpha: 0.7)),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sebagai tamu, riwayat pesanan dan alamat tidak tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.of(context).size.width >= 900;

    if (lebar) {
      return Scaffold(
        backgroundColor: _krem,
        body: Row(
          children: [
            const Expanded(flex: 5, child: _PanelMerek(ringkas: false)),
            Expanded(
              flex: 4,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: _form(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _krem,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const _PanelMerek(ringkas: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Center(child: _form()),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  PANEL MEREK (kiri di layar lebar, header di layar sempit)
// ---------------------------------------------------------------------

class _PanelMerek extends StatelessWidget {
  /// true = versi ringkas untuk layar HP.
  final bool ringkas;

  const _PanelMerek({required this.ringkas});

  static const LinearGradient _gradien = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_marun, _marunTua],
  );

  Widget _logo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _emasMuda,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.storefront, color: _marun, size: 22),
        ),
        const SizedBox(width: 12),
        const Text(
          'WARUNG MINANG',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _lencana(IconData ikon, String teks) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 16, color: _emasMuda),
          const SizedBox(width: 6),
          Text(
            teks,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ringkas) {
      return Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: _gradien,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _logo(),
                      const SizedBox(height: 18),
                      const Text(
                        'Cita rasa asli\nRanah Minang',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(decoration: BoxDecoration(gradient: _gradien)),
        Opacity(
          opacity: 0.22,
          child: Image.asset(
            'assets/images/rumahgadang.jpeg',
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => const SizedBox.shrink(),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0xAA5E1520)],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    _logo(),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _emasMuda,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'OLEH-OLEH KHAS MINANG TERBAIK',
                    style: TextStyle(
                      color: _marun,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text.rich(
                  const TextSpan(
                    children: [
                      TextSpan(
                        text: 'Cita Rasa Asli\n',
                        style: TextStyle(color: Colors.white),
                      ),
                      TextSpan(
                        text: 'Ranah Minang',
                        style: TextStyle(color: _emasMuda),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Masuk untuk menyimpan riwayat pesanan dan alamat '
                  'pengirimanmu, supaya belanja berikutnya lebih cepat.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _lencana(Icons.verified_outlined, '100% Autentik Minang'),
                    _lencana(Icons.local_shipping_outlined, 'Pengiriman Aman'),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
