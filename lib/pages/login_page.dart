import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

// =====================================================================
//  HALAMAN MASUK / DAFTAR (email + kata sandi)
//  Mengembalikan true lewat Navigator.pop kalau berhasil masuk.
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
      Navigator.pop(context, true);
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
      setState(() => _galat = 'Isi email yang valid dulu, lalu tekan Lupa kata sandi.');
      return;
    }
    try {
      await AuthService.instance.kirimResetSandi(email);
      if (!mounted) return;
      setState(() => _galat = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Tautan atur ulang kata sandi dikirim ke $email')),
        );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _galat = AuthService.pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_daftar ? 'Daftar Akun' : 'Masuk')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _kunci,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.storefront, size: 56, color: tema.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    _daftar ? 'Buat akun baru' : 'Selamat datang kembali',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _daftar
                        ? 'Riwayat pesanan dan alamatmu akan tersimpan di akun.'
                        : 'Masuk untuk melihat riwayat pesanan dan alamatmu.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  if (_daftar) ...[
                    TextFormField(
                      controller: _nama,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nama',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) => _polaEmail.hasMatch((v ?? '').trim())
                        ? null
                        : 'Masukkan email yang valid',
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _sandi,
                    obscureText: !_lihatSandi,
                    onFieldSubmitted: (_) => _memproses ? null : _kirim(),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Kata sandi minimal 6 karakter'
                        : null,
                    decoration: InputDecoration(
                      labelText: 'Kata sandi',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _lihatSandi ? 'Sembunyikan' : 'Tampilkan',
                        icon: Icon(
                          _lihatSandi
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _lihatSandi = !_lihatSandi),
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
                    ),
                  if (_galat != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tema.colorScheme.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _galat!,
                        style: TextStyle(color: tema.colorScheme.error),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _memproses ? null : _kirim,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _memproses
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_daftar ? 'Daftar' : 'Masuk'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _memproses
                        ? null
                        : () => setState(() {
                            _daftar = !_daftar;
                            _galat = null;
                          }),
                    child: Text(
                      _daftar
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}