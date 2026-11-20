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

// ----- Pesanan -----

Map<String, dynamic> pesananKeMap(Pesanan p) => {
  'no': p.no,
  'waktu': p.waktu.millisecondsSinceEpoch,
  'barang': p.barang.map(itemKeMap).toList(),
  'subtotal': p.subtotal,
  'ongkir': p.ongkir,
  'layanan': p.layanan,
  'diskon': p.diskon,
  'total': p.total,
  'metode': p.metodeBayar,
  'instruksi': p.instruksi,
  'noRek': p.noRekening,
  'kurir': p.kurir,
  'alamat': alamatKeMap(p.alamat),
  'status': p.status.name,
  'mulaiKemas': p.mulaiKemas?.millisecondsSinceEpoch,
  'ongkirToko': p.ongkirPerToko,
  'voucher': p.voucher,
};

Pesanan? pesananDariMap(Map<String, dynamic> m) {
  final barang = daftarMap(m['barang']).map(itemDariMap).nonNulls.toList();
  if (barang.isEmpty) return null;

  int n(String k) => (m[k] as num?)?.toInt() ?? 0;
  DateTime? t(Object? v) =>
      v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;

  return Pesanan(
    no: '${m['no']}',
    waktu: t(m['waktu']) ?? DateTime.now(),
    barang: barang,
    subtotal: n('subtotal'),
    ongkir: n('ongkir'),
    layanan: n('layanan'),
    diskon: n('diskon'),
    total: n('total'),
    metodeBayar: '${m['metode']}',
    instruksi: '${m['instruksi'] ?? ''}',
    noRekening: m['noRek'] as String?,
    kurir: '${m['kurir']}',
    alamat: alamatDariMap(Map<String, dynamic>.from(m['alamat'] as Map)),
    status: StatusPesanan.values.firstWhere(
      (s) => s.name == m['status'],
      orElse: () => StatusPesanan.dikemas,
    ),
    mulaiKemas: t(m['mulaiKemas']),
    ongkirPerToko: {
      for (final e in ((m['ongkirToko'] as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num?)?.toInt() ?? 0,
    },
    voucher: '${m['voucher'] ?? ''}',
  );
}
