import 'package:flutter/material.dart';

import '../data/keranjang_data.dart' show CartModel;
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/tekan.dart';
import '../widgets/ui_dasar.dart';

export '../models/product.dart' show Varian;

// =====================================================================
//  VARIAN PRODUK (ukuran/warna + harga + stok) + FORM PILIHAN
//
//  Varian ikut data produk (Product.varian), tersimpan di Firestore.
//  Produk tanpa varian otomatis dapat 1 pilihan "Standar".
//  Kalau setiap varian punya stok sendiri, stoknya ditampilkan per varian.
// =====================================================================

/// Hasil dari form: varian yang dipilih + jumlahnya.
class PilihanVarian {
  final Varian varian;
  final int jumlah;

  const PilihanVarian(this.varian, this.jumlah);
}

/// Daftar ukuran + harga untuk satu produk.
List<Varian> daftarVarian(Product p) {
  return p.varian.isNotEmpty ? p.varian : [Varian('Standar', p.harga)];
}

/// "Pilih warna" untuk produk yang variannya warna, selain itu "Pilih ukuran".
String judulVarian(Product p) {
  const warna = {'marun', 'hitam', 'merah', 'natural', 'putih', 'emas'};
  final semuaWarna =
      p.varian.isNotEmpty &&
      p.varian.every((v) => warna.contains(v.label.toLowerCase()));
  return semuaWarna ? 'Pilih warna' : 'Pilih ukuran';
}

/// Membuka form pilihan ukuran. Hasilnya null kalau ditutup tanpa memilih.
Future<PilihanVarian?> tampilkanFormVarian(
  BuildContext context,
  Product produk,
) {
  return showModalBottomSheet<PilihanVarian>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _FormVarian(produk: produk),
  );
}

class _FormVarian extends StatefulWidget {
  final Product produk;

  const _FormVarian({required this.produk});

  @override
  State<_FormVarian> createState() => _FormVarianState();
}

class _FormVarianState extends State<_FormVarian> {
  Product get _p => widget.produk;
  late final List<Varian> _daftar = daftarVarian(_p);

  /// Awal: varian termurah yang masih ada stoknya.
  late int _terpilih = () {
    final ada = [
      for (var i = 0; i < _daftar.length; i++)
        if (!_p.habisVarian(_daftar[i])) i,
    ];
    if (ada.isEmpty) return 0;
    ada.sort((a, b) => _daftar[a].harga.compareTo(_daftar[b].harga));
    return ada.first;
  }();
  int _jumlah = 1;

  Varian get _varian => _daftar[_terpilih];
  int get _maks => CartModel.instance.batas(_p, _varian);
  bool get _habis => _p.habisVarian(_varian);

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final total = _varian.harga * _jumlah;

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
            // ----- Ringkasan produk -----
            Row(
              children: [
                FotoProduk(produk: _p, ukuran: 76, sudut: 16),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _p.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Huruf.judul(context, 18),
                      ),
                      const SizedBox(height: 6),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          rupiah(_varian.harga),
                          key: ValueKey(_varian.label),
                          style: Huruf.isi(
                            context,
                            20,
                            warna: w.aksen,
                            tebal: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _habis
                            ? 'Stok habis'
                            : 'Stok ${_p.stokVarian(_varian)} ${_p.satuanStok}',
                        style: Huruf.isi(
                          context,
                          12,
                          warna: _habis ? Colors.red : w.hijau,
                          tebal: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: 30, color: w.garis),

            // ----- Pilihan varian -----
            Text(
              judulVarian(_p),
              style: Huruf.isi(context, 14, tebal: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < _daftar.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _BarisVarian(
                  varian: _daftar[i],
                  aktif: _terpilih == i,
                  habis: _p.habisVarian(_daftar[i]),
                  stok: _p.stokPerVarian ? _p.stokVarian(_daftar[i]) : null,
                  onTap: () => setState(() {
                    _terpilih = i;
                    _jumlah = 1;
                  }),
                ),
              ),
            const SizedBox(height: 10),

            // ----- Jumlah -----
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jumlah',
                    style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                  ),
                ),
                StepperJumlah(
                  nilai: _jumlah,
                  onKurang: _jumlah > 1
                      ? () => setState(() => _jumlah--)
                      : null,
                  onTambah: !_habis && _jumlah < _maks
                      ? () => setState(() => _jumlah++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ----- Tombol -----
            TombolUtama(
              teks: _habis
                  ? 'Varian ini habis'
                  : 'Masukkan keranjang • ${rupiah(total)}',
              ikon: _habis ? null : Icons.add_shopping_cart_rounded,
              onPressed: _habis
                  ? null
                  : () =>
                        Navigator.pop(context, PilihanVarian(_varian, _jumlah)),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisVarian extends StatelessWidget {
  final Varian varian;
  final bool aktif;
  final bool habis;
  final int? stok;
  final VoidCallback onTap;

  const _BarisVarian({
    required this.varian,
    required this.aktif,
    required this.habis,
    required this.stok,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final keterangan = habis
        ? 'Habis'
        : (stok != null && stok! <= 10 ? 'Sisa $stok' : null);

    return Tekan(
      onTap: onTap,
      skalaTekan: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: aktif ? w.lembut : w.kartu,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: aktif ? w.aksen : w.garis,
            width: aktif ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                aktif
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                key: ValueKey(aktif),
                color: aktif ? w.aksen : w.teksLembut,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                varian.label,
                style:
                    Huruf.isi(
                      context,
                      14,
                      tebal: FontWeight.w600,
                      warna: habis ? w.teksLembut : w.teks,
                    ).copyWith(
                      decoration: habis ? TextDecoration.lineThrough : null,
                    ),
              ),
            ),
            if (keterangan != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: habis
                      ? Colors.red.withValues(alpha: 0.1)
                      : w.emas.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  keterangan,
                  style: Huruf.isi(
                    context,
                    11,
                    warna: habis ? Colors.red : w.emas,
                    tebal: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(
              rupiah(varian.harga),
              style: Huruf.isi(
                context,
                14,
                warna: w.aksen,
                tebal: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
