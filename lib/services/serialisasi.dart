import '../data/dummy_data.dart';
import '../data/keranjang_data.dart';
import '../pages/varian_produk.dart';

// =====================================================================
//  KONVERSI DATA <-> MAP (untuk Firestore)
//  Produk hanya disimpan id-nya, lalu dicari lagi di katalog (produkById).
// =====================================================================

/// Mengubah isi List dari Firestore jadi daftar Map yang aman dipakai.
Iterable<Map<String, dynamic>> daftarMap(Object? v) => ((v as List?) ?? [])
    .whereType<Map>()
    .map((m) => Map<String, dynamic>.from(m));

// ----- Alamat -----

Map<String, dynamic> alamatKeMap(Alamat a) => {
  'nama': a.nama,
  'telp': a.telp,
  'provinsi': a.provinsi,
  'kota': a.kota,
  'kecamatan': a.kecamatan,
  'kodePos': a.kodePos,
  'jalan': a.jalan,
  'detail': a.detail,
  'label': a.label,
};

Alamat alamatDariMap(Map<String, dynamic> m) {
  String s(String k) => '${m[k] ?? ''}';
  return Alamat(
    nama: s('nama'),
    telp: s('telp'),
    provinsi: s('provinsi'),
    kota: s('kota'),
    kecamatan: s('kecamatan'),
    kodePos: s('kodePos'),
    jalan: s('jalan'),
    detail: s('detail'),
    label: s('label').isEmpty ? 'Rumah' : s('label'),
  );
}

// ----- Item keranjang -----

Map<String, dynamic> itemKeMap(CartItem i) => {
  'id': i.produk.id,
  'varian': i.varian.label,
  'harga': i.varian.harga,
  'jumlah': i.jumlah,
  'dipilih': i.dipilih,
};

/// Null kalau produknya sudah tidak ada di katalog.
CartItem? itemDariMap(Map<String, dynamic> m) {
  final id = (m['id'] as num?)?.toInt();
  final p = id == null ? null : produkById(id);
  if (p == null) return null;
  return CartItem(
    produk: p,
    varian: Varian('${m['varian']}', (m['harga'] as num).toInt()),
    jumlah: (m['jumlah'] as num).toInt(),
    dipilih: m['dipilih'] != false,
  );
}
