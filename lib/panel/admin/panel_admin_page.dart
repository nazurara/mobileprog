import 'package:flutter/material.dart';

import '../../data/keranjang_data.dart';
import '../../services/katalog_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';
import '../penjual/pesanan_masuk_page.dart';
import '../penjual/produk_saya_page.dart';
import 'kelola_akun_page.dart';
import 'kelola_umkm_page.dart';
import 'kelola_voucher_page.dart';
import '../laporan_page.dart';

// =====================================================================
//  PANEL ADMIN
//  Muncul di menu untuk akun dengan peran "admin".
//  Tab: Ringkasan, Pesanan, Produk, UMKM, Akun, Voucher, Laporan.
// =====================================================================

class PanelAdminPage extends StatefulWidget {
  const PanelAdminPage({super.key});

  @override
  State<PanelAdminPage> createState() => _PanelAdminPageState();
}

class _PanelAdminPageState extends State<PanelAdminPage> {
  final _pesanan = PanelPesanan(null);
  final _akun = DaftarAkun();
  int _tab = 0;

  @override
  void dispose() {
    _pesanan.dispose();
    _akun.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            _pesanan,
            _akun,
            KatalogService.instance,
          ]),
          builder: (context, _) {
            final tab = <(IconData, String, int)>[
              (Icons.dashboard_outlined, 'Ringkasan', 0),
              (
                Icons.receipt_long_outlined,
                'Pesanan',
                _pesanan.hitung(StatusPesanan.dibayar),
              ),
              (Icons.inventory_2_outlined, 'Produk', 0),
              (Icons.storefront_outlined, 'UMKM', 0),
              (Icons.people_outline, 'Akun', 0),
              (Icons.confirmation_number_outlined, 'Voucher', 0),
              (Icons.bar_chart_rounded, 'Laporan', 0),
            ];
            final isi = switch (_tab) {
              0 => _Ringkasan(
                pesanan: _pesanan,
                akun: _akun,
                keTab: (t) => setState(() => _tab = t),
              ),
              1 => PesananMasukPage(model: _pesanan, tampilToko: true),
              2 => const ProdukSayaPage(),
              3 => KelolaUmkmPage(akun: _akun),
              4 => KelolaAkunPage(model: _akun),
              5 => const KelolaVoucherPage(),
              _ => LaporanPage(model: _pesanan),
            };

            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 28),
              children: [
                BatasLebar(
                  maks: 1100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PANEL ADMIN', style: Huruf.label(context)),
                      const JudulHalaman(
                        'Warung Minang',
                        sub: 'Kelola UMKM, produk, pesanan, dan akun.',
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
  final PanelPesanan pesanan;
  final DaftarAkun akun;
  final ValueChanged<int> keTab;

  const _Ringkasan({
    required this.pesanan,
    required this.akun,
    required this.keTab,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final kini = DateTime.now();
    final awalBulan = DateTime(kini.year, kini.month);
    final katalog = KatalogService.instance;
    final daftar = pesanan.daftar;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridAngka(
          anak: [
            KartuAngka(
              ikon: Icons.payments_outlined,
              label: 'Pendapatan bulan ini (semua UMKM)',
              nilai: formatRupiah(pesanan.pendapatan(sejak: awalBulan)),
              warna: w.hijau,
            ),
            KartuAngka(
              ikon: Icons.receipt_long_outlined,
              label: 'Total pesanan',
              nilai: '${daftar.length}',
              onTap: () => keTab(1),
            ),
            KartuAngka(
              ikon: Icons.notifications_active_outlined,
              label: 'Menunggu konfirmasi penjual',
              nilai: '${pesanan.hitung(StatusPesanan.dibayar)}',
              warna: Colors.blue.shade700,
              onTap: () => keTab(1),
            ),
            KartuAngka(
              ikon: Icons.people_outline,
              label: 'Akun terdaftar',
              nilai: '${akun.daftar.length}',
              onTap: () => keTab(4),
            ),
          ],
        ),
        if (pesanan.galat != null) ...[
          const SizedBox(height: 12),
          KosongPanel(ikon: Icons.lock_outline, teks: pesanan.galat!),
        ],
        JudulBagianPanel('Penjualan per UMKM'),
        for (final u in katalog.semuaUmkm)
          Builder(
            builder: (context) {
              final milik = daftar.where((p) => p.umkmId == u.id);
              final sah = milik.where(
                (p) =>
                    p.status != StatusPesanan.menunggu &&
                    p.status != StatusPesanan.dibatalkan,
              );
              final proses = milik
                  .where(
                    (p) =>
                        p.status == StatusPesanan.dibayar ||
                        p.status == StatusPesanan.dikemas,
                  )
                  .length;
              final omzet = sah.fold(0, (s, p) => s + p.total);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Kartu(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.nama,
                              style: Huruf.isi(
                                context,
                                14,
                                tebal: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${u.kategori} • ${sah.length} pesanan • $proses perlu diproses',
                              style: Huruf.isi(
                                context,
                                12,
                                warna: w.teksLembut,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatRupiah(omzet),
                        style: Huruf.isi(
                          context,
                          14.5,
                          warna: w.aksen,
                          tebal: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
