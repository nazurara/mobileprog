import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/dummy_data.dart' show produkById;
import '../../data/keranjang_data.dart';
import '../../data/umkm_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';
import 'chat_penjual_page.dart';

// =====================================================================
//  PESANAN MASUK (dipakai panel penjual & admin)
//  Alur penjual:
//    Perlu dikonfirmasi -> [Konfirmasi & kemas] (stok berkurang)
//    Dikemas            -> [Kirim] isi no. resi
//    Dikirim            -> menunggu pembeli menekan "Pesanan diterima"
//                          (atau [Tandai sampai])
// =====================================================================

const List<(String, StatusPesanan?)> _filterStatus = [
  ('Semua', null),
  ('Perlu dikonfirmasi', StatusPesanan.dibayar),
  ('Dikemas', StatusPesanan.dikemas),
  ('Dikirim', StatusPesanan.dikirim),
  ('Belum bayar', StatusPesanan.menunggu),
  ('Selesai', StatusPesanan.selesai),
  ('Dibatalkan', StatusPesanan.dibatalkan),
];

class PesananMasukPage extends StatefulWidget {
  final PanelPesanan model;

  /// true = tampilkan nama UMKM di tiap kartu (panel admin).
  final bool tampilToko;

  const PesananMasukPage({
    super.key,
    required this.model,
    this.tampilToko = false,
  });

  @override
  State<PesananMasukPage> createState() => _PesananMasukPageState();
}

