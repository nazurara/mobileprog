import 'package:flutter/material.dart';

import '../data/chat_data.dart';
import '../theme/app_theme.dart';

/// Kartu info di tengah percakapan, mis. "Pesanan WM-1234 dibatalkan".
/// Tampil sama di chat pembeli maupun panel penjual.
class KartuInfoChat extends StatelessWidget {
  final PesanChat pesan;

  const KartuInfoChat({super.key, required this.pesan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final merah = Colors.red.shade400;
    final baris = pesan.teks.split('\n');
    String jam(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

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
          constraints: const BoxConstraints(maxWidth: 440),
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: merah.withValues(alpha: 0.35)),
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
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: merah.withValues(alpha: 0.08),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cancel_outlined, size: 18, color: merah),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pesan.judul.isEmpty ? 'Info pesanan' : pesan.judul,
                        style: Huruf.isi(
                          context,
                          13.5,
                          warna: merah,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final b in baris)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          b,
                          style: Huruf.isi(
                            context,
                            13,
                            tinggi: 1.4,
                            warna: b.startsWith('Dana')
                                ? w.hijau
                                : (b.startsWith('•') ? w.teks : w.teksLembut),
                            tebal: b.startsWith('•') || b.startsWith('Dana')
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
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
