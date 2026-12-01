import 'package:flutter/material.dart';

import '../data/chat_data.dart';
import '../data/dummy_data.dart' show produkById;
import '../data/keranjang_data.dart' show formatRupiah;
import '../models/product.dart' show ikonKategori;
import '../theme/app_theme.dart';
import 'gambar.dart';
import 'tekan.dart';

// =====================================================================
//  KARTU PESANAN DI CHAT (gaya marketplace)
//  Muncul otomatis saat pesanan dibuat, dikemas, dikirim, diterima, atau
//  dibatalkan. Berisi foto barang, total, catatan, dan tombol untuk
//  membuka pesanannya.
// =====================================================================

class KartuInfoChat extends StatelessWidget {
  final PesanChat pesan;

  /// Dipanggil saat tombol ditekan (buka lacak pesanan / detail pesanan).
  final void Function(String pesananId)? onBuka;

  /// Label tombol, mis. "Lacak pesanan" (pembeli) / "Lihat pesanan" (penjual).
  final String labelTombol;

  const KartuInfoChat({
    super.key,
    required this.pesan,
    this.onBuka,
    this.labelTombol = 'Lacak pesanan',
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final (ikon, warna) = switch (pesan.jenis) {
      'dibuat' => (Icons.receipt_long_rounded, w.aksen),
      'dikemas' => (Icons.inventory_2_outlined, w.emas),
      'dikirim' => (Icons.local_shipping_rounded, const Color(0xFF2F7DB8)),
      'selesai' => (Icons.check_circle_rounded, w.hijau),
      _ => (Icons.cancel_rounded, Colors.red.shade400),
    };
    final adaBarang = pesan.barang.isNotEmpty;
    // Baris teks: kartu baru = catatan saja; kartu lama = semua teks.
    final catatan = pesan.teks
        .split('\n')
        .where(
          (b) =>
              b.trim().isNotEmpty &&
              (!adaBarang || (!b.startsWith('•') && !b.startsWith('Total '))),
        )
        .toList();
    String jam(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    final jumlahBarang = pesan.barang.fold<int>(0, (s, b) => s + b.jumlah);

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (_, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: c),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: warna.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ----- Kepala: status -----
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.09),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(ikon, size: 19, color: warna),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pesan.judul.isEmpty ? 'Info pesanan' : pesan.judul,
                        style: Huruf.isi(
                          context,
                          13.5,
                          warna: warna,
                          tebal: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      jam(pesan.waktu),
                      style: Huruf.isi(context, 10.5, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),

              // ----- Barang (foto + nama + varian) -----
              if (adaBarang)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Column(
                    children: [
                      for (final b in pesan.barang.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _BarisBarang(barang: b),
                        ),
                      if (pesan.barang.length > 3)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '+${pesan.barang.length - 3} barang lainnya',
                              style: Huruf.isi(
                                context,
                                12,
                                warna: w.teksLembut,
                              ),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Text(
                            '$jumlahBarang barang',
                            style: Huruf.isi(
                              context,
                              12.5,
                              warna: w.teksLembut,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Total ',
                            style: Huruf.isi(
                              context,
                              12.5,
                              warna: w.teksLembut,
                            ),
                          ),
                          Text(
                            formatRupiah(pesan.total),
                            style: Huruf.isi(
                              context,
                              14.5,
                              warna: w.aksen,
                              tebal: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              // ----- Catatan (alasan, resi, refund, ...) -----
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (adaBarang && catatan.isNotEmpty)
                      Divider(height: 12, color: w.garis),
                    for (final b in catatan)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          b,
                          style: Huruf.isi(
                            context,
                            12.5,
                            tinggi: 1.4,
                            warna: b.startsWith('Dana')
                                ? w.hijau
                                : (b.startsWith('•') ? w.teks : w.teksLembut),
                            tebal:
                                b.startsWith('Dana') || b.startsWith('No. resi')
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    if (onBuka != null && pesan.pesananId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Tekan(
                        onTap: () => onBuka!(pesan.pesananId),
                        skalaTekan: 0.97,
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: w.lembut,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                pesan.jenis == 'dikirim'
                                    ? Icons.location_on_outlined
                                    : Icons.receipt_long_outlined,
                                size: 17,
                                color: w.aksen,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                labelTombol,
                                style: Huruf.isi(
                                  context,
                                  13,
                                  warna: w.aksen,
                                  tebal: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'PESAN OTOMATIS',
                      style: Huruf.label(context, ukuran: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarisBarang extends StatelessWidget {
  final BarangKartu barang;

  const _BarisBarang({required this.barang});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final b = barang;
    // Foto terbaru dari katalog kalau ada, kalau tidak foto saat dipesan.
    final produk = produkById(b.produkId);
    final foto = (produk?.gambar.isNotEmpty ?? false)
        ? produk!.gambar
        : b.gambar;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Gambar(
              foto,
              cadangan: FotoCadangan(
                ikon: produk?.ikon ?? ikonKategori(produk?.kategori ?? ''),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                b.nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '${b.varian} • x${b.jumlah}',
                style: Huruf.isi(context, 12, warna: w.teksLembut),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
