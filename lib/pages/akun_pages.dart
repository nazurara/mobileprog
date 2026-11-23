import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'keranjang_page.dart' show Alamat, AlamatFormPage;

// =====================================================================
//  HALAMAN AKUN
//   1. UbahProfilPage    -> nama, nomor telepon (email hanya tampil)
//   2. AlamatSayaPage    -> alamat tersimpan (tambah, ubah, hapus, utama)
//   3. GantiSandiPage    -> ganti kata sandi
//  Data disimpan di Firebase, jadi tetap ada saat aplikasi ditutup.
// =====================================================================

// ---------------------------------------------------------------------
//  KOMPONEN BERSAMA
// ---------------------------------------------------------------------

InputDecoration _hiasan(
  BuildContext context,
  String hint,
  IconData ikon, {
  Widget? akhir,
  bool terkunci = false,
}) {
  final w = context.wm;
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(ikon, size: 20, color: w.teksLembut),
    suffixIcon: akhir,
    fillColor: terkunci ? w.lembut : w.kartu,
  );
}

class _Label extends StatelessWidget {
  final String teks;

  const _Label(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(teks, style: Huruf.isi(context, 13, tebal: FontWeight.w700)),
  );
}

class _KotakGalat extends StatelessWidget {
  final String teks;

  const _KotakGalat(this.teks);

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: Colors.red.shade400),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teks,
                style: Huruf.isi(context, 13, warna: Colors.red.shade400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _info(BuildContext context, String teks) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

/// Kerangka halaman: judul serif + isi di tengah dengan lebar terbatas.
/// [isi] dibungkus ListView; [bawah] menempel di bawah (tombol utama).
class _Halaman extends StatelessWidget {
  final String judul;
  final String? sub;
  final List<Widget> isi;
  final Widget? bawah;

  const _Halaman({
    required this.judul,
    required this.isi,
    this.sub,
    this.bawah,
  });

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
          children: [
            BatasLebar(
              maks: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  JudulHalaman(judul, sub: sub),
                  const SizedBox(height: 16),
                  ...isi,
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bawah == null
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: bawah,
                  ),
                ),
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
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 52, color: w.teksLembut),
          const SizedBox(height: 12),
          Text(
            ProfilService.instance.galat ?? 'Gagal memuat data.',
            textAlign: TextAlign.center,
            style: Huruf.isi(context, 13.5, warna: w.teksLembut),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 180,
            child: TombolUtama(
              teks: 'Coba lagi',
              sekunder: true,
              onPressed: ProfilService.instance.muatUlang,
            ),
          ),
        ],
      ),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(48),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// Syarat kata sandi (hijau kalau terpenuhi).
class _Syarat extends StatelessWidget {
  final String teks;
  final bool ok;

