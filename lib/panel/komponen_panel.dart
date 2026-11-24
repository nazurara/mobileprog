import 'package:flutter/material.dart';

import '../services/foto_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';

// =====================================================================
//  KOMPONEN KHUSUS PANEL (penjual & admin)
// =====================================================================

/// Kotak angka ringkasan, mis. "Perlu dikonfirmasi  3".
class KartuAngka extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final Color? warna;
  final VoidCallback? onTap;

  const KartuAngka({
    super.key,
    required this.ikon,
    required this.label,
    required this.nilai,
    this.warna,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final c = warna ?? w.aksen;
    return Kartu(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, color: c, size: 20),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(nilai, style: Huruf.judul(context, 24, warna: w.teks)),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Huruf.isi(context, 12, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

/// Grid kartu angka yang menyesuaikan lebar layar (2 / 3 / 4 kolom).
class GridAngka extends StatelessWidget {
  final List<Widget> anak;
  const GridAngka({super.key, required this.anak});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final kolom = c.maxWidth >= 900
            ? 4
            : c.maxWidth >= 560
            ? 3
            : 2;
        const jarak = 12.0;
        final lebar = (c.maxWidth - jarak * (kolom - 1)) / kolom;
        return Wrap(
          spacing: jarak,
          runSpacing: jarak,
          children: [for (final a in anak) SizedBox(width: lebar, child: a)],
        );
      },
    );
  }
}

/// Deretan pilihan tab di atas panel (bisa digeser di HP).
class TabPanel extends StatelessWidget {
  final List<(IconData, String, int)> tab; // ikon, label, angka lencana
  final int terpilih;
  final ValueChanged<int> onPilih;

  const TabPanel({
    super.key,
    required this.tab,
    required this.terpilih,
    required this.onPilih,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < tab.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tekan(
                onTap: () => onPilih(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: i == terpilih ? w.aksen : w.lembut,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tab[i].$1,
                        size: 17,
                        color: i == terpilih ? WM.emasMuda : w.aksen,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tab[i].$2,
                        style: Huruf.isi(
                          context,
                          13,
                          warna: i == terpilih ? Colors.white : w.teks,
                          tebal: FontWeight.w600,
                        ),
                      ),
                      if (tab[i].$3 > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: i == terpilih ? Colors.white : w.aksen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${tab[i].$3}',
                            style: Huruf.isi(
                              context,
                              11,
                              warna: i == terpilih ? w.aksen : Colors.white,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chip pilihan kecil (filter status, dsb).
class ChipPilih extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const ChipPilih({
    super.key,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: aktif ? w.teks : w.kartu,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: aktif ? w.teks : w.garis),
        ),
        child: Text(
          label,
          style: Huruf.isi(
            context,
            12,
            warna: aktif ? w.latar : w.teks,
            tebal: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Pesan kosong di panel.
class KosongPanel extends StatelessWidget {
  final IconData ikon;
  final String teks;
  const KosongPanel({super.key, required this.ikon, required this.teks});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(ikon, size: 44, color: w.teksLembut),
            const SizedBox(height: 10),
            Text(
              teks,
              textAlign: TextAlign.center,
              style: Huruf.isi(context, 13.5, warna: w.teksLembut),
            ),
          ],
        ),
      ),
    );
  }
}

/// Judul kecil bagian di dalam panel.
class JudulBagianPanel extends StatelessWidget {
  final String teks;
  final Widget? aksi;
  const JudulBagianPanel(this.teks, {super.key, this.aksi});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          Expanded(child: Text(teks, style: Huruf.judul(context, 19))),
          ?aksi,
        ],
      ),
    );
  }
}

/// Kolom isian berlabel untuk form panel.
class IsianPanel extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? petunjuk;
  final int baris;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onUbah;

  const IsianPanel({
    super.key,
    required this.label,
    required this.controller,
    this.petunjuk,
    this.baris = 1,
    this.keyboard,
    this.validator,
    this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Huruf.isi(context, 12.5, tebal: FontWeight.w700)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            minLines: baris,
            maxLines: baris == 1 ? 1 : baris + 3,
            keyboardType: keyboard,
            validator: validator,
            onChanged: onUbah,
            decoration: InputDecoration(hintText: petunjuk),
          ),
        ],
      ),
    );
  }
}

/// Validasi: wajib diisi.
String? wajib(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

/// Validasi: angka >= 0.
String? angka(String? v) {
  final n = int.tryParse((v ?? '').replaceAll('.', '').trim());
  return n == null || n < 0 ? 'Isi dengan angka' : null;
}

/// "38.000" atau "38000" -> 38000
int bacaAngka(String s) => int.tryParse(s.replaceAll('.', '').trim()) ?? 0;

/// Notifikasi singkat di bawah layar.
void kabar(BuildContext context, String teks) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

/// Dialog ya/tidak. Mengembalikan true kalau dipilih "ya".
Future<bool> konfirmasi(
  BuildContext context,
  String judul,
  String isi, {
  String ya = 'Ya',
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul, style: Huruf.judul(ctx, 20)),
      content: Text(isi),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ya)),
      ],
    ),
  );
  return hasil == true;
}

/// Tombol "Pilih dari galeri": membuka galeri HP/laptop, mengecilkan foto,
/// mengunggahnya, lalu memberi hasil "foto:{id}" lewat [onDapat].
class TombolGaleri extends StatefulWidget {
  final String umkmId;
  final ValueChanged<String> onDapat;

  const TombolGaleri({super.key, required this.umkmId, required this.onDapat});

  @override
  State<TombolGaleri> createState() => _TombolGaleriState();
}

class _TombolGaleriState extends State<TombolGaleri> {
  bool _mengunggah = false;

  Future<void> _pilih() async {
    setState(() => _mengunggah = true);
    try {
      final hasil = await FotoService.pilihDanUnggah(umkmId: widget.umkmId);
      if (hasil != null) {
        widget.onDapat(hasil);
        if (mounted) kabar(context, 'Foto diunggah');
      }
    } on FotoTerlaluBesar {
      if (mounted) kabar(context, 'Foto terlalu besar. Coba foto lain.');
    } catch (e) {
      debugPrint('galeri: $e');
      if (mounted) {
        kabar(context, 'Gagal mengunggah foto. Periksa koneksi & peran akun.');
      }
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TombolUtama(
      teks: _mengunggah ? 'Mengunggah foto…' : 'Pilih dari galeri',
      ikon: Icons.photo_library_outlined,
      sekunder: true,
      tinggi: 48,
      memuat: _mengunggah,
      onPressed: _mengunggah ? null : _pilih,
    );
  }
}
