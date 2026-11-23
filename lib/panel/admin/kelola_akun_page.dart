import 'package:flutter/material.dart';

import '../../data/umkm_data.dart';
import '../../services/auth_service.dart';
import '../../services/katalog_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';

// =====================================================================
//  KELOLA AKUN (admin)
//  Menjadikan akun "penjual" untuk UMKM tertentu, atau "admin".
//  Akun baru muncul di sini setelah pemiliknya masuk sekali.
// =====================================================================

const Map<String, String> _labelPeran = {
  'pembeli': 'Pembeli',
  'penjual': 'Penjual',
  'admin': 'Admin',
};

class KelolaAkunPage extends StatefulWidget {
  final DaftarAkun model;
  const KelolaAkunPage({super.key, required this.model});

  @override
  State<KelolaAkunPage> createState() => _KelolaAkunPageState();
}

class _KelolaAkunPageState extends State<KelolaAkunPage> {
  String _cari = '';
  String? _peran;

  Future<void> _ubah(InfoAkun a) async {
    final hasil = await showModalBottomSheet<(String, String?)>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _LembarPeran(akun: a),
    );
    if (hasil == null || !mounted) return;
    if (a.uid == AuthService.instance.uid && hasil.$1 != 'admin') {
      final ya = await konfirmasi(
        context,
        'Lepas peran admin?',
        'Kamu tidak akan bisa membuka Panel admin lagi dari akun ini.',
        ya: 'Lanjutkan',
      );
      if (!ya || !mounted) return;
    }
    try {
      await DaftarAkun.aturPeran(a.uid, hasil.$1, umkmId: hasil.$2);
      if (mounted) {
        kabar(context, 'Peran ${a.nama.isEmpty ? a.email : a.nama} diperbarui');
      }
    } catch (_) {
      if (mounted) kabar(context, 'Gagal menyimpan peran.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.model, KatalogService.instance]),
      builder: (context, _) {
        final kata = _cari.toLowerCase();
        final daftar = widget.model.daftar.where((a) {
          if (_peran != null && a.peran != _peran) return false;
          return kata.isEmpty ||
              a.nama.toLowerCase().contains(kata) ||
              a.email.toLowerCase().contains(kata);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Kartu(
              warna: w.lembut,
              padding: const EdgeInsets.all(14),
              child: Text(
                'Akun muncul di sini setelah pemiliknya masuk ke aplikasi sekali. '
                'Untuk menjadikan seseorang penjual: minta dia daftar & masuk, lalu atur perannya di sini.',
                style: Huruf.isi(context, 12.5, tinggi: 1.45),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _cari = v.trim()),
              decoration: InputDecoration(
                hintText: 'Cari nama atau email',
                prefixIcon: Icon(Icons.search_rounded, color: w.teksLembut),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChipPilih(
                  label: 'Semua',
                  aktif: _peran == null,
                  onTap: () => setState(() => _peran = null),
                ),
                for (final e in _labelPeran.entries)
                  ChipPilih(
                    label:
                        '${e.value} (${widget.model.daftar.where((a) => a.peran == e.key).length})',
                    aktif: _peran == e.key,
                    onTap: () => setState(() => _peran = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (widget.model.memuat)
              const Center(child: CircularProgressIndicator())
            else if (daftar.isEmpty)
              const KosongPanel(
                ikon: Icons.people_outline,
                teks: 'Tidak ada akun.',
              )
            else
              for (final a in daftar)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Kartu(
                    onTap: () => _ubah(a),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: w.lembut,
                          child: Text(
                            (a.nama.isNotEmpty ? a.nama : a.email).isEmpty
                                ? '?'
                                : (a.nama.isNotEmpty ? a.nama : a.email)[0]
                                      .toUpperCase(),
                            style: Huruf.isi(
                              context,
                              15,
                              warna: w.aksen,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.nama.isEmpty ? '(tanpa nama)' : a.nama,
                                style: Huruf.isi(
                                  context,
                                  14,
                                  tebal: FontWeight.w700,
                                ),
                              ),
                              Text(
                                a.email.isEmpty ? a.uid : a.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Huruf.isi(
                                  context,
                                  12,
                                  warna: w.teksLembut,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: a.peran == 'pembeli'
                                    ? w.lembut
                                    : w.aksen,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _labelPeran[a.peran] ?? a.peran,
                                style: Huruf.isi(
                                  context,
                                  11.5,
                                  warna: a.peran == 'pembeli'
                                      ? w.teks
                                      : Colors.white,
                                  tebal: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (a.peran == 'penjual' && a.umkmId.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  umkmById(a.umkmId).nama,
                                  style: Huruf.isi(
                                    context,
                                    11,
                                    warna: w.teksLembut,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _LembarPeran extends StatefulWidget {
  final InfoAkun akun;
  const _LembarPeran({required this.akun});

  @override
  State<_LembarPeran> createState() => _LembarPeranState();
}

class _LembarPeranState extends State<_LembarPeran> {
  late String _peran = _labelPeran.containsKey(widget.akun.peran)
      ? widget.akun.peran
      : 'pembeli';
  late String? _umkm = widget.akun.umkmId.isEmpty ? null : widget.akun.umkmId;

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final a = widget.akun;
    final umkm = KatalogService.instance.semuaUmkm;
    final bisaSimpan = _peran != 'penjual' || _umkm != null;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              a.nama.isEmpty ? a.email : a.nama,
              style: Huruf.judul(context, 22),
            ),
            Text(a.email, style: Huruf.isi(context, 12.5, warna: w.teksLembut)),
            const SizedBox(height: 16),
            Text(
              'Peran',
              style: Huruf.isi(context, 13, tebal: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final e in _labelPeran.entries)
                  ChipPilih(
                    label: e.value,
                    aktif: _peran == e.key,
                    onTap: () => setState(() => _peran = e.key),
                  ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              child: _peran != 'penjual'
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mengelola UMKM',
                            style: Huruf.isi(
                              context,
                              13,
                              tebal: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final u in umkm)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Tekan(
                                onTap: () => setState(() => _umkm = u.id),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _umkm == u.id ? w.lembut : w.kartu,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _umkm == u.id ? w.aksen : w.garis,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${u.nama}  •  ${u.kategori}',
                                          style: Huruf.isi(
                                            context,
                                            13.5,
                                            tebal: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (_umkm == u.id)
                                        Icon(
                                          Icons.check_circle,
                                          color: w.aksen,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 18),
            TombolUtama(
              teks: 'Simpan peran',
              onPressed: bisaSimpan
                  ? () => Navigator.pop(context, (_peran, _umkm))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
