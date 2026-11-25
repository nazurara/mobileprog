import 'package:flutter/material.dart';

import '../../data/dummy_data.dart' show produkById;
import '../../data/ulasan_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../../widgets/ulasan_widgets.dart' show KartuUlasan;
import '../komponen_panel.dart';

// =====================================================================
//  ULASAN TOKO (panel penjual, Fase C)
//  Ulasan asli dari pembeli untuk produk toko ini. Penjual bisa
//  membalas; balasannya tampil di halaman produk dan pembeli dapat
//  notifikasi.
// =====================================================================

class UlasanTokoPage extends StatefulWidget {
  final String umkmId;

  const UlasanTokoPage({super.key, required this.umkmId});

  /// Jumlah ulasan yang belum dibalas (untuk badge tab).
  static int belumDibalas(String umkmId) => UlasanModel.instance
      .ulasanToko(umkmId)
      .where((u) => !u.sudahDibalas)
      .length;

  @override
  State<UlasanTokoPage> createState() => _UlasanTokoPageState();
}

class _UlasanTokoPageState extends State<UlasanTokoPage> {
  bool _belumSaja = true;

  Future<void> _balas(Ulasan u) async {
    final c = TextEditingController(text: u.balasan);
    final teks = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              0,
              22,
              18 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.sudahDibalas ? 'Ubah balasan' : 'Balas ulasan',
                  style: Huruf.judul(ctx, 22),
                ),
                const SizedBox(height: 6),
                Text(
                  '${u.nama} • ${u.bintang}★${u.komentar.isEmpty ? '' : ' • "${u.komentar}"'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Huruf.isi(ctx, 12.5, warna: w.teksLembut),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: c,
                  autofocus: true,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    hintText: 'Terima kasih sudah berbelanja, sanak…',
                  ),
                ),
                const SizedBox(height: 8),
                TombolUtama(
                  teks: 'Kirim balasan',
                  ikon: Icons.send_rounded,
                  onPressed: () => Navigator.pop(ctx, c.text.trim()),
                ),
              ],
            ),
          ),
        );
      },
    );
    c.dispose();
    if (teks == null || teks.isEmpty) return;
    try {
      await UlasanModel.instance.balas(u, teks);
      if (mounted) kabar(context, 'Balasan terkirim');
    } catch (_) {
      if (mounted) kabar(context, 'Gagal mengirim. Periksa peran akunmu.');
    }
  }

  Future<void> _hapusBalasan(Ulasan u) async {
    if (!await konfirmasi(
      context,
      'Hapus balasan?',
      'Balasanmu untuk ulasan ${u.nama} akan dihapus.',
      ya: 'Hapus',
    )) {
      return;
    }
    try {
      await UlasanModel.instance.hapusBalasan(u);
      if (mounted) kabar(context, 'Balasan dihapus');
    } catch (_) {
      if (mounted) kabar(context, 'Gagal menghapus balasan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: UlasanModel.instance,
      builder: (context, _) {
        final semua = UlasanModel.instance.ulasanToko(widget.umkmId);
        final belum = semua.where((u) => !u.sudahDibalas).toList();
        final tampil = _belumSaja ? belum : semua;
        final rata = semua.isEmpty
            ? 0.0
            : semua.fold<int>(0, (s, u) => s + u.bintang) / semua.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridAngka(
              anak: [
                KartuAngka(
                  ikon: Icons.star_rounded,
                  label: 'Rata-rata dari pembeli',
                  nilai: semua.isEmpty
                      ? '-'
                      : rata.toStringAsFixed(1).replaceAll('.', ','),
                ),
                KartuAngka(
                  ikon: Icons.reviews_outlined,
                  label: 'Ulasan masuk',
                  nilai: '${semua.length}',
                ),
                KartuAngka(
                  ikon: Icons.mark_chat_unread_outlined,
                  label: 'Belum dibalas',
                  nilai: '${belum.length}',
                  warna: belum.isNotEmpty ? w.emas : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                ChipPilih(
                  label: 'Belum dibalas (${belum.length})',
                  aktif: _belumSaja,
                  onTap: () => setState(() => _belumSaja = true),
                ),
                ChipPilih(
                  label: 'Semua (${semua.length})',
                  aktif: !_belumSaja,
                  onTap: () => setState(() => _belumSaja = false),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (tampil.isEmpty)
              KosongPanel(
                ikon: Icons.reviews_outlined,
                teks: _belumSaja && semua.isNotEmpty
                    ? 'Semua ulasan sudah dibalas. Mantap!'
                    : 'Belum ada ulasan dari pembeli.',
              )
            else
              for (var i = 0; i < tampil.length; i++)
                MunculPelan(
                  key: ValueKey('${tampil[i].id}|$_belumSaja'),
                  jeda: (i * 40).clamp(0, 240),
                  child: KartuUlasan(
                    ulasan: tampil[i],
                    atas: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          if (produkById(tampil[i].produkId) != null) ...[
                            FotoProduk(
                              produk: produkById(tampil[i].produkId)!,
                              ukuran: 30,
                              sudut: 8,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              produkById(tampil[i].produkId)?.nama ??
                                  'Produk #${tampil[i].produkId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Huruf.isi(
                                context,
                                12.5,
                                warna: w.teksLembut,
                                tebal: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (tampil[i].noPesanan != null)
                            Text(
                              tampil[i].noPesanan!,
                              style: Huruf.isi(
                                context,
                                11,
                                warna: w.teksLembut,
                              ),
                            ),
                        ],
                      ),
                    ),
                    bawah: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (tampil[i].sudahDibalas)
                          Padding(
                            padding: const EdgeInsets.only(top: 10, right: 6),
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red.shade400,
                              ),
                              onPressed: () => _hapusBalasan(tampil[i]),
                              child: const Text('Hapus balasan'),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Tekan(
                            onTap: () => _balas(tampil[i]),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tampil[i].sudahDibalas
                                    ? w.lembut
                                    : w.aksen,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tampil[i].sudahDibalas
                                        ? Icons.edit_outlined
                                        : Icons.reply_rounded,
                                    size: 17,
                                    color: tampil[i].sudahDibalas
                                        ? w.aksen
                                        : Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    tampil[i].sudahDibalas
                                        ? 'Ubah balasan'
                                        : 'Balas',
                                    style: Huruf.isi(
                                      context,
                                      13,
                                      warna: tampil[i].sudahDibalas
                                          ? w.aksen
                                          : Colors.white,
                                      tebal: FontWeight.w700,
                                    ),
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
          ],
        );
      },
    );
  }
}
