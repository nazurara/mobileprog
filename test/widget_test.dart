import 'package:flutter_test/flutter_test.dart';
import 'package:mobileprog/data/dummy_data.dart';
import 'package:mobileprog/data/umkm_data.dart';
import 'package:mobileprog/models/product.dart';

void main() {
  test('Ada 6 kategori dan 6 UMKM, satu UMKM per kategori', () {
    expect(daftarKategori.length, 6);
    expect(daftarUmkmAwal.length, 6);
    for (final k in daftarKategori) {
      expect(
        umkmKategori(k),
        isNotNull,
        reason: 'Kategori $k belum punya UMKM',
      );
    }
  });

  test('Setiap produk terhubung ke UMKM yang benar', () {
    for (final p in daftarProdukAwal) {
      expect(p.umkm.id, p.umkmId);
      expect(
        p.umkm.kategori,
        p.kategori,
        reason: '${p.nama} beda kategori dengan UMKM-nya',
      );
      expect(p.varian, isNotEmpty, reason: '${p.nama} belum punya varian');
    }
  });

  test('Data produk bolak-balik Firestore tetap sama', () {
    for (final p in daftarProdukAwal) {
      final balik = Product.fromMap('${p.id}', p.toMap());
      expect(balik.nama, p.nama);
      expect(balik.harga, p.harga);
      expect(balik.varian.length, p.varian.length);
    }
  });

  test('Format rupiah sesuai desain', () {
    expect(rupiah(38000), 'Rp38.000');
    expect(rupiah(475000), 'Rp475.000');
  });

  test('Stok per varian dijumlahkan jadi stok produk', () {
    final p = Product.fromMap('99', {
      'nama': 'Uji',
      'kategori': 'Keripik',
      'deskripsi': '',
      'umkmId': 'x',
      'stok': 999,
      'varian': [
        {'label': '250 g', 'harga': 20000, 'stok': 3},
        {'label': '500 g', 'harga': 35000, 'stok': 0},
      ],
    });
    expect(p.stokPerVarian, isTrue);
    expect(p.stok, 3);
    expect(p.stokVarian(p.varian[0]), 3);
    expect(p.habisVarian(p.varian[1]), isTrue);
    expect(p.harga, 20000);
  });
}
