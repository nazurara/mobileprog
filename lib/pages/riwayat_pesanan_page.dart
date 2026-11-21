import 'package:flutter/material.dart';

import '../data/keranjang_data.dart';
import '../data/ulasan_data.dart';
import '../data/umkm_data.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'app_shell.dart' show TabToko, bukaTab;
import 'lacak_pesanan_page.dart';

// =====================================================================
//  PESANAN AMBO (riwayat pesanan pembeli)
//  Satu kartu = satu kiriman dari satu UMKM. Status diperbarui
//  penjual secara real-time.
// =====================================================================

class _Filter {
  final String label;
  final bool Function(Pesanan) cocok;
  const _Filter(this.label, this.cocok);
}

final List<_Filter> _daftarFilter = [
  _Filter('Semua', (_) => true),
  _Filter('Belum bayar', (p) => p.status == StatusPesanan.menunggu),
  _Filter(
    'Diproses',
    (p) =>
        p.status == StatusPesanan.dibayar || p.status == StatusPesanan.dikemas,
  ),
  _Filter('Dikirim', (p) => p.status == StatusPesanan.dikirim),
  _Filter('Selesai', (p) => p.status == StatusPesanan.selesai),
  _Filter('Dibatalkan', (p) => p.status == StatusPesanan.dibatalkan),
];

class PesananSayaPage extends StatefulWidget {
  /// Tab filter awal: 0 Semua, 1 Belum bayar, 2 Diproses, 3 Dikirim,
  /// 4 Selesai, 5 Dibatalkan.
  final int filterAwal;

  const PesananSayaPage({super.key, this.filterAwal = 0});

  @override
  State<PesananSayaPage> createState() => _PesananSayaPageState();
}

class _PesananSayaPageState extends State<PesananSayaPage> {
  late int _filter = widget.filterAwal.clamp(0, _daftarFilter.length - 1);

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tepi = context.tepi;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            PesananModel.instance,
            UlasanModel.instance,
          ]),
          builder: (context, _) {
            final model = PesananModel.instance;
            final semua = model.daftar;
            final daftar = semua.where(_daftarFilter[_filter].cocok).toList();

            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              children: [
                BatasLebar(
                  maks: 900,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const JudulHalaman(
                        'Pesanan ambo',
                        sub: 'Semua oleh-oleh yang sudah sanak pesan.',
                      ),
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < _daftarFilter.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _ChipFilter(
                                  label: _daftarFilter[i].label,
                                  jumlah: i == 0
                                      ? 0
                                      : semua
                                            .where(_daftarFilter[i].cocok)
                                            .length,
                                  aktif: i == _filter,
                                  onTap: () => setState(() => _filter = i),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (model.memuat && semua.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (daftar.isEmpty)
                        _Kosong(semuaKosong: semua.isEmpty)
                      else
                        for (var i = 0; i < daftar.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: MunculPelan(
                              key: ValueKey('${daftar[i].id}-$_filter'),
                              jeda: (i % 8) * 50,
                              child: _KartuPesanan(pesanan: daftar[i]),
                            ),
                          ),
                      if (daftar.isNotEmpty)
                        Center(
                          child: Text(
                            'Status diperbarui langsung oleh UMKM.',
                            style: Huruf.isi(context, 12, warna: w.teksLembut),
                          ),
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

class _ChipFilter extends StatelessWidget {
  final String label;
  final int jumlah;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipFilter({
    required this.label,
    required this.jumlah,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: aktif ? w.aksen : w.lembut,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          jumlah > 0 ? '$label ($jumlah)' : label,
          style: Huruf.isi(
            context,
            12.5,
            warna: aktif ? Colors.white : w.teks,
            tebal: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _KartuPesanan extends StatelessWidget {
  final Pesanan pesanan;
  const _KartuPesanan({required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final umkm = umkmById(p.umkmId);
    final b = p.barang.first;
    final warna = warnaStatus(p.status);
    final perluUlasan =
        p.status == StatusPesanan.selesai &&
        p.barang.any(
          (x) => UlasanModel.instance.ulasanDari(p.no, x.produk.id) == null,
        );

    void buka() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LacakPesananPage(pesanan: p)),
    );

    final aksi = switch (p.status) {
      StatusPesanan.menunggu => 'Bayar sekarang',
      StatusPesanan.dikirim => 'Lacak paket',
      StatusPesanan.selesai => perluUlasan ? 'Beri ulasan' : 'Lihat detail',
      _ => 'Lihat detail',
    };

    return Kartu(
      onTap: buka,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storefront_outlined, size: 18, color: w.aksen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  umkm.nama,
                  style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  labelStatus(p.status),
                  style: Huruf.isi(
                    context,
                    11,
                    warna: warna,
                    tebal: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Divider(height: 22, color: w.garis),
          Row(
            children: [
              FotoProduk(produk: b.produk, ukuran: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.produk.nama,
                      style: Huruf.isi(context, 14, tebal: FontWeight.w600),
                    ),
                    Text(
                      '${b.varian.label} × ${b.jumlah}'
                      '${p.barang.length > 1 ? '  •  +${p.barang.length - 1} barang lain' : ''}',
                      style: Huruf.isi(context, 12, warna: w.teksLembut),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatTanggal(p.waktu)}  •  No. ${p.no}',
                      style: Huruf.isi(context, 11, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                    children: [
                      const TextSpan(text: 'Total  '),
                      TextSpan(
                        text: formatRupiah(p.total),
                        style: Huruf.isi(
                          context,
                          16,
                          warna: w.aksen,
                          tebal: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: TombolUtama(
                  teks: aksi,
                  tinggi: 40,
                  sekunder: aksi == 'Lihat detail',
                  onPressed: buka,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  final bool semuaKosong;
  const _Kosong({required this.semuaKosong});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: w.lembut,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 44,
                color: w.aksen,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              semuaKosong ? 'Belum ada pesanan' : 'Tidak ada pesanan di sini',
              style: Huruf.judul(context, 22),
            ),
            const SizedBox(height: 6),
            Text(
              semuaKosong
                  ? 'Yuk, pilih oleh-oleh pertamamu.'
                  : 'Coba pilih filter lain.',
              style: Huruf.isi(context, 13.5, warna: w.teksLembut),
            ),
            if (semuaKosong) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: TombolUtama(
                  teks: 'Jelajahi oleh-oleh',
                  ikonAkhir: Icons.arrow_forward_rounded,
                  onPressed: () => bukaTab(context, TabToko.jelajah),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