class _PesananMasukPageState extends State<PesananMasukPage> {
  int _filter = 1; // mulai dari yang perlu dikonfirmasi
  String _cari = '';

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final m = widget.model;
        final status = _filterStatus[_filter].$2;
        final kata = _cari.toLowerCase();
        final daftar = m.daftar.where((p) {
          if (status != null && p.status != status) return false;
          if (kata.isEmpty) return true;
          return p.no.toLowerCase().contains(kata) ||
              p.namaPembeli.toLowerCase().contains(kata) ||
              p.alamat.nama.toLowerCase().contains(kata) ||
              umkmById(p.umkmId).nama.toLowerCase().contains(kata);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              onChanged: (v) => setState(() => _cari = v.trim()),
              decoration: InputDecoration(
                hintText: 'Cari no. pesanan atau nama pembeli',
                prefixIcon: Icon(Icons.search_rounded, color: w.teksLembut),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _filterStatus.length; i++)
                  ChipPilih(
                    label: _filterStatus[i].$2 == null
                        ? _filterStatus[i].$1
                        : '${_filterStatus[i].$1} (${m.hitung(_filterStatus[i].$2!)})',
                    aktif: i == _filter,
                    onTap: () => setState(() => _filter = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (m.memuat)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (m.galat != null)
              KosongPanel(ikon: Icons.lock_outline, teks: m.galat!)
            else if (daftar.isEmpty)
              const KosongPanel(
                ikon: Icons.inbox_outlined,
                teks: 'Belum ada pesanan di sini.',
              )
            else
              for (var i = 0; i < daftar.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MunculPelan(
                    key: ValueKey('${daftar[i].id}-$_filter'),
                    jeda: (i % 8) * 40,
                    child: _KartuPesananPanel(
                      pesanan: daftar[i],
                      tampilToko: widget.tampilToko,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _KartuPesananPanel extends StatelessWidget {
  final Pesanan pesanan;
  final bool tampilToko;

  const _KartuPesananPanel({required this.pesanan, required this.tampilToko});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final warna = warnaStatus(p.status);

    return Kartu(
      onTap: () => bukaDetailPesananPanel(context, p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.namaPembeli.isEmpty ? p.alamat.nama : p.namaPembeli,
                      style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                    ),
                    Text(
                      [
                        'No. ${p.no}',
                        formatTanggal(p.waktu),
                        if (tampilToko) umkmById(p.umkmId).nama,
                      ].join('  •  '),
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                  ],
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
                  labelStatusPendek(p.status),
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
          Divider(height: 20, color: w.garis),
          for (final b in p.barang)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  FotoProduk(produk: b.produk, ukuran: 40, sudut: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${b.produk.nama} • ${b.varian.label}',
                      style: Huruf.isi(context, 13),
                    ),
                  ),
                  Text(
                    '× ${b.jumlah}',
                    style: Huruf.isi(context, 13, tebal: FontWeight.w700),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${p.kurir}  •  ${p.metodeBayar}',
                  style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                ),
              ),
              Text(
                formatRupiah(p.total),
                style: Huruf.isi(
                  context,
                  15,
                  warna: w.aksen,
                  tebal: FontWeight.w800,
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
//  DETAIL + AKSI PESANAN
// ---------------------------------------------------------------------

Future<void> bukaDetailPesananPanel(BuildContext context, Pesanan pesanan) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _DetailPesanan(pesanan: pesanan),
  );
}

class _DetailPesanan extends StatefulWidget {
  final Pesanan pesanan;
  const _DetailPesanan({required this.pesanan});

  @override
  State<_DetailPesanan> createState() => _DetailPesananState();
}

class _DetailPesananState extends State<_DetailPesanan> {
  bool _memproses = false;

  Future<void> _jalankan(Future<void> Function() aksi, String berhasil) async {
    setState(() => _memproses = true);
    try {
      await aksi();
      if (!mounted) return;
      Navigator.pop(context);
      kabar(context, berhasil);
    } catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      kabar(context, 'Gagal: periksa koneksi dan peran akunmu.');
    }
  }

  Future<void> _kirim(Pesanan p) async {
    final umkm = umkmById(p.umkmId);
    final kota = umkm.kota.replaceAll(' ', '').toUpperCase();
    final saran =
        'WM-${kota.length >= 3 ? kota.substring(0, 3) : kota}-'
        '${DateTime.now().millisecondsSinceEpoch % 100000000}';
    final c = TextEditingController(text: saran);
    final resi = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kirim pesanan', style: Huruf.judul(ctx, 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Isi nomor resi dari ekspedisi (${p.kurir}).',
              style: Huruf.isi(ctx, 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              decoration: const InputDecoration(hintText: 'No. resi'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    c.dispose();
    if (resi == null || resi.isEmpty) return;
    await _jalankan(
      () => PesananService.ubahStatus(
        p,
        StatusPesanan.dikirim,
        ket: 'Diserahkan ke kurir ${kurirDariNama(p.kurir).nama}',
        resi: resi,
      ),
      'Pesanan ditandai dikirim',
    );
  }

  Future<void> _batalkan(Pesanan p) async {
    final c = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan pesanan?', style: Huruf.judul(ctx, 20)),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
            hintText: 'Alasan, mis. stok habis',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              ctx,
              c.text.trim().isEmpty ? 'Dibatalkan penjual' : c.text.trim(),
            ),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    c.dispose();
    if (alasan == null) return;
    await _jalankan(
      () => PesananService.batalkan(p, ket: alasan),
      p.perluRefund
          ? 'Pesanan dibatalkan. Dana ${formatRupiah(p.total)} dikembalikan ke pembeli.'
          : 'Pesanan dibatalkan',
    );
  }

  List<Widget> _aksi(Pesanan p) {
    Widget tombol(String teks, VoidCallback aksi, {bool sekunder = false}) =>
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TombolUtama(
            teks: teks,
            sekunder: sekunder,
            memuat: _memproses && !sekunder,
            onPressed: _memproses ? null : aksi,
          ),
        );

    switch (p.status) {
      case StatusPesanan.menunggu:
        return [tombol('Batalkan pesanan', () => _batalkan(p), sekunder: true)];
      case StatusPesanan.dibayar:
        return [
          tombol(
            'Konfirmasi & kemas',
            () => _jalankan(
              () => PesananService.konfirmasi(p),
              'Pesanan dikonfirmasi. Stok diperbarui.',
            ),
          ),
          tombol('Tolak / batalkan', () => _batalkan(p), sekunder: true),
        ];
      case StatusPesanan.dikemas:
        return [
          tombol('Kirim (isi no. resi)', () => _kirim(p)),
          tombol('Batalkan pesanan', () => _batalkan(p), sekunder: true),
        ];
      case StatusPesanan.dikirim:
        return [
          tombol(
            'Tandai sudah sampai',
            () => _jalankan(
              () => PesananService.ubahStatus(
                p,
                StatusPesanan.selesai,
                ket: 'Ditandai sampai oleh penjual',
              ),
              'Pesanan selesai',
            ),
            sekunder: true,
          ),
        ];
      case StatusPesanan.selesai:
      case StatusPesanan.dibatalkan:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = widget.pesanan;
    final umkm = umkmById(p.umkmId);
    final a = p.alamat;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pesanan ${p.no}', style: Huruf.judul(context, 22)),
            const SizedBox(height: 4),
            Text(
              '${umkm.nama}  •  ${formatTanggal(p.waktu)}',
              style: Huruf.isi(context, 12.5, warna: w.teksLembut),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: warnaStatus(p.status).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                labelStatus(p.status),
                style: Huruf.isi(
                  context,
                  12,
                  warna: warnaStatus(p.status),
                  tebal: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Kartu(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kirim ke',
                    style: Huruf.isi(context, 12, warna: w.teksLembut),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${a.nama}  •  ${a.telp}',
                          style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                        ),
                      ),
                      Tekan(
                        tooltip: 'Salin alamat',
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: '${a.nama} (${a.telp})\n${a.lengkap}',
                            ),
                          );
                          kabar(context, 'Alamat disalin');
                        },
                        child: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: w.aksen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.lengkap,
                    style: Huruf.isi(
                      context,
                      12.5,
                      warna: w.teksLembut,
                      tinggi: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Kartu(
              child: Column(
                children: [
                  for (final b in p.barang)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          FotoProduk(produk: b.produk, ukuran: 48, sudut: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.produk.nama,
                                  style: Huruf.isi(
                                    context,
                                    13.5,
                                    tebal: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${b.varian.label} × ${b.jumlah}  •  stok kini ${(produkById(b.produk.id) ?? b.produk).stokVarian(b.varian)}',
                                  style: Huruf.isi(
                                    context,
                                    11.5,
                                    warna: w.teksLembut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatRupiah(b.subtotal),
                            style: Huruf.isi(
                              context,
                              13,
                              tebal: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Divider(height: 12, color: w.garis),
                  BarisRincian('Subtotal', formatRupiah(p.subtotal)),
                  BarisRincian('Ongkir (${p.kurir})', formatRupiah(p.ongkir)),
                  if (p.diskon > 0)
                    BarisRincian(
                      'Potongan voucher ${p.voucher}',
                      '−${formatRupiah(p.diskon)}',
                    ),
                  if (p.layanan > 0)
                    BarisRincian('Biaya layanan', formatRupiah(p.layanan)),
                  BarisRincian(
                    'Total',
                    formatRupiah(p.total),
                    tebal: true,
                    warnaNilai: w.aksen,
                  ),
                  BarisRincian('Pembayaran', p.metodeBayar),
                  if (p.resi.isNotEmpty) BarisRincian('No. resi', p.resi),
                  if (p.refund != null)
                    BarisRincian(
                      'Dana dikembalikan',
                      '${formatRupiah(p.refund!.jumlah)} ke ${p.refund!.tujuan}',
                      warnaNilai: w.hijau,
                    ),
                  if (p.status == StatusPesanan.dibatalkan &&
                      p.waktuStatus(StatusPesanan.dikemas) != null)
                    BarisRincian(
                      'Stok',
                      p.stokKembali
                          ? 'Sudah dikembalikan'
                          : 'Sedang dikembalikan…',
                    ),
                ],
              ),
            ),
            if (p.riwayat.isNotEmpty) ...[
              const SizedBox(height: 12),
              Kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat',
                      style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (final r in p.riwayat.reversed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${formatTanggal(r.waktu)}  •  ${labelStatus(r.status)}'
                          '${r.ket.isEmpty ? '' : ' — ${r.ket}'}',
                          style: Huruf.isi(context, 12, warna: w.teksLembut),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            ..._aksi(p),
            const SizedBox(height: 10),
            TombolUtama(
              teks: 'Chat pembeli',
              ikon: Icons.chat_bubble_outline_rounded,
              sekunder: true,
              onPressed: () {
                Navigator.pop(context);
                bukaChatPembeli(
                  context,
                  ChatMasuk(
                    id: '${p.uid}_${p.umkmId}',
                    uid: p.uid,
                    umkmId: p.umkmId,
                    namaPembeli: p.namaPembeli,
                    pesanTerakhir: '',
                    waktu: DateTime.now(),
                    belumDibaca: 0,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
