import 'package:flutter/material.dart';

import '../data/chat_data.dart';
import '../data/keranjang_data.dart' show formatJam, formatRupiah;
import '../data/pesanan_data.dart' show PesananModel, PesananService;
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
import 'umkm_page.dart' show LogoToko;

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
                      const SizedBox(height: 16),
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
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: MunculPelan(
                            jeda: i * 50,
                            child: _BarisChat(
                              umkm: daftar[i],
                              ringkasan: chat.ringkasan(daftar[i].id),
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

class _BarisChat extends StatelessWidget {
  final Umkm umkm;
  final RingkasanChat? ringkasan;

  const _BarisChat({required this.umkm, required this.ringkasan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final r = ringkasan;
    final belum = r?.belumDibaca ?? 0;

    return Kartu(
      padding: const EdgeInsets.all(12),
      onTap: () => bukaChat(context, umkm),
      child: Row(
        children: [
          LogoToko(umkm: umkm, ukuran: 56, bingkai: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  umkm.nama,
                  style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  (r?.pesanTerakhir ?? umkm.pesanOtomatis).replaceAll(
                    '\n',
                    ' ',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Huruf.isi(
                    context,
                    12.5,
                    warna: belum > 0 ? w.teks : w.teksLembut,
                    tebal: belum > 0 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  r == null ? 'Balasan otomatis' : labelWaktu(r.waktu),
                  style: Huruf.isi(
                    context,
                    11,
                    warna: r == null ? w.emas : w.teksLembut,
                  ),
                ),
              ],
            ),
          ),
          if (belum > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: w.aksen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$belum',
                style: Huruf.isi(
                  context,
                  11,
                  warna: Colors.white,
                  tebal: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =====================================================================
//  HALAMAN CHAT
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
    _teks.clear();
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

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final u = widget.umkm;
    final p = widget.produk;
    final sapaan = u.pemilik.isNotEmpty
        ? u.pemilik.split(' ').first
        : 'penjual';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                // ----- Kepala -----
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                  child: Row(
                    children: [
                      TombolBulat(
                        ikon: Icons.arrow_back_ios_new_rounded,
                        tanpaLatar: true,
                        tooltip: 'Kembali',
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u.nama, style: Huruf.judul(context, 20)),
                            Text(
                              u.keterangan,
                              style: Huruf.isi(
                                context,
                                11.5,
                                warna: w.teksLembut,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'BALASAN OTOMATIS AKTIF',
                              style: Huruf.label(context, ukuran: 9),
                            ),
                          ],
                        ),
                      ),
                      if (u.terverifikasi)
                        Icon(Icons.verified_outlined, color: w.hijau),
                    ],
                  ),
                ),
                Divider(height: 1, color: w.garis),

                // ----- Isi percakapan -----
                Expanded(
                  child: ListenableBuilder(
                    listenable: _chat,
                    builder: (context, _) {
                      final pesan = _chat.pesan;
                      return ListView(
                        controller: _gulir,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        children: [
                          if (p != null) ...[
                            _KartuProduk(produk: p),
                            const SizedBox(height: 16),
                          ],
                          if (pesan.isEmpty && !_chat.mengetik)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'Mulai percakapan dengan ${u.nama}. '
                                'Pesan pertama akan langsung dibalas otomatis.',
                                textAlign: TextAlign.center,
                                style: Huruf.isi(
                                  context,
                                  12.5,
                                  warna: w.teksLembut,
                                  tinggi: 1.5,
                                ),
                              ),
                            ),
                          for (var i = 0; i < pesan.length; i++) ...[
                            if (i == 0 ||
                                pesan[i].waktu
                                        .difference(pesan[i - 1].waktu)
                                        .inMinutes >
                                    30)
                              _Pemisah(teks: labelWaktu(pesan[i].waktu)),
                            _Gelembung(pesan: pesan[i], umkm: u),
                          ],
                          if (_chat.mengetik) const _SedangMengetik(),
                          const SizedBox(height: 8),
                          if (_chat.pertanyaanTersisa.isNotEmpty) ...[
                            Text(
                              'Tanyo yang lain, sanak',
                              style: Huruf.isi(
                                context,
                                12,
                                warna: w.teksLembut,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final q in _chat.pertanyaanTersisa)
                                  Tekan(
                                    onTap: () => _kirim(q),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: w.lembut,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: w.garis),
                                      ),
                                      child: Text(
                                        q,
                                        style: Huruf.isi(
                                          context,
                                          12.5,
                                          warna: w.aksen,
                                          tebal: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),

                // ----- Kolom tulis -----
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Container(
                    padding: const EdgeInsets.only(left: 16, right: 6),
                    decoration: BoxDecoration(
                      color: w.kartu,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: w.garis),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _teks,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _kirim(),
                            style: Huruf.isi(context, 14),
                            decoration: InputDecoration(
                              hintText: 'Tulis pesan untuk $sapaan...',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                        Tekan(
                          tooltip: 'Kirim',
                          onTap: _kirim,
                          skalaTekan: 0.85,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: w.aksen,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Penjual biasanya membalas dalam 1×24 jam',
                    style: Huruf.isi(context, 11, warna: w.teksLembut),
                  ),
                ),
              ],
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
    return Kartu(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          FotoProduk(produk: produk, ukuran: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TENTANG PRODUK INI',
                  style: Huruf.label(context, ukuran: 9),
                ),
                const SizedBox(height: 4),
                Text(
                  produk.nama,
                  style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                ),
                Text(
                  '${v?.label ?? produk.satuan}  ·  ${formatRupiah(v?.harga ?? produk.harga)}',
                  style: Huruf.isi(
                    context,
                    12.5,
                    warna: w.aksen,
                    tebal: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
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

class _Gelembung extends StatelessWidget {
  final PesanChat pesan;
  final Umkm umkm;
  const _Gelembung({required this.pesan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    if (pesan.infoPesanan) {
      return KartuInfoChat(
        pesan: pesan,
        labelTombol: 'Lacak pesanan',
        onBuka: (id) => bukaPesananDariChat(context, id),
      );
    }
    final w = context.wm;
    final saya = pesan.dariSaya;
    final lebarMaks = MediaQuery.sizeOf(context).width.clamp(0.0, 760.0) * 0.78;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (_, t, c) => Transform.scale(
        scale: 0.85 + 0.15 * t,
        alignment: saya ? Alignment.bottomRight : Alignment.bottomLeft,
        child: Opacity(opacity: t.clamp(0.0, 1.0), child: c),
      ),
      child: Align(
        alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: lebarMaks),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: BoxDecoration(
            color: saya ? WM.marun : w.kartu,
            border: saya ? null : Border.all(color: w.garis),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(saya ? 20 : 6),
              bottomRight: Radius.circular(saya ? 6 : 20),
            ),
          ),
          child: Column(
            crossAxisAlignment: saya
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (pesan.otomatis) ...[
                Text(
                  'BALASAN OTOMATIS',
                  style: Huruf.label(context, ukuran: 9),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                pesan.teks,
                style: Huruf.isi(
                  context,
                  14,
                  warna: saya ? Colors.white : w.teks,
                  tinggi: 1.45,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    saya
                        ? formatJam(pesan.waktu)
                        : '${umkm.nama} · ${formatJam(pesan.waktu)}',
                    style: Huruf.isi(
                      context,
                      10.5,
                      warna: saya ? Colors.white70 : w.teksLembut,
                    ),
                  ),
                  if (saya) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.done_all_rounded,
                      size: 14,
                      color: Colors.white70,
                    ),
                  ],
                ],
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
