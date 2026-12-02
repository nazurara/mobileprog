import 'package:flutter/material.dart';

import '../data/chat_data.dart';
import '../data/keranjang_data.dart' show formatJam, formatRupiah;
import '../data/asisten_toko.dart';
import '../data/pesanan_data.dart';
import '../data/notifikasi_data.dart';
import '../data/umkm_data.dart';
import '../models/product.dart';
import '../models/umkm.dart';
import '../services/katalog_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/kartu_info_chat.dart';
import '../widgets/minta_masuk.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'lacak_pesanan_page.dart';
import 'notifikasi_page.dart' show NotifikasiPage, bukaNotifikasi;
import 'riwayat_pesanan_page.dart' show PesananSayaPage;
import 'umkm_page.dart' show LogoToko, bukaProfilUmkm;

// =====================================================================
//  PESAN SANAK (daftar chat ke 6 UMKM) + HALAMAN CHAT
// =====================================================================

/// "Hari ini · 09.41", "Kemarin · 16.20", "Senin · 10.12", "12 Feb".
String labelWaktu(DateTime t, {bool pisah = true}) {
  final kini = DateTime.now();
  final hari = DateTime(kini.year, kini.month, kini.day);
  final tgl = DateTime(t.year, t.month, t.day);
  final selisih = hari.difference(tgl).inDays;
  const namaHari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final h = selisih == 0
      ? 'Hari ini'
      : selisih == 1
      ? 'Kemarin'
      : selisih < 7
      ? namaHari[t.weekday - 1]
      : '${t.day} ${bulan[t.month - 1]}';
  return pisah ? '$h · ${formatJam(t)}' : h;
}

/// Buka chat dengan penjual (tamu diminta masuk dulu).
Future<void> bukaChat(
  BuildContext context,
  Umkm umkm, {
  Product? produk,
}) async {
  if (!await pastikanMasuk(context, alasan: 'chat dengan penjual')) return;
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatPage(umkm: umkm, produk: produk),
    ),
  );
}

/// Buka daftar Pesan sanak (tamu diminta masuk dulu).
Future<void> bukaPesan(BuildContext context) async {
  if (!await pastikanMasuk(context, alasan: 'melihat pesan')) return;
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const PesanPage()),
  );
}

class PesanPage extends StatefulWidget {
  const PesanPage({super.key});

  @override
  State<PesanPage> createState() => _PesanPageState();
}

