import 'package:flutter/material.dart';

import '../data/keranjang_data.dart';
import '../data/umkm_data.dart';
import '../models/umkm.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/minta_masuk.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';
import 'app_shell.dart' show TabToko, bukaTab;
import 'checkout_page.dart';

// File lain cukup meng-import keranjang_page.dart untuk memakai
// CartModel, Pesanan, Alamat, dll.
export '../data/keranjang_data.dart';
export 'alamat_form_page.dart';
export 'checkout_page.dart';

// =====================================================================
//  KERANJANG (dikelompokkan per UMKM)
//  Centang per toko / per barang, ubah jumlah, hapus (geser atau ikon
//  tong sampah, bisa dibatalkan), info voucher, lalu Checkout.
// =====================================================================

class KeranjangPage extends StatelessWidget {
  const KeranjangPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = CartModel.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([cart, AuthService.instance]),
      builder: (context, _) {
        if (!AuthService.instance.sudahLogin) {
          return const Scaffold(
            body: SafeArea(
              child: AjakanMasuk(
                ikon: Icons.shopping_cart_outlined,
                judul: 'Masuk untuk mulai belanja',
                teks:
                    'Keranjang tersimpan di akunmu, jadi bisa dilanjutkan '
                    'dari HP maupun laptop.',
              ),
            ),
          );
        }
        final kelompok = cart.perUmkm;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: cart.kosong
                ? const _Kosong()
                : _Isi(cart: cart, kelompok: kelompok),
          ),
          bottomNavigationBar: cart.kosong ? null : _BarCheckout(cart: cart),
        );
      },
    );
  }
}

class _Isi extends StatelessWidget {
  final CartModel cart;
  final Map<String, List<CartItem>> kelompok;

  const _Isi({required this.cart, required this.kelompok});

