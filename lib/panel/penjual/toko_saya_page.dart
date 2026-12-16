import 'package:flutter/material.dart';

import '../../data/keranjang_data.dart';
import '../../data/ulasan_data.dart';
import '../../data/umkm_data.dart';
import '../../services/katalog_service.dart';
import '../../services/profil_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';
import 'atur_toko_page.dart';
import 'chat_penjual_page.dart';
import 'pesanan_masuk_page.dart';
import 'produk_saya_page.dart';
import 'ulasan_toko_page.dart';
import '../laporan_page.dart';

// =====================================================================
//  TOKO SAYA (panel penjual)
//  Muncul di menu untuk akun dengan peran "penjual" + umkmId.
//  Tab: Ringkasan, Pesanan, Produk, Chat, Ulasan, Laporan, Toko.
// =====================================================================

class TokoSayaPage extends StatefulWidget {
  const TokoSayaPage({super.key});

  @override
  State<TokoSayaPage> createState() => _TokoSayaPageState();
}

class _TokoSayaPageState extends State<TokoSayaPage> {
  PanelPesanan? _pesanan;
  PanelChat? _chat;
  String? _umkmId;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    ProfilService.instance.addListener(_cekToko);
    _cekToko();
  }

  /// Pasang ulang pendengar kalau akun / UMKM berganti.
  void _cekToko() {
    final id = ProfilService.instance.umkmId;
    if (id == _umkmId) return;
    _pesanan?.dispose();
    _chat?.dispose();
    _umkmId = id;
    _pesanan = id == null ? null : PanelPesanan(id);
    _chat = id == null ? null : PanelChat(id);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ProfilService.instance.removeListener(_cekToko);
    _pesanan?.dispose();
    _chat?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;
    final id = _umkmId;
    final pesanan = _pesanan;
    final chat = _chat;

    if (id == null || pesanan == null || chat == null) {
      return const Scaffold(
        body: SafeArea(
          child: KosongPanel(
            ikon: Icons.storefront_outlined,
            teks: 'Akun ini belum terhubung ke UMKM mana pun.\nMinta admin mengatur tokomu.',
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            pesanan,
            chat,
            KatalogService.instance,
            UlasanModel.instance,
          ]),
          builder: (context, _) {
            final umkm = umkmById(id);
            final tab = <(IconData, String, int)>[
              (Icons.dashboard_outlined, 'Ringkasan', 0),
              (
                Icons.receipt_long_outlined,
                'Pesanan',
                pesanan.hitung(StatusPesanan.dibayar),
              ),
              (Icons.inventory_2_outlined, 'Produk', 0),
              (
                Icons.chat_bubble_outline_rounded,
                'Chat',
                chat.totalBelumDibaca,
              ),
              (
                Icons.reviews_outlined,
                'Ulasan',
                UlasanTokoPage.belumDibalas(id),
              ),
              (Icons.bar_chart_rounded, 'Laporan', 0),
              (Icons.store_mall_directory_outlined, 'Toko', 0),
            ];

            final isi = switch (_tab) {
              0 => _Ringkasan(
                umkmId: id,
                pesanan: pesanan,
                chat: chat,
                keTab: (t) => setState(() => _tab = t),
              ),
              1 => PesananMasukPage(model: pesanan),
              2 => ProdukSayaPage(umkmId: id),
              3 => ChatPenjualPage(model: chat),
              4 => UlasanTokoPage(umkmId: id),
              5 => LaporanPage(model: pesanan, umkmId: id),
              _ => AturTokoPage(key: ValueKey(id), umkm: umkm),
            };

            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 28),
              children: [
                BatasLebar(
                  maks: 1100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOKO SAYA', style: Huruf.label(context)),
                      JudulHalaman(
                        umkm.nama,
                        sub: umkm.keterangan,
                        tombolKembali: false,
                      ),
                      const SizedBox(height: 12),
                      TabPanel(
                        tab: tab,
                        terpilih: _tab,
                        onPilih: (t) => setState(() => _tab = t),
                      ),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: KeyedSubtree(key: ValueKey(_tab), child: isi),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  final String umkmId;
  final PanelPesanan pesanan;
  final PanelChat chat;
  final ValueChanged<int> keTab;

  const _Ringkasan({
    required this.umkmId,
    required this.pesanan,
    required this.chat,
    required this.keTab,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final kini = DateTime.now();
    final awalBulan = DateTime(kini.year, kini.month);
    final produk = KatalogService.instance.semuaProduk
        .where((p) => p.umkmId == umkmId)
        .toList();
    final menipis = produk.where((p) => p.aktif && p.stok <= 5).toList();
    final terbaru = pesanan.daftar.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridAngka(
          anak: [
            KartuAngka(
              ikon: Icons.notifications_active_outlined,
              label: 'Perlu dikonfirmasi',
              nilai: '${pesanan.hitung(StatusPesanan.dibayar)}',
              warna: Colors.blue.shade700,
              onTap: () => keTab(1),
            ),
            KartuAngka(
              ikon: Icons.inventory_2_outlined,
              label: 'Perlu dikirim',
              nilai: '${pesanan.hitung(StatusPesanan.dikemas)}',
              warna: Colors.teal.shade700,
              onTap: () => keTab(1),
            ),
            KartuAngka(
              ikon: Icons.payments_outlined,
              label: 'Pendapatan bulan ini',
              nilai: formatRupiah(
                pesanan.pendapatan(sejak: awalBulan, toko: true),
              ),
              warna: w.hijau,
            ),
            KartuAngka(
              ikon: Icons.chat_bubble_outline_rounded,
              label: 'Chat belum dibaca',
              nilai: '${chat.totalBelumDibaca}',
              onTap: () => keTab(3),
            ),
          ],
        ),
        if (menipis.isNotEmpty) ...[
          JudulBagianPanel('Stok menipis'),
          for (final p in menipis)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Kartu(
                onTap: () => keTab(2),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    FotoProduk(produk: p, ukuran: 44, sudut: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        p.nama,
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w600),
                      ),
                    ),
                    Text(
                      p.stok == 0 ? 'Habis' : 'Sisa ${p.stok}',
                      style: Huruf.isi(
                        context,
                        13,
                        warna: Colors.orange.shade800,
                        tebal: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        JudulBagianPanel(
          'Pesanan terbaru',
          aksi: TextButton(
            onPressed: () => keTab(1),
            child: const Text('Lihat semua'),
          ),
        ),
        if (pesanan.memuat)
          const Center(child: CircularProgressIndicator())
        else if (pesanan.galat != null)
          KosongPanel(ikon: Icons.lock_outline, teks: pesanan.galat!)
        else if (terbaru.isEmpty)
          const KosongPanel(
            ikon: Icons.inbox_outlined,
            teks: 'Belum ada pesanan.',
          )
        else
          for (final p in terbaru)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Kartu(
                onTap: () => bukaDetailPesananPanel(context, p),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.namaPembeli.isEmpty
                                ? p.alamat.nama
                                : p.namaPembeli,
                            style: Huruf.isi(
                              context,
                              14,
                              tebal: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${p.jumlahBarang} barang  •  ${formatRupiah(p.total)}',
                            style: Huruf.isi(context, 12, warna: w.teksLembut),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      labelStatusPendek(p.status),
                      style: Huruf.isi(
                        context,
                        12,
                        warna: warnaStatus(p.status),
                        tebal: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
