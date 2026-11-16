import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/profil_service.dart';
import 'keranjang_page.dart' show Alamat, AlamatFormPage;

// =====================================================================
//  HALAMAN AKUN
//   1. UbahProfilPage    -> nama, nomor telepon (email hanya tampil)
//   2. AlamatSayaPage    -> alamat tersimpan (tambah, ubah, hapus, utama)
//   3. GantiSandiPage    -> ganti kata sandi
//  Data disimpan di Firebase, jadi tetap ada saat aplikasi ditutup.
// =====================================================================

const Color _marun = Color(0xFF8B1E2D);
const Color _marunTua = Color(0xFF5E1520);
const Color _emas = Color(0xFFB8860B);
const Color _emasMuda = Color(0xFFF3E2B3);
const Color _krem = Color(0xFFF7F2EE);

// ---------------------------------------------------------------------
//  KOMPONEN BERSAMA
// ---------------------------------------------------------------------

OutlineInputBorder _garis(Color warna, [double tebal = 1]) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: warna, width: tebal),
  );
}

InputDecoration _hiasan(
  String hint,
  IconData ikon, {
  Widget? akhir,
  bool terkunci = false,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
    prefixIcon: Icon(ikon, size: 20, color: Colors.black45),
    suffixIcon: akhir,
    filled: true,
    fillColor: terkunci ? const Color(0xFFEFE9E3) : Colors.white,
    contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 14),
    border: _garis(const Color(0xFFE6DCD2)),
    enabledBorder: _garis(const Color(0xFFE6DCD2)),
    disabledBorder: _garis(const Color(0xFFE6DCD2)),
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

Widget _kotakGalat(String teks) {
  return Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.red.shade100),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, size: 18, color: Colors.red.shade700),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            teks,
            style: TextStyle(color: Colors.red.shade800, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

void _info(BuildContext context, String teks) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

/// Kotak putih membulat dengan bayangan lembut.
class _Kartu extends StatelessWidget {
  final Widget child;

  const _Kartu({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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

/// Kerangka halaman: AppBar + isi di tengah dengan lebar terbatas.
class _Halaman extends StatelessWidget {
  final String judul;
  final Widget isi;

  const _Halaman({required this.judul, required this.isi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _krem,
      appBar: AppBar(title: Text(judul)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: isi,
        ),
      ),
    );
  }
}

/// Tampil saat data profil gagal dimuat.
class _GagalMuat extends StatelessWidget {
  const _GagalMuat();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 56,
              color: Colors.black26,
            ),
            const SizedBox(height: 12),
            Text(
              ProfilService.instance.galat ?? 'Gagal memuat data.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: ProfilService.instance.muatUlang,
              style: FilledButton.styleFrom(backgroundColor: _marun),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Daftar syarat kata sandi (hijau kalau terpenuhi).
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

// ---------------------------------------------------------------------
//  1. UBAH PROFIL
// ---------------------------------------------------------------------

class UbahProfilPage extends StatelessWidget {
  const UbahProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _Halaman(
      judul: 'Ubah Profil',
      isi: ListenableBuilder(
        listenable: ProfilService.instance,
        builder: (context, _) {
          final p = ProfilService.instance;
          if (p.memuat) {
            return const Center(child: CircularProgressIndicator());
          }
          if (p.galat != null) return const _GagalMuat();
          return const _FormUbahProfil();
        },
      ),
    );
  }
}

class _FormUbahProfil extends StatefulWidget {
  const _FormUbahProfil();

  @override
  State<_FormUbahProfil> createState() => _FormUbahProfilState();
}

class _FormUbahProfilState extends State<_FormUbahProfil> {
  final _kunci = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _telp;
  bool _menyimpan = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(
      text: AuthService.instance.user?.displayName ?? '',
    );
    _telp = TextEditingController(text: ProfilService.instance.telepon);
  }

  @override
  void dispose() {
    _nama.dispose();
    _telp.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    setState(() {
      _menyimpan = true;
      _galat = null;
    });
    try {
      await AuthService.instance.ubahNama(_nama.text);
      await ProfilService.instance.simpanTelepon(_telp.text);
      if (!mounted) return;
      _info(context, 'Profil berhasil disimpan');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = AuthService.pesanGalat(e);
        _menyimpan = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Gagal menyimpan. Periksa koneksi lalu coba lagi.';
        _menyimpan = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.instance.user?.email ?? '';

    return Form(
      key: _kunci,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _Kartu(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Nama lengkap'),
                TextFormField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                  decoration: _hiasan('Nama kamu', Icons.person_outline),
                ),
                const SizedBox(height: 16),
                _label('Nomor telepon'),
                TextFormField(
                  controller: _telp,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    LengthLimitingTextInputFormatter(15),
                  ],
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null; // boleh dikosongkan
                    return RegExp(r'^[0-9+]{9,15}$').hasMatch(t)
                        ? null
                        : 'Nomor telepon tidak valid';
                  },
                  decoration: _hiasan(
                    'Contoh: 081234567890',
                    Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                _label('Email'),
                TextFormField(
                  initialValue: email,
                  enabled: false,
                  style: const TextStyle(color: Colors.black54),
                  decoration: _hiasan(
                    '',
                    Icons.mail_outline,
                    akhir: const Icon(Icons.lock_outline, size: 18),
                    terkunci: true,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Email tidak dapat diubah.',
                  style: TextStyle(fontSize: 12, color: Colors.black45),
                ),
              ],
            ),
          ),
          if (_galat != null) _kotakGalat(_galat!),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _menyimpan ? null : _simpan,
            style: FilledButton.styleFrom(
              backgroundColor: _marun,
              minimumSize: const Size.fromHeight(54),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Text('Simpan Perubahan'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  2. ALAMAT TERSIMPAN
// ---------------------------------------------------------------------

class AlamatSayaPage extends StatelessWidget {
  const AlamatSayaPage({super.key});

  /// Menjalankan penyimpanan dan menampilkan hasilnya.
  Future<void> _jalankan(
    BuildContext context,
    Future<void> Function() aksi,
    String sukses,
  ) async {
    final m = ScaffoldMessenger.of(context);
    try {
      await aksi();
      m
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(sukses)));
    } catch (_) {
      m
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal menyimpan. Periksa koneksi lalu coba lagi.'),
          ),
        );
    }
  }

  Future<void> _tambah(BuildContext context) async {
    final baru = await Navigator.push<Alamat>(
      context,
      MaterialPageRoute(builder: (_) => const AlamatFormPage()),
    );
    if (baru == null || !context.mounted) return;
    await _jalankan(
      context,
      () => ProfilService.instance.tambahAlamat(baru),
      'Alamat disimpan',
    );
  }

  Future<void> _ubah(BuildContext context, int i, Alamat lama) async {
    final baru = await Navigator.push<Alamat>(
      context,
      MaterialPageRoute(builder: (_) => AlamatFormPage(awal: lama)),
    );
    if (baru == null || !context.mounted) return;
    await _jalankan(
      context,
      () => ProfilService.instance.ubahAlamat(i, baru),
      'Alamat diperbarui',
    );
  }

  Future<void> _hapus(BuildContext context, int i) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content: const Text('Alamat ini akan dihapus dari akunmu.'),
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true || !context.mounted) return;
    await _jalankan(
      context,
      () => ProfilService.instance.hapusAlamat(i),
      'Alamat dihapus',
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Halaman(
      judul: 'Alamat Tersimpan',
      isi: ListenableBuilder(
        listenable: ProfilService.instance,
        builder: (context, _) {
          final p = ProfilService.instance;
          final daftar = p.alamat;

          Widget konten;
          if (p.memuat) {
            konten = const Center(child: CircularProgressIndicator());
          } else if (p.galat != null) {
            konten = const _GagalMuat();
          } else if (daftar.isEmpty) {
            konten = const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 72,
                      color: Colors.black26,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada alamat tersimpan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Simpan alamat supaya checkout lebih cepat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            );
          } else {
            konten = ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: daftar.length,
              separatorBuilder: (context, i) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _KartuAlamat(
                alamat: daftar[i],
                utama: i == p.indexUtama,
                onUbah: () => _ubah(context, i, daftar[i]),
                onHapus: () => _hapus(context, i),
                onUtama: i == p.indexUtama
                    ? null
                    : () => _jalankan(
                        context,
                        () => ProfilService.instance.jadikanUtama(i),
                        'Alamat utama diganti',
                      ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(child: konten),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton.icon(
                    onPressed: p.memuat ? null : () => _tambah(context),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Tambah Alamat Baru'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _marun,
                      minimumSize: const Size.fromHeight(54),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KartuAlamat extends StatelessWidget {
  final Alamat alamat;
  final bool utama;
  final VoidCallback onUbah;
  final VoidCallback onHapus;
  final VoidCallback? onUtama;

  const _KartuAlamat({
    required this.alamat,
    required this.utama,
    required this.onUbah,
    required this.onHapus,
    required this.onUtama,
  });

  Widget _chip(String teks, {bool emas = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: emas ? _emasMuda : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: emas ? _emas : _marun),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: emas ? _marunTua : _marun,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _chip(alamat.label),
              if (utama) ...[
                const SizedBox(width: 8),
                _chip('Utama', emas: true),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${alamat.nama}  |  ${alamat.telp}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            alamat.lengkap,
            style: const TextStyle(color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (onUtama != null)
                TextButton(
                  onPressed: onUtama,
                  child: const Text('Jadikan Utama'),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: onUbah,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ubah'),
              ),
              TextButton.icon(
                onPressed: onHapus,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus'),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  3. GANTI KATA SANDI
// ---------------------------------------------------------------------

class GantiSandiPage extends StatefulWidget {
  const GantiSandiPage({super.key});

  @override
  State<GantiSandiPage> createState() => _GantiSandiPageState();
}

class _GantiSandiPageState extends State<GantiSandiPage> {
  final _kunci = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _lihat = false;
  bool _menyimpan = false;
  String? _galat;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  String? _cekBaru(String s) {
    if (s.length < 8) return 'Kata sandi minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(s)) return 'Harus mengandung huruf';
    if (!RegExp(r'\d').hasMatch(s)) return 'Harus mengandung angka';
    if (s == _lama.text) return 'Kata sandi baru harus berbeda dari yang lama';
    return null;
  }

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    setState(() {
      _menyimpan = true;
      _galat = null;
    });
    try {
      await AuthService.instance.gantiSandi(lama: _lama.text, baru: _baru.text);
      if (!mounted) return;
      _info(context, 'Kata sandi berhasil diganti');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final salahLama =
          e.code == 'wrong-password' || e.code == 'invalid-credential';
      setState(() {
        _galat = salahLama
            ? 'Kata sandi lama salah.'
            : AuthService.pesanGalat(e);
        _menyimpan = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _galat = 'Gagal mengganti kata sandi. Coba lagi.';
        _menyimpan = false;
      });
    }
  }

  Widget _mata() {
    return IconButton(
      tooltip: _lihat ? 'Sembunyikan' : 'Tampilkan',
      icon: Icon(
        _lihat ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 20,
      ),
      onPressed: () => setState(() => _lihat = !_lihat),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _baru.text;

    return _Halaman(
      judul: 'Ganti Kata Sandi',
      isi: Form(
        key: _kunci,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Kartu(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _label('Kata sandi lama'),
                  TextFormField(
                    controller: _lama,
                    obscureText: !_lihat,
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Kata sandi lama wajib diisi'
                        : null,
                    decoration: _hiasan(
                      'Masukkan kata sandi lama',
                      Icons.lock_outline,
                      akhir: _mata(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _label('Kata sandi baru'),
                  TextFormField(
                    controller: _baru,
                    obscureText: !_lihat,
                    onChanged: (_) => setState(() {}),
                    validator: (v) => _cekBaru(v ?? ''),
                    decoration: _hiasan(
                      'Buat kata sandi yang kuat',
                      Icons.lock_reset_outlined,
                      akhir: _mata(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _syarat('Minimal 8 karakter', s.length >= 8),
                  _syarat('Mengandung huruf', RegExp(r'[A-Za-z]').hasMatch(s)),
                  _syarat('Mengandung angka', RegExp(r'\d').hasMatch(s)),
                  const SizedBox(height: 16),
                  _label('Ulangi kata sandi baru'),
                  TextFormField(
                    controller: _ulang,
                    obscureText: !_lihat,
                    onFieldSubmitted: (_) => _menyimpan ? null : _simpan(),
                    validator: (v) =>
                        v == _baru.text ? null : 'Kata sandi tidak sama',
                    decoration: _hiasan(
                      'Ketik ulang kata sandi baru',
                      Icons.lock_outline,
                    ),
                  ),
                ],
              ),
            ),
            if (_galat != null) _kotakGalat(_galat!),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              style: FilledButton.styleFrom(
                backgroundColor: _marun,
                minimumSize: const Size.fromHeight(54),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: _menyimpan
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Ganti Kata Sandi'),
            ),
          ],
        ),
      ),
    );
  }
}
