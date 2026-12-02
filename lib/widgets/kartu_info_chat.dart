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
    final (ikon, warna, status) = switch (pesan.jenis) {
      'dibuat' => (Icons.receipt_long_rounded, w.aksen, 'Dibayar'),
      'dikemas' => (Icons.inventory_2_outlined, w.emas, 'Dikemas'),
      'dikirim' => (
        Icons.local_shipping_rounded,
        const Color(0xFF2F7DB8),
        'Dikirim',
      ),
      'selesai' => (Icons.check_circle_rounded, w.hijau, 'Diterima'),
      _ => (Icons.cancel_rounded, Colors.red.shade400, 'Dibatalkan'),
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
    final idPendek = pesan.pesananId.length > 10
        ? pesan.pesananId.substring(0, 10).toUpperCase()
        : pesan.pesananId.toUpperCase();

    Widget baris(String label, String isi) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: Huruf.isi(context, 12, warna: w.teksLembut),
            ),
          ),
          Expanded(
            child: Text(
              isi,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Huruf.isi(context, 12, tinggi: 1.35),
            ),
          ),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: c),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: w.kartu,
          borderRadius: BorderRadius.circular(18)
              .copyWith(topLeft: const Radius.circular(6)),
          border: Border.all(color: w.garis),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ----- Judul + chip status -----
            Row(
              children: [
                Expanded(
                  child: Text(
                    pesan.judul.isEmpty ? 'Info pesanan' : pesan.judul,
                    style: Huruf.isi(context, 14.5, tebal: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(ikon, size: 13, color: warna),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: Huruf.isi(
                          context,
                          11,
                          warna: warna,
                          tebal: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ----- Kotak barang -----
            if (adaBarang) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: w.lembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    for (final (i, b) in pesan.barang.take(3).indexed) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _BarisBarang(barang: b),
                    ],
                    if (pesan.barang.length > 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '+${pesan.barang.length - 3} barang lainnya',
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: w.teksLembut,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$jumlahBarang item · ',
                              style: Huruf.isi(
                                context,
                                12,
                                warna: w.teksLembut,
                              ),
                            ),
                            TextSpan(
                              text: formatRupiah(pesan.total),
                              style: Huruf.isi(
                                context,
                                13.5,
                                warna: w.aksen,
                                tebal: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ----- Detail -----
            if (pesan.pesananId.isNotEmpty) baris('ID Pesanan', idPendek),
            if (pesan.telp.isNotEmpty) baris('Telepon', pesan.telp),
            if (pesan.alamat.isNotEmpty) baris('Alamat', pesan.alamat),

            // ----- Catatan (alasan, resi, refund, ...) -----
            if (catatan.isNotEmpty) ...[
              const SizedBox(height: 8),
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
                      tebal: b.startsWith('Dana') || b.startsWith('No. resi')
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
            ],

            // ----- Tombol -----
            if (onBuka != null && pesan.pesananId.isNotEmpty) ...[
              const SizedBox(height: 10),
              Tekan(
                onTap: () => onBuka!(pesan.pesananId),
                skalaTekan: 0.97,
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: w.aksen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labelTombol,
                    style: Huruf.isi(
                      context,
                      13,
                      warna: Colors.white,
                      tebal: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Pesan otomatis · ${jam(pesan.waktu)}',
              style: Huruf.isi(context, 10.5, warna: w.teksLembut),
            ),
          ],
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
            width: 46,
            height: 46,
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