  Future<void> _hapusDipilih(BuildContext context) async {
    final n = cart.itemDipilih.length;
    if (n == 0) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus $n barang?', style: Huruf.judul(ctx, 20)),
        content: const Text(
          'Barang yang dicentang akan dihapus dari keranjang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya == true) cart.hapusDipilih();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final tepi = context.tepi;
    final lebar = !context.diHp;

    final daftarToko = [
      for (final e in kelompok.entries)
        _KartuToko(umkm: umkmById(e.key), barang: e.value, cart: cart),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(tepi, 8, tepi, 24),
      children: [
        BatasLebar(
          maks: 1100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JudulHalaman(
                'Keranjang',
                sub:
                    '${cart.totalItem} barang dari ${kelompok.length} UMKM '
                    'terpercaya',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Centang(nilai: cart.semuaDipilih, onUbah: cart.pilihSemua),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pilih semua (${cart.totalItem} barang)',
                      style: Huruf.isi(context, 14, tebal: FontWeight.w500),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: cart.itemDipilih.isEmpty ? 0.35 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: Tekan(
                      onTap: cart.itemDipilih.isEmpty
                          ? null
                          : () => _hapusDipilih(context),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          'Hapus',
                          style: Huruf.isi(
                            context,
                            13.5,
                            warna: w.aksen,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Layar lebar: kartu toko di kiri, info di kanan.
              if (lebar)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          for (var i = 0; i < daftarToko.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: MunculPelan(
                                jeda: i * 60,
                                child: daftarToko[i],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(flex: 2, child: _InfoSamping(cart: cart)),
                  ],
                )
              else ...[
                for (var i = 0; i < daftarToko.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: MunculPelan(jeda: i * 60, child: daftarToko[i]),
                  ),
                _InfoSamping(cart: cart),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KartuToko extends StatelessWidget {
  final Umkm umkm;
  final List<CartItem> barang;
  final CartModel cart;

  const _KartuToko({
    required this.umkm,
    required this.barang,
    required this.cart,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final semua = barang.every((b) => b.dipilih);
    final subtotal = barang.fold(0, (s, b) => s + b.subtotal);

    return Kartu(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Centang(nilai: semua, onUbah: (v) => cart.pilihToko(umkm.id, v)),
              const SizedBox(width: 10),
              Icon(Icons.storefront_outlined, size: 20, color: w.aksen),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      umkm.nama,
                      style: Huruf.isi(context, 14.5, tebal: FontWeight.w700),
                    ),
                    Text(
                      umkm.kota,
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),
              if (umkm.terverifikasi)
                Icon(Icons.verified_outlined, size: 18, color: w.hijau),
            ],
          ),
          Divider(height: 22, color: w.garis),
          for (final b in barang) _BarisBarang(item: b, cart: cart),
          Text(
            'Subtotal ${formatRupiah(subtotal)}',
            style: Huruf.isi(context, 12.5, warna: w.teksLembut),
          ),
        ],
      ),
    );
  }
}

class _BarisBarang extends StatelessWidget {
  final CartItem item;
  final CartModel cart;

  const _BarisBarang({required this.item, required this.cart});

  void _hapus(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final posisi = cart.indeksDari(item);
    cart.hapus(item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.produk.nama} dihapus dari keranjang'),
          duration: const Duration(seconds: 4),
          persist: false,
          action: SnackBarAction(
            label: 'BATAL',
            onPressed: () => cart.sisipkan(posisi, item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = item.produk;
    final maks = cart.batas(p, item.varian);

    return Dismissible(
      key: ValueKey('keranjang-${item.kunci}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _hapus(context),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 30),
              child: Centang(
                nilai: item.dipilih,
                onUbah: (_) => cart.toggle(item),
              ),
            ),
            const SizedBox(width: 10),
            FotoProduk(produk: p, ukuran: 82, sudut: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          p.nama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            14.5,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                      Tekan(
                        tooltip: 'Hapus',
                        onTap: () => _hapus(context),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: w.teksLembut,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.varian.label,
                    style: Huruf.isi(context, 12, warna: w.teksLembut),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatRupiah(item.harga),
                          style: Huruf.isi(
                            context,
                            15.5,
                            warna: w.aksen,
                            tebal: FontWeight.w800,
                          ),
                        ),
                      ),
                      StepperJumlah(
                        nilai: item.jumlah,
                        kecil: true,
                        onKurang: item.jumlah > 1
                            ? () => cart.kurang(item)
                            : null,
                        onTambah: item.jumlah < maks
                            ? () => cart.tambah(p, item.varian)
                            : null,
                      ),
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

/// Info voucher + jaminan belanja.
class _InfoSamping extends StatelessWidget {
  final CartModel cart;
  const _InfoSamping({required this.cart});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final v = daftarVoucher.isEmpty ? voucherBawaan.first : daftarVoucher.first;
    final kurang = v.minBelanja - cart.totalDipilih;

    return Column(
      children: [
        Kartu(
          warna: w.lembut,
          padding: const EdgeInsets.all(16),
          onTap: cart.itemDipilih.isEmpty
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckoutPage()),
                ),
          child: Row(
            children: [
              Icon(Icons.confirmation_number_outlined, color: w.aksen),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ada hemat ${formatRupiah(v.potonganTetap)} untuk sanak',
                      style: Huruf.isi(
                        context,
                        13.5,
                        warna: w.aksen,
                        tebal: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      kurang > 0
                          ? 'Tambah ${formatRupiah(kurang)} lagi untuk pakai '
                                '${v.kode}'
                          : 'Pakai kode ${v.kode} saat checkout',
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: w.aksen),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_user_outlined, size: 18, color: w.hijau),
            const SizedBox(width: 8),
            Text(
              'Belanja aman, dukung dapur lokal.',
              style: Huruf.isi(context, 12.5, warna: w.hijau),
            ),
          ],
        ),
      ],
    );
  }
}

class _BarCheckout extends StatelessWidget {
  final CartModel cart;
  const _BarCheckout({required this.cart});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final n = cart.jumlahDipilih;
    return BarBawah(
      kiri: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total $n barang',
            style: Huruf.isi(context, 12, warna: w.teksLembut),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: cart.totalDipilih.toDouble()),
            duration: const Duration(milliseconds: 350),
            builder: (context, nilai, _) => Text(
              formatRupiah(nilai.round()),
              style: Huruf.isi(
                context,
                21,
                warna: w.aksen,
                tebal: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      tombol: SizedBox(
        width: 170,
        child: TombolUtama(
          teks: 'Checkout ($n)',
          onPressed: n == 0
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CheckoutPage()),
                ),
        ),
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong();

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: MunculPelan(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: w.lembut,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shopping_cart_outlined,
                  size: 44,
                  color: w.aksen,
                ),
              ),
              const SizedBox(height: 18),
              Text('Keranjang masih kosong', style: Huruf.judul(context, 22)),
              const SizedBox(height: 6),
              Text(
                'Yuk, isi dengan oleh-oleh dari ranah Minang.',
                textAlign: TextAlign.center,
                style: Huruf.isi(context, 13.5, warna: w.teksLembut),
              ),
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
          ),
        ),
      ),
    );
  }
}
