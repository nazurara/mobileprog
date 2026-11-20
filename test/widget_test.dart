import 'package:flutter_test/flutter_test.dart';
import 'package:mobileprog/data/dummy_data.dart';
import 'package:mobileprog/data/umkm_data.dart';
import 'package:mobileprog/models/product.dart';

void main() {
  test('Ada 6 kategori dan 6 UMKM, satu UMKM per kategori', () {
    expect(daftarKategori.length, 6);
    expect(daftarUmkm.length, 6);
    for (final k in daftarKategori) {
      expect(umkmKategori(k), isNotNull, reason: 'Kategori $k belum punya UMKM');
    }
  });

  test('Setiap produk terhubung ke UMKM yang benar', () {
    for (final p in daftarProduk) {
      expect(p.umkm.id, p.umkmId);
      expect(p.umkm.kategori, p.kategori,
          reason: '${p.nama} beda kategori dengan UMKM-nya');
    }
  });

  test('Format rupiah sesuai desain', () {
    expect(rupiah(38000), 'Rp38.000');
    expect(rupiah(475000), 'Rp475.000');
  });
}