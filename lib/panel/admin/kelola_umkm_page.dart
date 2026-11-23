import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/umkm_data.dart';
import '../../models/umkm.dart';
import '../../services/katalog_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gambar.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';
import '../penjual/atur_toko_page.dart';

// =====================================================================
//  KELOLA UMKM (admin): aktif/nonaktif, ubah profil, tambah toko
// =====================================================================

class KelolaUmkmPage extends StatelessWidget {
  final DaftarAkun akun;
  const KelolaUmkmPage({super.key, required this.akun});

  Future<void> _ubahAktif(BuildContext context, Umkm u, bool aktif) async {
    try {
      await FirebaseFirestore.instance.collection('umkm').doc(u.id).update({
        'aktif': aktif,
      });
      if (context.mounted) {
        kabar(
          context,
          aktif ? '${u.nama} diaktifkan' : '${u.nama} disembunyikan',
        );
      }
    } catch (_) {
      if (context.mounted) kabar(context, 'Gagal menyimpan.');
    }
  }

  void _atur(BuildContext context, [Umkm? u]) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AturTokoPage(umkm: u, admin: true, halamanSendiri: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: Listenable.merge([KatalogService.instance, akun]),
      builder: (context, _) {
        final daftar = KatalogService.instance.semuaUmkm;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${daftar.length} UMKM  •  ${daftar.where((u) => u.aktif).length} aktif',
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: TombolUtama(
                    teks: 'UMKM baru',
                    ikon: Icons.add_rounded,
                    onPressed: () => _atur(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) {
                final kolom = c.maxWidth >= 900 ? 2 : 1;
                final lebar = (c.maxWidth - 12 * (kolom - 1)) / kolom;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final u in daftar)
                      SizedBox(
                        width: lebar,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: u.aktif ? 1 : 0.6,
                          child: Kartu(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: SizedBox(
                                    width: 64,
                                    height: 64,
                                    child: Gambar(
                                      u.foto,
                                      cadangan: Container(
                                        color: w.lembut,
                                        child: Icon(
                                          Icons.storefront_outlined,
                                          color: w.aksen,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        u.nama,
                                        style: Huruf.isi(
                                          context,
                                          14.5,
                                          tebal: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${u.kategori} • ${u.kota}',
                                        style: Huruf.isi(
                                          context,
                                          12,
                                          warna: w.teksLembut,
                                        ),
                                      ),
                                      Text(
                                        '${produkUmkm(u.id).length} produk aktif  •  '
                                        '${akun.daftar.where((a) => a.peran == 'penjual' && a.umkmId == u.id).length} penjual',
                                        style: Huruf.isi(
                                          context,
                                          11.5,
                                          warna: w.teksLembut,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Tooltip(
                                      message: u.aktif
                                          ? 'Aktif'
                                          : 'Disembunyikan',
                                      child: Switch(
                                        value: u.aktif,
                                        onChanged: (v) =>
                                            _ubahAktif(context, u, v),
                                      ),
                                    ),
                                    Tekan(
                                      tooltip: 'Ubah',
                                      onTap: () => _atur(context, u),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Icon(
                                          Icons.edit_note_rounded,
                                          color: w.aksen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}