class _PesanPageState extends State<PesanPage> {
  final _cari = TextEditingController();
  bool _belumDibaca = false;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tepi = context.tepi;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            ChatModel.instance,
            KatalogService.instance,
            NotifikasiModel.instance,
            PesananModel.instance,
          ]),
          builder: (context, _) {
            final chat = ChatModel.instance;
            final kata = _cari.text.trim().toLowerCase();
            final daftar =
                daftarUmkm.where((u) {
                    if (kata.isNotEmpty &&
                        !u.nama.toLowerCase().contains(kata) &&
                        !(chat
                                .ringkasan(u.id)
                                ?.pesanTerakhir
                                .toLowerCase()
                                .contains(kata) ??
                            false)) {
                      return false;
                    }
                    if (_belumDibaca &&
                        (chat.ringkasan(u.id)?.belumDibaca ?? 0) == 0) {
                      return false;
                    }
                    return true;
                  }).toList()
                  // Percakapan terbaru di atas.
                  ..sort((a, b) {
                    final ta = chat.ringkasan(a.id)?.waktu;
                    final tb = chat.ringkasan(b.id)?.waktu;
                    if (ta == null && tb == null) {
                      return a.urutan.compareTo(b.urutan);
                    }
                    if (ta == null) return 1;
                    if (tb == null) return -1;
                    return tb.compareTo(ta);
                  });

            final notif = NotifikasiModel.instance.daftar
                .where((n) => n.jenis == JenisNotifikasi.pesanan)
                .take(3)
                .toList();
            final tampilPembaruan =
                notif.isNotEmpty && kata.isEmpty && !_belumDibaca;

            return ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              children: [
                BatasLebar(
                  maks: 760,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SAPA DARI RANAH', style: Huruf.label(context)),
                      const JudulHalaman(
                        'Pesan sanak',
                        sub: 'Dekat dengan perajin, hangat dengan penjual.',
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _cari,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari percakapan atau nama toko',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: w.teksLembut,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _Chip(
                            'Semua',
                            !_belumDibaca,
                            () => setState(() => _belumDibaca = false),
                          ),
                          const SizedBox(width: 8),
                          _Chip(
                            chat.totalBelumDibaca > 0
                                ? 'Belum dibaca (${chat.totalBelumDibaca})'
                                : 'Belum dibaca',
                            _belumDibaca,
                            () => setState(() => _belumDibaca = true),
                          ),
                        ],
                      ),

                      // ----- Pembaruan toko -----
                      if (tampilPembaruan) ...[
                        const SizedBox(height: 20),
                        _JudulBagian(
                          'Pembaruan toko',
                          aksi: 'Lainnya',
                          onAksi: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotifikasiPage(),
                            ),
                          ),
                        ),
                        for (final n in notif) _BarisPembaruan(notif: n),
                      ],

                      // ----- Chat -----
                      const SizedBox(height: 20),
                      const _JudulBagian('Chat'),
                      if (daftar.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'Tidak ada percakapan.',
                              style: Huruf.isi(
                                context,
                                13.5,
                                warna: w.teksLembut,
                              ),
                            ),
                          ),
                        ),
                      for (var i = 0; i < daftar.length; i++)
                        MunculPelan(
                          jeda: i * 40,
                          child: _BarisChat(
                            umkm: daftar[i],
                            ringkasan: chat.ringkasan(daftar[i].id),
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

class _JudulBagian extends StatelessWidget {
  final String judul;
  final String? aksi;
  final VoidCallback? onAksi;

  const _JudulBagian(this.judul, {this.aksi, this.onAksi});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              judul,
              style: Huruf.isi(context, 15.5, tebal: FontWeight.w800),
            ),
          ),
          if (aksi != null)
            Tekan(
              onTap: onAksi,
              child: Row(
                children: [
                  Text(
                    aksi!,
                    style: Huruf.isi(context, 12.5, warna: w.teksLembut),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: w.teksLembut,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu baris "Pembaruan toko": foto barang pesanan + judul + isi.
class _BarisPembaruan extends StatelessWidget {
  final Notifikasi notif;
  const _BarisPembaruan({required this.notif});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final n = notif;
    final p = n.pesananId == null
        ? null
        : PesananModel.instance.terbaru(n.pesananId!);
    final produk = (p != null && p.barang.isNotEmpty)
        ? p.barang.first.produk
        : null;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => bukaNotifikasi(context, n),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                produk != null
                    ? FotoProduk(produk: produk, ukuran: 50, sudut: 12)
                    : Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: w.lembut,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(n.ikon, color: w.aksen),
                      ),
                if (!n.dibaca)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Colors.red.shade500,
                        shape: BoxShape.circle,
                        border: Border.all(color: w.kartu, width: 1.5),
                      ),
                    ),
                  ),
              ],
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            13.5,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        labelWaktu(n.waktu, pisah: false),
                        style: Huruf.isi(context, 11, warna: w.teksLembut),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    n.isi.replaceAll('\n', ' '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Huruf.isi(context, 12.5, warna: w.teksLembut),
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

class _Chip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _Chip(this.label, this.aktif, this.onTap);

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
          label,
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

/// Satu baris chat: logo, nama, pesan terakhir, jam, lencana belum dibaca.
class _BarisChat extends StatelessWidget {
  final Umkm umkm;
  final RingkasanChat? ringkasan;

  const _BarisChat({required this.umkm, required this.ringkasan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final r = ringkasan;
    final belum = r?.belumDibaca ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => bukaChat(context, umkm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            LogoToko(umkm: umkm, ukuran: 52, bingkai: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          umkm.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            14.5,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (r != null)
                        Text(
                          labelWaktu(r.waktu, pisah: false),
                          style: Huruf.isi(
                            context,
                            11,
                            warna: belum > 0 ? w.aksen : w.teksLembut,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r == null
                              ? 'Mulai chat · dibalas otomatis'
                              : r.pesanTerakhir.replaceAll('\n', ' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            12.5,
                            warna: belum > 0 ? w.teks : w.teksLembut,
                            tebal: belum > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (belum > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade500,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            belum > 99 ? '99+' : '$belum',
                            textAlign: TextAlign.center,
                            style: Huruf.isi(
                              context,
                              11,
                              warna: Colors.white,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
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

// =====================================================================
//  HALAMAN CHAT (gaya marketplace)
//  Kepala toko, gelembung dengan avatar, kartu pesanan, menu bantuan
//  chatbot, dan tombol cepat Lacak paket / Ubah alamat / Batalkan.
// =====================================================================

class ChatPage extends StatefulWidget {
  final Umkm umkm;

  /// Produk yang sedang ditanyakan (dari halaman detail), boleh kosong.
  final Product? produk;

  const ChatPage({super.key, required this.umkm, this.produk});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final Percakapan _chat = Percakapan(
    umkm: widget.umkm,
    produk: widget.produk,
  );
  final _teks = TextEditingController();
  final _gulir = ScrollController();
  int _jumlahTerakhir = 0;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_keBawah);
    _teks.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _chat.removeListener(_keBawah);
    _chat.dispose();
    _teks.dispose();
    _gulir.dispose();
    super.dispose();
  }

  /// Gulir ke pesan terbaru setiap ada pesan baru.
  void _keBawah() {
    final n = _chat.pesan.length + (_chat.mengetik ? 1 : 0);
    if (n == _jumlahTerakhir) return;
    _jumlahTerakhir = n;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_gulir.hasClients) return;
      _gulir.animateTo(
        _gulir.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _kirim([String? isi]) async {
    final t = (isi ?? _teks.text).trim();
    if (t.isEmpty) return;
    if (isi == null) _teks.clear();
    try {
      await _chat.kirim(t);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Pesan gagal terkirim. Coba lagi.')),
        );
    }
  }

  void _bukaPesanan(Pesanan p) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LacakPesananPage(pesanan: p)),
  );

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final u = widget.umkm;
    final p = widget.produk;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: Listenable.merge([_chat, PesananModel.instance]),
              builder: (context, _) {
                final pesan = _chat.pesan;
                final pesanan = _chat.pesananDiToko;
                final aktif = pesanan
                    .where(
                      (x) =>
                          x.status != StatusPesanan.selesai &&
                          x.status != StatusPesanan.dibatalkan,
                    )
                    .toList();
                final terakhir = aktif.isNotEmpty
                    ? aktif.first
                    : (pesanan.isNotEmpty ? pesanan.first : null);
                final menu = AsistenToko.menu(u, pesanan);

                return Column(
                  children: [
                    // ----- Kepala -----
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                      child: Row(
                        children: [
                          TombolBulat(
                            ikon: Icons.arrow_back_ios_new_rounded,
                            tanpaLatar: true,
                            tooltip: 'Kembali',
                            onTap: () => Navigator.maybePop(context),
                          ),
                          Tekan(
                            onTap: () => bukaProfilUmkm(context, u),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: w.aksen,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: LogoToko(
                                    umkm: u,
                                    ukuran: 40,
                                    bingkai: false,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        u.nama,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Huruf.isi(
                                          context,
                                          16,
                                          tebal: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (u.terverifikasi) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.verified,
                                        size: 16,
                                        color: w.hijau,
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  'Biasanya merespons dalam beberapa jam',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Huruf.isi(
                                    context,
                                    11.5,
                                    warna: w.teksLembut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TombolBulat(
                            ikon: Icons.storefront_outlined,
                            tanpaLatar: true,
                            tooltip: 'Kunjungi toko',
                            onTap: () => bukaProfilUmkm(context, u),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: w.garis),

                    // ----- Isi percakapan -----
                    Expanded(
                      child: ListView(
                        controller: _gulir,
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        children: [
                          if (p != null) ...[
                            _KartuProduk(produk: p),
                            const SizedBox(height: 12),
                          ],
                          for (var i = 0; i < pesan.length; i++) ...[
                            if (i == 0 ||
                                pesan[i].waktu
                                        .difference(pesan[i - 1].waktu)
                                        .inMinutes >
                                    30)
                              _Pemisah(teks: labelWaktu(pesan[i].waktu)),
                            _BarisPesan(
                              pesan: pesan[i],
                              umkm: u,
                              // Avatar hanya di pesan pertama satu rangkaian.
                              avatar:
                                  i == 0 ||
                                  pesan[i - 1].dariSaya ||
                                  pesan[i - 1].bot != pesan[i].bot ||
                                  pesan[i - 1].infoPesanan !=
                                      pesan[i].infoPesanan,
                            ),
                          ],
                          if (_chat.mengetik)
                            const _DenganAvatar(
                              bot: true,
                              child: _SedangMengetik(),
                            )
                          else if (menu.isNotEmpty)
                            _DenganAvatar(
                              bot: true,
                              child: _MenuBantuan(
                                pertanyaan: menu,
                                sapaan: pesan.isEmpty,
                                onPilih: _kirim,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // ----- Tombol cepat -----
                    if (terakhir != null)
                      SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                          children: [
                            _TombolCepat(
                              ikon: Icons.local_shipping_outlined,
                              teks: 'Lacak paket',
                              onTap: () => _bukaPesanan(terakhir),
                            ),
                            if (terakhir.status != StatusPesanan.dikirim &&
                                terakhir.status != StatusPesanan.selesai &&
                                terakhir.status != StatusPesanan.dibatalkan)
                              _TombolCepat(
                                ikon: Icons.location_on_outlined,
                                teks: 'Ubah alamat',
                                onTap: () => _kirim(tanyaAlamat),
                              ),
                            if (terakhir.bisaDibatalkan)
                              _TombolCepat(
                                ikon: Icons.cancel_outlined,
                                teks: terakhir.perluRefund
                                    ? 'Batalkan & minta dana kembali'
                                    : 'Batalkan pesanan',
                                onTap: () => _bukaPesanan(terakhir),
                              ),
                            _TombolCepat(
                              ikon: Icons.receipt_long_outlined,
                              teks: 'Pesanan saya',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const PesananSayaPage(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ----- Kolom tulis -----
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: w.lembut,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: TextField(
                                controller: _teks,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _kirim(),
                                style: Huruf.isi(context, 14),
                                decoration: const InputDecoration(
                                  hintText: 'Kirim pesan...',
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedScale(
                            scale: _teks.text.trim().isEmpty ? 0.85 : 1,
                            duration: const Duration(milliseconds: 160),
                            child: Tekan(
                              tooltip: 'Kirim',
                              onTap: _kirim,
                              skalaTekan: 0.85,
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: _teks.text.trim().isEmpty
                                      ? w.garis
                                      : w.aksen,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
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
        ),
      ),
    );
  }
}

class _KartuProduk extends StatelessWidget {
  final Product produk;
  const _KartuProduk({required this.produk});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final v = produk.varian.isNotEmpty ? produk.varian.first : null;
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: w.kartu,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: w.garis),
        ),
        child: Row(
          children: [
            FotoProduk(produk: produk, ukuran: 52, sudut: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kamu bertanya tentang',
                    style: Huruf.isi(context, 11, warna: w.teksLembut),
                  ),
                  Text(
                    produk.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                  ),
                  Text(
                    '${v?.label ?? produk.satuan} · ${formatRupiah(v?.harga ?? produk.harga)}',
                    style: Huruf.isi(
                      context,
                      12,
                      warna: w.aksen,
                      tebal: FontWeight.w700,
                    ),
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

class _Pemisah extends StatelessWidget {
  final String teks;
  const _Pemisah({required this.teks});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Center(
      child: Text(
        teks,
        style: Huruf.isi(context, 11, warna: context.wm.teksLembut),
      ),
    ),
  );
}

/// Avatar kecil di kiri: robot (chatbot) atau logo toko.
class _Avatar extends StatelessWidget {
  final bool bot;
  final Umkm? umkm;

  const _Avatar({required this.bot, this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    if (!bot && umkm != null) {
      return LogoToko(umkm: umkm!, ukuran: 32, bingkai: false);
    }
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(color: w.lembut, shape: BoxShape.circle),
      child: Icon(Icons.smart_toy_outlined, size: 18, color: w.aksen),
    );
  }
}

/// Isi di kiri dengan avatar (atau ruang kosong selebar avatar).
class _DenganAvatar extends StatelessWidget {
  final bool bot;
  final Umkm? umkm;
  final bool tampil;
  final Widget child;

  const _DenganAvatar({
    required this.bot,
    required this.child,
    this.umkm,
    this.tampil = true,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 32,
          child: tampil ? _Avatar(bot: bot, umkm: umkm) : null,
        ),
        const SizedBox(width: 8),
        Flexible(child: child),
        const SizedBox(width: 40),
      ],
    ),
  );
}

class _BarisPesan extends StatelessWidget {
  final PesanChat pesan;
  final Umkm umkm;
  final bool avatar;

  const _BarisPesan({
    required this.pesan,
    required this.umkm,
    required this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final animasi = (Widget c, Alignment a) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (_, t, c) => Transform.scale(
        scale: 0.88 + 0.12 * t,
        alignment: a,
        child: Opacity(opacity: t.clamp(0.0, 1.0), child: c),
      ),
      child: c,
    );

    // Kartu pesanan: kiri dengan avatar toko (atau kanan kalau dari pembeli).
    if (pesan.infoPesanan) {
      final kartu = KartuInfoChat(
        pesan: pesan,
        labelTombol: pesan.jenis == 'dibuat'
            ? 'Lihat perincian'
            : 'Lacak pesanan',
        onBuka: (id) => bukaPesananDariChat(context, id),
      );
      return animasi(
        _DenganAvatar(
          bot: false,
          umkm: umkm,
          tampil: avatar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: kartu,
          ),
        ),
        Alignment.topLeft,
      );
    }

    // Pesan pembeli (kanan).
    if (pesan.dariSaya) {
      return animasi(
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 60),
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              decoration: BoxDecoration(
                color: WM.marun,
                borderRadius: BorderRadius.circular(18)
                    .copyWith(bottomRight: const Radius.circular(6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    pesan.teks,
                    style: Huruf.isi(
                      context,
                      14,
                      warna: Colors.white,
                      tinggi: 1.45,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatJam(pesan.waktu),
                        style: Huruf.isi(context, 10.5, warna: Colors.white70),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all_rounded,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Alignment.bottomRight,
      );
    }

    // Pesan toko / chatbot (kiri).
    return animasi(
      _DenganAvatar(
        bot: pesan.bot,
        umkm: umkm,
        tampil: avatar,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              decoration: BoxDecoration(
                color: w.kartu,
                border: Border.all(color: w.garis),
                borderRadius: BorderRadius.circular(18)
                    .copyWith(topLeft: const Radius.circular(6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pesan.teks, style: Huruf.isi(context, 14, tinggi: 1.45)),
                  const SizedBox(height: 3),
                  Text(
                    formatJam(pesan.waktu),
                    style: Huruf.isi(context, 10.5, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
            if (pesan.otomatis) ...[
              const SizedBox(height: 3),
              Text(
                pesan.bot ? 'Dikirim oleh chatbot' : 'Balasan otomatis',
                style: Huruf.isi(context, 10.5, warna: w.teksLembut),
              ),
            ],
          ],
        ),
      ),
      Alignment.topLeft,
    );
  }
}

/// "Ada yang bisa kami bantu hari ini?" + daftar pertanyaan.
class _MenuBantuan extends StatelessWidget {
  final List<String> pertanyaan;
  final bool sapaan;
  final ValueChanged<String> onPilih;

  const _MenuBantuan({
    required this.pertanyaan,
    required this.sapaan,
    required this.onPilih,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sapaan) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: w.kartu,
              border: Border.all(color: w.garis),
              borderRadius: BorderRadius.circular(18)
                  .copyWith(topLeft: const Radius.circular(6)),
            ),
            child: Text(
              'Salamaik datang, sanak! 👋 Ada yang bisa kami bantu?',
              style: Huruf.isi(context, 14, tinggi: 1.45),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: w.garis),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Text(
                  'Ada yang bisa kami bantu hari ini?',
                  style: Huruf.isi(context, 14.5, tebal: FontWeight.w800),
                ),
              ),
              Divider(height: 1, color: w.garis),
              for (final (i, q) in pertanyaan.indexed) ...[
                if (i > 0) Divider(height: 1, indent: 16, color: w.garis),
                InkWell(
                  onTap: () => onPilih(q),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            q,
                            style: Huruf.isi(context, 13.5, tinggi: 1.35),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: w.teksLembut),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Dikirim oleh chatbot • atau ketik pertanyaanmu sendiri',
          style: Huruf.isi(context, 10.5, warna: w.teksLembut),
        ),
      ],
    );
  }
}

class _TombolCepat extends StatelessWidget {
  final IconData ikon;
  final String teks;
  final VoidCallback onTap;

  const _TombolCepat({
    required this.ikon,
    required this.teks,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tekan(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: w.kartu,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: w.garis),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 17, color: w.aksen),
              const SizedBox(width: 6),
              Text(
                teks,
                style: Huruf.isi(context, 12.5, tebal: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiga titik yang naik-turun: "penjual sedang mengetik".
class _SedangMengetik extends StatefulWidget {
  const _SedangMengetik();

  @override
  State<_SedangMengetik> createState() => _SedangMengetikState();
}

class _SedangMengetikState extends State<_SedangMengetik>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: w.kartu,
          border: Border.all(color: w.garis),
          borderRadius: BorderRadius.circular(20),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset(0, -4 * _gelombang(_c.value, i)),
                  child: Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: w.teksLembut,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _gelombang(double t, int i) {
    final x = (t - i * 0.15) % 1.0;
    return x < 0.5
        ? Curves.easeOut.transform(x * 2)
        : Curves.easeIn.transform((1 - x) * 2);
  }
}

/// Membuka Lacak pesanan dari kartu di chat.
Future<void> bukaPesananDariChat(BuildContext context, String id) async {
  final p = PesananModel.instance.terbaru(id) ?? await PesananService.ambil(id);
  if (!context.mounted) return;
  if (p == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Pesanan tidak ditemukan.')));
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LacakPesananPage(pesanan: p)),
  );
}
