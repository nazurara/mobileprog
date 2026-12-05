import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/keranjang_data.dart';
import '../data/umkm_data.dart';
import '../models/umkm.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/peta.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import '../widgets/ulasan_widgets.dart' show TombolUlasan;
import 'pesan_page.dart' show bukaChat;
import 'umkm_page.dart' show LogoToko;

// =====================================================================
//  LACAK PESANAN
//  Satu checkout bisa berisi beberapa kiriman (satu per UMKM). Status
//  tiap kiriman diubah oleh PENJUAL dari panel "Toko saya" dan langsung
//  terlihat di sini (real-time dari Firestore).
// =====================================================================

class LacakPesananPage extends StatefulWidget {
  /// Salah satu kiriman; kiriman lain dengan nomor sama tampil sebagai tab.
  final Pesanan pesanan;

  const LacakPesananPage({super.key, required this.pesanan});

  @override
  State<LacakPesananPage> createState() => _LacakPesananPageState();
}

class _LacakPesananPageState extends State<LacakPesananPage> {
  late String _idAktif = widget.pesanan.id;
  bool _memproses = false;

  Future<void> _ubah(
    Pesanan p,
    StatusPesanan s,
    String ket,
    String pesan,
  ) async {
    setState(() => _memproses = true);
    try {
      await PesananService.ubahStatus(p, s, ket: ket);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(pesan)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui pesanan. Coba lagi.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _batalkan(Pesanan p) async {
    final alasan = await pilihAlasanBatal(context, p);
    if (alasan == null || !mounted) return;
    setState(() => _memproses = true);
    try {
      final refund = await PesananService.batalkan(p, ket: alasan);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              refund == null
                  ? 'Pesanan dibatalkan'
                  : 'Pesanan dibatalkan. Dana ${formatRupiah(refund.jumlah)} sedang dikembalikan.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal membatalkan pesanan. Coba lagi.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  void _hubungiKurir(Pesanan p, Umkm umkm) {
    showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) {
        final w = ctx.wm;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hubungi kurir', style: Huruf.judul(ctx, 22)),
                const SizedBox(height: 6),
                Text(
                  'Kurir belum terhubung langsung ke aplikasi. Gunakan nomor resi '
                  'untuk melacak di situs ekspedisi, atau tanyakan ke penjual.',
                  style: Huruf.isi(ctx, 13, warna: w.teksLembut, tinggi: 1.45),
                ),
                const SizedBox(height: 16),
                Kartu(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No. resi',
                              style: Huruf.isi(ctx, 11.5, warna: w.teksLembut),
                            ),
                            Text(
                              p.resi,
                              style: Huruf.isi(ctx, 15, tebal: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Tekan(
                        tooltip: 'Salin',
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: p.resi));
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(content: Text('No. resi disalin')),
                            );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(Icons.copy_rounded, color: w.aksen),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TombolUtama(
                  teks: 'Tanya ${umkm.nama}',
                  ikon: Icons.chat_bubble_outline_rounded,
                  onPressed: () {
                    Navigator.pop(ctx);
                    bukaChat(context, umkm);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tombolBawah(Pesanan p, Umkm umkm) {
    Widget dua(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    final tanya = TombolUtama(
      teks: 'Tanya penjual',
      sekunder: true,
      onPressed: () => bukaChat(context, umkm),
    );

    switch (p.status) {
      case StatusPesanan.menunggu:
        return dua(
          TombolUtama(
            teks: 'Batalkan',
            sekunder: true,
            onPressed: _memproses ? null : () => _batalkan(p),
          ),
          TombolUtama(
            teks: 'Sudah bayar',
            memuat: _memproses,
            onPressed: () => _ubah(
              p,
              StatusPesanan.dibayar,
              'Pembayaran diterima',
              'Pembayaran diterima',
            ),
          ),
        );
      case StatusPesanan.dikirim:
        return dua(
          TombolUtama(
            teks: 'Hubungi kurir',
            sekunder: true,
            onPressed: () => _hubungiKurir(p, umkm),
          ),
          TombolUtama(
            teks: 'Pesanan diterima',
            memuat: _memproses,
            onPressed: () => _ubah(
              p,
              StatusPesanan.selesai,
              'Diterima pembeli',
              'Terima kasih! Jangan lupa beri ulasan, ya.',
            ),
          ),
        );
      case StatusPesanan.dibayar:
      case StatusPesanan.dikemas:
        return dua(
          TombolUtama(
            teks: 'Batalkan pesanan',
            sekunder: true,
            memuat: _memproses,
            onPressed: _memproses ? null : () => _batalkan(p),
          ),
          TombolUtama(
            teks: 'Tanya penjual',
            onPressed: () => bukaChat(context, umkm),
          ),
        );
      default:
        return tanya;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tepi = context.tepi;

    return ListenableBuilder(
      listenable: PesananModel.instance,
      builder: (context, _) {
        final model = PesananModel.instance;
        final grup = model.grup(widget.pesanan.no);
        final daftar = grup.isEmpty ? [widget.pesanan] : grup;
        final p = daftar.firstWhere(
          (x) => x.id == _idAktif,
          orElse: () => daftar.first,
        );
        final umkm = umkmById(p.umkmId);
        final lebar = context.lebarLayar >= 900;

        final kiri = <Widget>[
          _KartuStatus(pesanan: p, umkm: umkm),
          if (p.refund != null) ...[
            const SizedBox(height: 14),
            _KartuRefund(refund: p.refund!),
          ],
          const SizedBox(height: 14),
          _KartuPeta(pesanan: p, umkm: umkm),
        ];
        final kanan = <Widget>[
          _Perjalanan(pesanan: p, umkm: umkm),
          const SizedBox(height: 18),
          _KartuAlamat(alamat: p.alamat),
          const SizedBox(height: 14),
          _KartuBarang(pesanan: p),
        ];

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
              children: [
                BatasLebar(
                  maks: 1100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JudulHalaman('Lacak pesanan', sub: 'No. ${p.no}'),
                      const SizedBox(height: 12),
                      if (daftar.length > 1) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var k = 0; k < daftar.length; k++)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _ChipKiriman(
                                    label:
                                        'Kiriman ${k + 1} • ${daftar[k].barang.first.produk.nama.split(' ').last}',
                                    aktif: daftar[k].id == p.id,
                                    onTap: () =>
                                        setState(() => _idAktif = daftar[k].id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: KeyedSubtree(
                          key: ValueKey(p.id),
                          child: lebar
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: Column(children: kiri)),
                                    const SizedBox(width: 24),
                                    Expanded(child: Column(children: kanan)),
                                  ],
                                )
                              : Column(
                                  children: [
                                    ...kiri,
                                    const SizedBox(height: 22),
                                    ...kanan,
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _tombolBawah(p, umkm),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
//  KOMPONEN
// ---------------------------------------------------------------------

class _ChipKiriman extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipKiriman({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Tekan(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: aktif ? w.aksen : w.lembut,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: Huruf.isi(
            context,
            12.5,
            warna: aktif ? Colors.white : w.aksen,
            tebal: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _KartuStatus extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _KartuStatus({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final kurir = kurirDariNama(p.kurir);
    final perkiraan = (p.waktuStatus(StatusPesanan.dikirim) ?? p.waktu).add(
      Duration(days: kurir.hari),
    );

    final judul = switch (p.status) {
      StatusPesanan.menunggu => 'Bayar sebelum ${formatTanggal(p.batasBayar)}',
      StatusPesanan.dibayar => 'Menunggu konfirmasi ${umkm.nama}',
      StatusPesanan.dikemas || StatusPesanan.dikirim =>
        'Tiba ${formatTanggalPendek(perkiraan)}, sebelum 18.00',
      StatusPesanan.selesai =>
        'Diterima ${formatTanggal(p.waktuStatus(StatusPesanan.selesai) ?? p.waktu)}',
      StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
    };
    final warna = warnaStatus(p.status);

    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              labelStatus(p.status),
              style: Huruf.isi(
                context,
                11.5,
                warna: warna,
                tebal: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(judul, style: Huruf.judul(context, 21)),
          const SizedBox(height: 6),
          Text(
            '${kurir.nama}  •  ${p.resi.isEmpty ? 'No. resi menyusul' : p.resi}',
            style: Huruf.isi(context, 12.5, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

/// Progres paket di rute (0 = di toko, 1 = sampai). Saat dikirim, posisi
/// kurir maju mengikuti waktu sejak dikirim dibanding lama perkiraan kurir.
double progresRute(Pesanan p) {
  switch (p.status) {
    case StatusPesanan.menunggu:
    case StatusPesanan.dibayar:
    case StatusPesanan.dibatalkan:
      return 0;
    case StatusPesanan.dikemas:
      return 0.02;
    case StatusPesanan.selesai:
      return 1;
    case StatusPesanan.dikirim:
      final mulai = p.waktuStatus(StatusPesanan.dikirim) ?? p.waktu;
      final lama = Duration(days: kurirDariNama(p.kurir).hari).inMinutes;
      final jalan = DateTime.now().difference(mulai).inMinutes;
      return (0.12 + 0.8 * (jalan / lama)).clamp(0.12, 0.92);
  }
}

class _KartuPeta extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _KartuPeta({required this.pesanan, required this.umkm});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final asal = umkm.punyaLokasi
        ? LatLng(umkm.lat!, umkm.lng!)
        : titikAlamat(umkm.kota, 'Sumatera Barat');
    final tujuan = titikAlamat(p.alamat.kota, p.alamat.provinsi);
    final jarak = jarakKm(asal, tujuan);
    final kotaTujuan = p.alamat.kota.replaceFirst(
      RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
      '',
    );
    final batal = p.status == StatusPesanan.dibatalkan;
    final progres = progresRute(p);

    final keterangan = switch (p.status) {
      StatusPesanan.menunggu => 'Menunggu pembayaran',
      StatusPesanan.dibayar => 'Menunggu dikemas penjual',
      StatusPesanan.dikemas => 'Paket disiapkan di ${umkm.kota}',
      StatusPesanan.dikirim =>
        'Dalam perjalanan • ${(progres * 100).round()}% rute',
      StatusPesanan.selesai => 'Paket sudah sampai',
      StatusPesanan.dibatalkan => 'Pengiriman dibatalkan',
    };

    return Kartu(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SizedBox(
              height: context.diHp ? 230 : 300,
              child: Stack(
                children: [
                  _PetaRute(
                    asal: asal,
                    tujuan: tujuan,
                    progres: progres,
                    umkm: umkm,
                    kecil: true,
                  ),
                  if (batal)
                    Positioned.fill(
                      child: ColoredBox(color: w.kartu.withValues(alpha: 0.55)),
                    ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Tekan(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: Text('Rute ${p.no}')),
                            body: _PetaRute(
                              asal: asal,
                              tujuan: tujuan,
                              progres: progres,
                              umkm: umkm,
                            ),
                          ),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: w.kartu,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.open_in_full_rounded,
                          size: 17,
                          color: w.aksen,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      batal
                          ? Icons.block_rounded
                          : Icons.local_shipping_rounded,
                      size: 18,
                      color: batal ? Colors.red.shade400 : w.aksen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        keterangan,
                        style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progres),
                    duration: const Duration(milliseconds: 1400),
                    curve: Curves.easeInOutCubic,
                    builder: (_, t, _) => LinearProgressIndicator(
                      value: t,
                      minHeight: 6,
                      color: w.aksen,
                      backgroundColor: w.lembut,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _Ujung(
                        ikon: Icons.storefront_rounded,
                        judul: umkm.kota,
                        sub: 'Asal',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        children: [
                          Text(
                            '± ${jarak.round()} km',
                            style: Huruf.isi(
                              context,
                              12,
                              warna: w.aksen,
                              tebal: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Kurir ${p.kurir}',
                            style: Huruf.isi(context, 11, warna: w.teksLembut),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _Ujung(
                        ikon: Icons.home_rounded,
                        judul: kotaTujuan.isEmpty ? 'Tujuan' : kotaTujuan,
                        sub: 'Tujuan',
                        kanan: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Posisi kurir simulasi • titik tujuan perkiraan menurut kota',
                  style: Huruf.isi(context, 10.5, warna: w.teksLembut),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Ujung extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String sub;
  final bool kanan;

  const _Ujung({
    required this.ikon,
    required this.judul,
    required this.sub,
    this.kanan = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final teks = Column(
      crossAxisAlignment: kanan
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(sub, style: Huruf.isi(context, 11, warna: w.teksLembut)),
        Text(
          judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
        ),
      ],
    );
    final lingkar = Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color: w.lembut, shape: BoxShape.circle),
      child: Icon(ikon, size: 16, color: w.aksen),
    );
    return Row(
      mainAxisAlignment: kanan
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: kanan
          ? [Flexible(child: teks), const SizedBox(width: 8), lingkar]
          : [lingkar, const SizedBox(width: 8), Flexible(child: teks)],
    );
  }
}

/// Peta rute: toko -> tujuan mengikuti jalan asli, jalur yang sudah
/// ditempuh berwarna penuh, kurir bergerak (animasi) ke posisinya.
/// Di peta besar ada tombol Peta / Satelit.
class _PetaRute extends StatefulWidget {
  final LatLng asal;
  final LatLng tujuan;
  final double progres;
  final Umkm umkm;
  final bool kecil;

  const _PetaRute({
    required this.asal,
    required this.tujuan,
    required this.progres,
    required this.umkm,
    this.kecil = false,
  });

  @override
  State<_PetaRute> createState() => _PetaRuteState();
}

class _PetaRuteState extends State<_PetaRute> {
  RuteJalan? _jalan;
  bool _satelit = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(covariant _PetaRute lama) {
    super.didUpdateWidget(lama);
    if (lama.asal != widget.asal || lama.tujuan != widget.tujuan) {
      _jalan = null;
      _muat();
    }
  }

  Future<void> _muat() async {
    final r = await ambilRuteJalan(widget.asal, widget.tujuan);
    if (mounted && r != null) setState(() => _jalan = r);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final asal = widget.asal;
    final tujuan = widget.tujuan;
    final rute = _jalan?.titik ?? ruteMelengkung(asal, tujuan);
    final asli = _jalan != null;

    final peta = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: widget.progres),
      duration: const Duration(milliseconds: 1600),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final kurir = titikDiRuteMenurutJarak(rute, t);
        final ditempuh = ruteDitempuh(rute, t);
        return PetaDasar(
          satelit: _satelit,
          bisaDigeser: !widget.kecil,
          pas: CameraFit.coordinates(
            coordinates: rute,
            padding: EdgeInsets.fromLTRB(50, widget.kecil ? 70 : 90, 50, 40),
            maxZoom: 14,
          ),
          lapisan: [
            PolylineLayer(
              polylines: [
                // Seluruh rute (seperti garis biru di Google Maps).
                Polyline(
                  points: rute,
                  strokeWidth: asli ? 6 : 4,
                  color: asli
                      ? const Color(0xFF8AB4F8)
                      : w.aksen.withValues(alpha: 0.45),
                  borderStrokeWidth: asli ? 2 : 0,
                  borderColor: const Color(0xFF3B6FD1),
                  pattern: asli
                      ? const StrokePattern.solid()
                      : const StrokePattern.dotted(spacingFactor: 2),
                ),
                if (t > 0)
                  Polyline(
                    points: ditempuh,
                    strokeWidth: 6,
                    color: w.aksen,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white.withValues(alpha: 0.9),
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                markerPin(
                  tujuan,
                  PinPeta(ikon: Icons.home_rounded, warna: w.hijau),
                ),
                markerPin(
                  asal,
                  PinPeta(
                    isi: LogoToko(
                      umkm: widget.umkm,
                      ukuran: 38,
                      bingkai: false,
                    ),
                  ),
                ),
                if (t > 0.02 && t < 1)
                  Marker(
                    point: kurir,
                    width: 60,
                    height: 60,
                    child: const _KurirBerdenyut(),
                  ),
              ],
            ),
          ],
        );
      },
    );

    if (widget.kecil) return peta;

    return Stack(
      children: [
        Positioned.fill(child: peta),
        // Tombol Peta / Satelit
        Positioned(
          right: 12,
          bottom: 28,
          child: TombolLapisanPeta(
            satelit: _satelit,
            onTap: () => setState(() => _satelit = !_satelit),
          ),
        ),
        // Jarak & waktu tempuh lewat jalan.
        if (_jalan != null)
          Positioned(
            left: 12,
            bottom: 28,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 3,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Text(
                  '${_jalan!.km.toStringAsFixed(0)} km lewat jalan'
                  ' · ±${_waktu(_jalan!.menit)}',
                  style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _waktu(double menit) {
    if (menit < 60) return '${menit.round()} mnt';
    final j = menit ~/ 60;
    final m = (menit % 60).round();
    return m == 0 ? '$j jam' : '$j jam $m mnt';
  }
}

/// Ikon kurir dengan lingkaran yang berdenyut.
class _KurirBerdenyut extends StatefulWidget {
  const _KurirBerdenyut();

  @override
  State<_KurirBerdenyut> createState() => _KurirBerdenyutState();
}

class _KurirBerdenyutState extends State<_KurirBerdenyut>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 24 + 34 * _c.value,
            height: 24 + 34 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: w.aksen.withValues(alpha: 0.35 * (1 - _c.value)),
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: w.aksen, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Icon(Icons.local_shipping_rounded, size: 18, color: w.aksen),
          ),
        ],
      ),
    );
  }
}

/// "Perjalanan oleh-olehmu": dari riwayat status, terbaru di atas.
class _Perjalanan extends StatelessWidget {
  final Pesanan pesanan;
  final Umkm umkm;

  const _Perjalanan({required this.pesanan, required this.umkm});

  String _judul(StatusPesanan s) => switch (s) {
    StatusPesanan.menunggu => 'Pesanan dibuat',
    StatusPesanan.dibayar => 'Pembayaran dikonfirmasi',
    StatusPesanan.dikemas => 'Dikemas oleh ${umkm.nama}',
    StatusPesanan.dikirim => 'Dijemput kurir di ${umkm.kota}',
    StatusPesanan.selesai => 'Pesanan diterima',
    StatusPesanan.dibatalkan => 'Pesanan dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final langkah =
        (p.riwayat.isEmpty
                ? [RiwayatStatus(StatusPesanan.menunggu, p.waktu)]
                : p.riwayat)
            .reversed
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Perjalanan oleh-olehmu', style: Huruf.judul(context, 21)),
        const SizedBox(height: 14),
        for (var i = 0; i < langkah.length; i++)
          MunculPelan(
            jeda: i * 60,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 26,
                    child: Column(
                      children: [
                        Container(
                          width: i == 0 ? 22 : 16,
                          height: i == 0 ? 22 : 16,
                          margin: EdgeInsets.only(top: i == 0 ? 0 : 3),
                          decoration: BoxDecoration(
                            color: i == 0 ? w.aksen : w.lembut,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            langkah[i].status == StatusPesanan.dibatalkan
                                ? Icons.close_rounded
                                : Icons.check_rounded,
                            size: i == 0 ? 14 : 11,
                            color: i == 0 ? Colors.white : w.aksen,
                          ),
                        ),
                        if (i < langkah.length - 1)
                          Expanded(child: Container(width: 2, color: w.garis)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _judul(langkah[i].status),
                            style: Huruf.isi(
                              context,
                              14,
                              tebal: i == 0 ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              formatTanggal(langkah[i].waktu),
                              if (langkah[i].ket.isNotEmpty) langkah[i].ket,
                            ].join(' • '),
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: w.teksLembut,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _KartuAlamat extends StatelessWidget {
  final Alamat alamat;
  const _KartuAlamat({required this.alamat});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Kartu(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.location_on_outlined, color: w.aksen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${alamat.nama} • ${alamat.label}',
                  style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  alamat.lengkap,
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
        ],
      ),
    );
  }
}

class _KartuBarang extends StatelessWidget {
  final Pesanan pesanan;

  const _KartuBarang({required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = pesanan;
    final selesai = p.status == StatusPesanan.selesai;
    return Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selesai) ...[
            Text(
              'Pesanan sudah diterima. Bagikan kato sanak lewat ulasan!',
              style: Huruf.isi(
                context,
                12.5,
                warna: w.emas,
                tebal: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final b in p.barang) ...[
            Row(
              children: [
                FotoProduk(produk: b.produk, ukuran: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.produk.nama,
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w700),
                      ),
                      Text(
                        '${b.varian.label} × ${b.jumlah}',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatRupiah(b.subtotal),
                  style: Huruf.isi(
                    context,
                    13.5,
                    warna: w.aksen,
                    tebal: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (selesai) ...[
              const SizedBox(height: 8),
              TombolUlasan(pesanan: p, item: b),
            ],
            const SizedBox(height: 12),
          ],
          Divider(height: 8, color: w.garis),
          BarisRincian('Ongkir', formatRupiah(p.ongkir)),
          if (p.diskon > 0)
            BarisRincian(
              'Potongan',
              '−${formatRupiah(p.diskon)}',
              warnaNilai: w.hijau,
            ),
          BarisRincian(
            'Total kiriman ini',
            formatRupiah(p.total),
            tebal: true,
            warnaNilai: w.aksen,
          ),
        ],
      ),
    );
  }
}

/// Info pengembalian dana (simulasi) untuk pesanan yang dibatalkan.
class _KartuRefund extends StatelessWidget {
  final Refund refund;

  const _KartuRefund({required this.refund});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final selesai = DateTime.now().difference(refund.waktu).inDays >= 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: w.hijauLatar,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.currency_exchange_rounded, color: w.hijau),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selesai
                      ? 'Dana sudah dikembalikan'
                      : 'Dana sedang dikembalikan',
                  style: Huruf.isi(
                    context,
                    14,
                    tebal: FontWeight.w700,
                    warna: w.hijau,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatRupiah(refund.jumlah)} ke ${refund.tujuan} • '
                  '${selesai ? 'selesai' : '1–3 hari kerja'} (simulasi)',
                  style: Huruf.isi(context, 12.5, warna: w.teks, tinggi: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lembar pilihan alasan pembatalan. Hasil null = tidak jadi membatalkan.
Future<String?> pilihAlasanBatal(BuildContext context, Pesanan p) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _LembarAlasan(pesanan: p),
  );
}

class _LembarAlasan extends StatefulWidget {
  final Pesanan pesanan;

  const _LembarAlasan({required this.pesanan});

  @override
  State<_LembarAlasan> createState() => _LembarAlasanState();
}

class _LembarAlasanState extends State<_LembarAlasan> {
  static const _pilihan = [
    'Berubah pikiran',
    'Salah pilih varian atau jumlah',
    'Ingin mengganti alamat pengiriman',
    'Ingin mengganti metode pembayaran',
    'Waktu pengiriman terlalu lama',
    'Lainnya',
  ];

  String? _dipilih;
  final _lain = TextEditingController();

  @override
  void dispose() {
    _lain.dispose();
    super.dispose();
  }

  String? get _hasil {
    if (_dipilih == null) return null;
    if (_dipilih == 'Lainnya') {
      final t = _lain.text.trim();
      return t.isEmpty ? null : t;
    }
    return _dipilih;
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = widget.pesanan;
    final nama = umkmById(p.umkmId).nama;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          18 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Batalkan pesanan?', style: Huruf.judul(context, 22)),
            const SizedBox(height: 6),
            Text(
              p.perluRefund
                  ? 'Kiriman dari $nama akan dibatalkan. Dana ${formatRupiah(p.total)} '
                        'dikembalikan ke ${p.metodeBayar} dalam 1–3 hari kerja.'
                  : 'Kiriman dari $nama akan dibatalkan.',
              style: Huruf.isi(context, 13, warna: w.teksLembut, tinggi: 1.45),
            ),
            const SizedBox(height: 14),
            Text(
              'Kenapa dibatalkan?',
              style: Huruf.isi(context, 14, tebal: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            RadioGroup<String>(
              groupValue: _dipilih,
              onChanged: (v) => setState(() => _dipilih = v),
              child: Column(
                children: [
                  for (final a in _pilihan)
                    RadioListTile<String>(
                      value: a,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(a, style: Huruf.isi(context, 13.5)),
                    ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _dipilih == 'Lainnya'
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      child: TextField(
                        controller: _lain,
                        autofocus: true,
                        maxLength: 120,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Tulis alasannya…',
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: 6),
            Text(
              'Alasan ini dikirim ke penjual lewat chat.',
              style: Huruf.isi(context, 12, warna: w.teksLembut),
            ),
            const SizedBox(height: 12),
            TombolUtama(
              teks: 'Batalkan pesanan',
              onPressed: _hasil == null
                  ? null
                  : () => Navigator.pop(context, _hasil),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tidak jadi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