  const _Syarat(this.teks, this.ok);

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(
              ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              key: ValueKey(ok),
              size: 16,
              color: ok ? w.hijau : w.garis,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            teks,
            style: Huruf.isi(
              context,
              12.5,
              warna: ok ? w.hijau : w.teksLembut,
              tebal: ok ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  1. UBAH PROFIL
// ---------------------------------------------------------------------

class UbahProfilPage extends StatelessWidget {
  const UbahProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfilService.instance,
      builder: (context, _) {
        final p = ProfilService.instance;
        if (p.memuat || p.galat != null) {
          return _Halaman(
            judul: 'Ubah profil',
            isi: [p.memuat ? const _Memuat() : const _GagalMuat()],
          );
        }
        return const _FormUbahProfil();
      },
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
    final w = context.wm;
    final email = AuthService.instance.user?.email ?? '';
    final nama = _nama.text.trim();

    return _Halaman(
      judul: 'Ubah profil',
      sub: 'Nama dan nomor ini dipakai saat checkout.',
      bawah: TombolUtama(
        teks: 'Simpan perubahan',
        memuat: _menyimpan,
        onPressed: _simpan,
      ),
      isi: [
        // Inisial nama berubah langsung saat diketik.
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: CircleAvatar(
              key: ValueKey(nama.isEmpty ? '?' : nama[0]),
              radius: 38,
              backgroundColor: w.aksen,
              child: Text(
                nama.isEmpty ? '?' : nama[0].toUpperCase(),
                style: Huruf.judul(context, 30, warna: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Form(
          key: _kunci,
          child: Kartu(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Label('Nama lengkap'),
                TextFormField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                  decoration: _hiasan(
                    context,
                    'Nama kamu',
                    Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 16),
                const _Label('Nomor telepon'),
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
                    context,
                    'Contoh: 081234567890',
                    Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 16),
                const _Label('Email'),
                TextFormField(
                  initialValue: email,
                  enabled: false,
                  style: Huruf.isi(context, 14, warna: w.teksLembut),
                  decoration: _hiasan(
                    context,
                    '',
                    Icons.mail_outline,
                    akhir: Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: w.teksLembut,
                    ),
                    terkunci: true,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Email tidak dapat diubah.',
                  style: Huruf.isi(context, 12, warna: w.teksLembut),
                ),
              ],
            ),
          ),
        ),
        if (_galat != null) _KotakGalat(_galat!),
      ],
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
        title: Text('Hapus alamat?', style: Huruf.judul(ctx, 20)),
        content: const Text('Alamat ini akan dihapus dari akunmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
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
    return ListenableBuilder(
      listenable: ProfilService.instance,
      builder: (context, _) {
        final p = ProfilService.instance;
        final daftar = p.alamat;
        final w = context.wm;

        final List<Widget> isi;
        if (p.memuat) {
          isi = [const _Memuat()];
        } else if (p.galat != null) {
          isi = [const _GagalMuat()];
        } else if (daftar.isEmpty) {
          isi = [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: w.lembut,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 40,
                      color: w.aksen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada alamat tersimpan',
                    style: Huruf.judul(context, 20),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Simpan alamat supaya checkout lebih cepat.',
                    textAlign: TextAlign.center,
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
          ];
        } else {
          isi = [
            for (var i = 0; i < daftar.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MunculPelan(
                  jeda: i * 50,
                  child: _KartuAlamat(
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
                ),
              ),
          ];
        }

        return _Halaman(
          judul: 'Alamat tersimpan',
          sub: daftar.isEmpty ? null : '${daftar.length} alamat',
          isi: isi,
          bawah: TombolUtama(
            teks: 'Tambah alamat baru',
            ikon: Icons.add_location_alt_outlined,
            onPressed: p.memuat ? null : () => _tambah(context),
          ),
        );
      },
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

  @override
  Widget build(BuildContext context) {
    final w = context.wm;

    Widget chip(String teks, {bool emas = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: emas ? w.emas.withValues(alpha: 0.15) : w.lembut,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        teks,
        style: Huruf.isi(
          context,
          11.5,
          warna: emas ? w.emas : w.aksen,
          tebal: FontWeight.w700,
        ),
      ),
    );

    Widget aksi(
      IconData ikon,
      String teks,
      VoidCallback onTap, {
      Color? warna,
    }) => Tekan(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 17, color: warna ?? w.aksen),
            const SizedBox(width: 5),
            Text(
              teks,
              style: Huruf.isi(
                context,
                13,
                warna: warna ?? w.aksen,
                tebal: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );

    return Kartu(
      padding: const EdgeInsets.fromLTRB(16, 16, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                alamat.label.toLowerCase() == 'kantor'
                    ? Icons.business_outlined
                    : Icons.home_outlined,
                color: w.aksen,
                size: 20,
              ),
              const SizedBox(width: 8),
              chip(alamat.label),
              if (utama) ...[
                const SizedBox(width: 6),
                chip('Utama', emas: true),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${alamat.nama}  •  ${alamat.telp}',
            style: Huruf.isi(context, 14, tebal: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              alamat.lengkap,
              style: Huruf.isi(context, 13, warna: w.teksLembut, tinggi: 1.45),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (onUtama != null)
                aksi(Icons.star_outline_rounded, 'Jadikan utama', onUtama!),
              const Spacer(),
              aksi(Icons.edit_outlined, 'Ubah', onUbah),
              aksi(
                Icons.delete_outline,
                'Hapus',
                onHapus,
                warna: Colors.red.shade400,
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
        color: context.wm.teksLembut,
      ),
      onPressed: () => setState(() => _lihat = !_lihat),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _baru.text;

    return _Halaman(
      judul: 'Keamanan akun',
      sub: 'Ganti kata sandi secara berkala supaya akun tetap aman.',
      bawah: TombolUtama(
        teks: 'Ganti kata sandi',
        memuat: _menyimpan,
        onPressed: _simpan,
      ),
      isi: [
        Form(
          key: _kunci,
          child: Kartu(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Label('Kata sandi lama'),
                TextFormField(
                  controller: _lama,
                  obscureText: !_lihat,
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Kata sandi lama wajib diisi'
                      : null,
                  decoration: _hiasan(
                    context,
                    'Masukkan kata sandi lama',
                    Icons.lock_outline,
                    akhir: _mata(),
                  ),
                ),
                const SizedBox(height: 16),
                const _Label('Kata sandi baru'),
                TextFormField(
                  controller: _baru,
                  obscureText: !_lihat,
                  onChanged: (_) => setState(() {}),
                  validator: (v) => _cekBaru(v ?? ''),
                  decoration: _hiasan(
                    context,
                    'Buat kata sandi yang kuat',
                    Icons.lock_reset_outlined,
                    akhir: _mata(),
                  ),
                ),
                const SizedBox(height: 6),
                _Syarat('Minimal 8 karakter', s.length >= 8),
                _Syarat('Mengandung huruf', RegExp(r'[A-Za-z]').hasMatch(s)),
                _Syarat('Mengandung angka', RegExp(r'\d').hasMatch(s)),
                const SizedBox(height: 16),
                const _Label('Ulangi kata sandi baru'),
                TextFormField(
                  controller: _ulang,
                  obscureText: !_lihat,
                  onFieldSubmitted: (_) => _menyimpan ? null : _simpan(),
                  validator: (v) =>
                      v == _baru.text ? null : 'Kata sandi tidak sama',
                  decoration: _hiasan(
                    context,
                    'Ketik ulang kata sandi baru',
                    Icons.lock_outline,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_galat != null) _KotakGalat(_galat!),
      ],
    );
  }
}
