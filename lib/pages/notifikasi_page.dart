import 'package:flutter/material.dart';

import '../data/keranjang_data.dart';
import '../data/notifikasi_data.dart';
import '../data/umkm_data.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'lacak_pesanan_page.dart';
import 'login_page.dart';
import 'pesan_page.dart' show bukaChat;

// =====================================================================
//  NOTIFIKASI
//  Kabar pesanan, balasan chat, dan balasan ulasan untuk akun ini.
//  Ketuk untuk membuka; geser ke kiri untuk menghapus.
// =====================================================================

class NotifikasiPage extends StatelessWidget {
  const NotifikasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            NotifikasiModel.instance,
            PesananModel.instance,
            AuthService.instance,
          ]),
          builder: (context, _) {
            final model = NotifikasiModel.instance;
            final login = AuthService.instance.sudahLogin;
            final perluBayar = PesananModel.instance.daftar
                .where((p) => p.status == StatusPesanan.menunggu)
                .toList();

            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 28),
              children: [
                BatasLebar(
                  maks: 760,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JudulHalaman(
                        'Notifikasi',
                        sub: login && model.belumDibaca > 0
                            ? '${model.belumDibaca} kabar belum dibaca'
                            : 'Kabar pesanan & balasan untuk sanak',
                        aksi: login && model.belumDibaca > 0
                            ? TextButton(
                                onPressed: model.tandaiSemua,
                                child: const Text('Tandai dibaca'),
                              )
                            : null,
                      ),
                      const SizedBox(height: 14),
                      if (!login)
                        const _Kosong(tamu: true)
                      else ...[
                        // Pengingat bayar selalu di atas selama masih ada.
                        for (final p in perluBayar)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _KartuPengingat(pesanan: p),
                          ),
                        if (model.memuat)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (model.daftar.isEmpty && perluBayar.isEmpty)
                          const _Kosong(tamu: false)
                        else
                          ..._dikelompokkan(context, model.daftar),
                      ],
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

  /// "Hari ini" dan "Sebelumnya".
  List<Widget> _dikelompokkan(BuildContext context, List<Notifikasi> daftar) {
    final sekarang = DateTime.now();
    bool hariIni(DateTime d) =>
        d.year == sekarang.year &&
        d.month == sekarang.month &&
        d.day == sekarang.day;
    final baru = daftar.where((n) => hariIni(n.waktu)).toList();
    final lama = daftar.where((n) => !hariIni(n.waktu)).toList();

    Widget judul(String t) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Text(t.toUpperCase(), style: Huruf.label(context)),
    );

    var i = 0;
    Widget kartu(Notifikasi n) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MunculPelan(
        jeda: (i++ * 40).clamp(0, 320),
        child: _KartuNotifikasi(notifikasi: n),
      ),
    );

    return [
      if (baru.isNotEmpty) ...[judul('Hari ini'), ...baru.map(kartu)],
      if (lama.isNotEmpty) ...[judul('Sebelumnya'), ...lama.map(kartu)],
    ];
  }
}

/// Membuka tujuan notifikasi (lacak pesanan atau chat).
Future<void> bukaNotifikasi(BuildContext context, Notifikasi n) async {
  NotifikasiModel.instance.tandaiDibaca(n);
  if (n.pesananId != null) {
    final p = PesananModel.instance.terbaru(n.pesananId!);
    if (p != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LacakPesananPage(pesanan: p)),
      );
      return;
    }
  }
  if (n.umkmId != null && context.mounted) {
    await bukaChat(context, umkmById(n.umkmId!));
  }
}

class _KartuNotifikasi extends StatelessWidget {
  final Notifikasi notifikasi;

  const _KartuNotifikasi({required this.notifikasi});

  String _kapan(DateTime d) {
    final selisih = DateTime.now().difference(d);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
    if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
    return formatTanggal(d);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final n = notifikasi;
    return Dismissible(
      key: ValueKey('notif-${n.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => NotifikasiModel.instance.hapus(n),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
      ),
      child: Kartu(
        onTap: () => bukaNotifikasi(context, n),
        warna: n.dibaca ? null : w.lembut,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: n.dibaca ? w.lembut : w.kartu,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(n.ikon, color: w.aksen, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.judul,
                          style: Huruf.isi(
                            context,
                            14,
                            tebal: n.dibaca ? FontWeight.w600 : FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!n.dibaca)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: w.aksen,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.isi,
                    style: Huruf.isi(
                      context,
                      12.5,
                      warna: w.teksLembut,
                      tinggi: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _kapan(n.waktu),
                    style: Huruf.isi(context, 11, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuPengingat extends StatelessWidget {
  final Pesanan pesanan;

  const _KartuPengingat({required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    return Kartu(
      warna: w.emas.withValues(alpha: 0.12),
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LacakPesananPage(pesanan: p)),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: w.emas),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bayar ${formatRupiah(p.total)} • ${umkmById(p.umkmId).nama}',
                  style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Batas ${formatTanggal(p.batasBayar)} • ${p.metodeBayar}',
                  style: Huruf.isi(context, 12, warna: w.teksLembut),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: w.teksLembut),
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  final bool tamu;

  const _Kosong({required this.tamu});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: w.lembut, shape: BoxShape.circle),
            child: Icon(
              Icons.notifications_none_rounded,
              size: 40,
              color: w.aksen,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tamu ? 'Masuk untuk melihat kabar' : 'Belum ada kabar',
            style: Huruf.judul(context, 20),
          ),
          const SizedBox(height: 6),
          Text(
            tamu
                ? 'Kabar pesanan dan balasan penjual muncul di sini.'
                : 'Kabar pesanan dan balasan penjual akan muncul di sini.',
            textAlign: TextAlign.center,
            style: Huruf.isi(context, 13, warna: w.teksLembut),
          ),
          if (tamu) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: 220,
              child: TombolUtama(
                teks: 'Masuk atau daftar',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
