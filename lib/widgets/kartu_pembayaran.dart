import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/keranjang_data.dart';
import '../theme/app_theme.dart';
import 'tekan.dart';
import 'ui_dasar.dart';

// =====================================================================
//  KARTU PEMBAYARAN (pesanan yang menunggu pembayaran)
//  - QRIS: kode QR + hitung mundur (SIMULASI: tidak menarik uang asli;
//    setelah "memindai", tekan "Saya sudah bayar").
//  - Virtual Account: nomor VA + tombol salin.
//  - E-Wallet: petunjuk bayar.
// =====================================================================

class KartuPembayaran extends StatefulWidget {
  final Pesanan pesanan;

  /// Total semua kiriman dalam satu checkout.
  final int total;

  const KartuPembayaran({
    super.key,
    required this.pesanan,
    required this.total,
  });

  @override
  State<KartuPembayaran> createState() => _KartuPembayaranState();
}

class _KartuPembayaranState extends State<KartuPembayaran> {
  Timer? _detik;

  @override
  void initState() {
    super.initState();
    _detik = Timer.periodic(
      const Duration(seconds: 1),
      (_) => mounted ? setState(() {}) : null,
    );
  }

  @override
  void dispose() {
    _detik?.cancel();
    super.dispose();
  }

  String _sisa() {
    final d = widget.pesanan.batasBayar.difference(DateTime.now());
    if (d.isNegative) return 'Waktu habis';
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
  }

  bool get _qris => widget.pesanan.metodeBayar.toUpperCase().contains('QRIS');

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = widget.pesanan;

    final hitungMundur = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: w.aksen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 18, color: w.aksen),
          const SizedBox(width: 6),
          Text(
            'Selesaikan dalam ',
            style: Huruf.isi(context, 12.5, warna: w.teksLembut),
          ),
          Text(
            _sisa(),
            style: Huruf.isi(
              context,
              14,
              warna: w.aksen,
              tebal: FontWeight.w800,
              jarak: 1,
            ),
          ),
        ],
      ),
    );

    if (_qris) {
      // Isi QR: data pesanan (bukan QRIS asli, hanya untuk simulasi).
      final isiQr =
          'WARUNGMINANG|${p.no}|${widget.total}|${p.waktu.millisecondsSinceEpoch}';
      return Kartu(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE21B23),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'QRIS',
                    style: Huruf.isi(
                      context,
                      13,
                      warna: Colors.white,
                      tebal: FontWeight.w900,
                      jarak: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Warung Minang',
                    style: Huruf.isi(context, 14.5, tebal: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: w.emas.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'SIMULASI',
                    style: Huruf.isi(
                      context,
                      10.5,
                      warna: w.emas,
                      tebal: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'NMID: ID10260${p.no.replaceAll(RegExp(r'[^0-9]'), '').padRight(8, '0').substring(0, 8)}',
                style: Huruf.isi(context, 11, warna: w.teksLembut),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: w.garis),
              ),
              child: QrImageView(
                data: isiQr,
                size: 210,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.H,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF1C1316),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF1C1316),
                ),
                embeddedImage: const AssetImage(
                  'assets/images/logo_warung_minang.png',
                ),
                embeddedImageStyle: const QrEmbeddedImageStyle(
                  size: Size(54, 34),
                ),
                semanticsLabel: 'Kode QRIS pembayaran',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              formatRupiah(widget.total),
              style: Huruf.judul(context, 24, warna: w.aksen),
            ),
            const SizedBox(height: 8),
            hitungMundur,
            const SizedBox(height: 12),
            Text(
              'Pindai dengan aplikasi bank atau e-wallet (GoPay, OVO, DANA, '
              'ShopeePay, m-banking). Mode demo: kode ini tidak menarik uang '
              'sungguhan. Tekan "Saya sudah bayar" setelah memindai.',
              textAlign: TextAlign.center,
              style: Huruf.isi(context, 12, warna: w.teksLembut, tinggi: 1.45),
            ),
          ],
        ),
      );
    }

    // Virtual Account / E-Wallet
    return Kartu(
      warna: w.lembut,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          hitungMundur,
          const SizedBox(height: 4),
          Text(
            'Batas: ${formatTanggal(p.batasBayar)}',
            style: Huruf.isi(context, 11.5, warna: w.teksLembut),
          ),
          const SizedBox(height: 10),
          Text(p.instruksi, style: Huruf.isi(context, 13, tinggi: 1.4)),
          if (p.noRekening != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.noRekening!,
                    style: Huruf.isi(
                      context,
                      20,
                      tebal: FontWeight.w800,
                      jarak: 1.5,
                    ),
                  ),
                ),
                Tekan(
                  tooltip: 'Salin nomor',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: p.noRekening!));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(content: Text('Nomor disalin')),
                      );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.copy_rounded, size: 20, color: w.aksen),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Jumlah: ${formatRupiah(widget.total)}',
            style: Huruf.isi(
              context,
              14,
              warna: w.aksen,
              tebal: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
