import '../models/product.dart';
import '../models/umkm.dart';
import 'chat_data.dart' show PesanChat;
import 'keranjang_data.dart';
import 'umkm_data.dart' show produkUmkm;

// =====================================================================
//  ASISTEN TOKO (chatbot di chat pembeli <-> UMKM)
//
//  Urutan menjawab:
//   1. Pertanyaan dari menu bantuan (status pembayaran, pengiriman, dll.)
//      dijawab PASTI dari data pesanan pembeli di toko ini.
//   2. Pertanyaan lain dicocokkan dengan tanya-jawab toko (kata kunci
//      yang diatur penjual di Atur Toko).
//   3. Kalau tidak cocok: pesan "penjual akan membalas".
//  Tanpa AI, jadi tidak perlu paket/biaya tambahan.
// =====================================================================

/// Pertanyaan menu bantuan (dijawab pasti dari data pesanan).
const String tanyaBayar = 'Apakah pembayaran saya sudah dikonfirmasi?';
const String tanyaKirim = 'Kapan barang saya akan dikirim?';
const String tanyaSampai = 'Kapan pesanan saya akan sampai?';
const String tanyaBatal = 'Bagaimana cara membatalkan pesanan?';
const String tanyaAlamat = 'Saya ingin mengubah alamat pengiriman';

class AsistenToko {
  AsistenToko._();

  /// Menu bantuan untuk toko ini: pertanyaan pesanan (kalau punya pesanan)
  /// + pertanyaan cepat dari tanya-jawab toko.
  static List<String> menu(Umkm umkm, List<Pesanan> pesanan) => [
    if (pesanan.isNotEmpty) ...[tanyaBayar, tanyaKirim, tanyaSampai],
    ...umkm.pertanyaanCepat.take(4),
  ];

  /// Jawaban untuk [pertanyaan]. Hasil: (teks, selalu false = bukan AI).
  static Future<(String, bool)> jawab({
    required Umkm umkm,
    required String pertanyaan,
    required List<PesanChat> riwayat,
    required List<Pesanan> pesanan,
    Product? produk,
  }) async {
    final t = pertanyaan.trim();

    // 1. Menu bantuan -> jawaban pasti.
    final pasti = _jawabPesanan(t, pesanan, umkm);
    if (pasti != null) return (pasti, false);

    // 2. Tanya-jawab kata kunci, lalu pesan umum.
    final tj = umkm.cariJawaban(t);
    if (tj != null) {
      return (tj.jawab.replaceAll('{stok}', _teksStok(umkm)), false);
    }
    final nama = umkm.pemilik.isNotEmpty
        ? umkm.pemilik.split(' ').first
        : 'penjual';
    return (
      'Pesanmu sudah kami terima, sanak. $nama akan membalas secepatnya '
          '(biasanya dalam beberapa jam).',
      false,
    );
  }

  // -------------------------------------------------------------------
  //  JAWABAN PASTI DARI DATA PESANAN
  // -------------------------------------------------------------------

  static String? _jawabPesanan(String t, List<Pesanan> daftar, Umkm umkm) {
    final q = t.toLowerCase();
    final menuBayar = t == tanyaBayar;
    final menuKirim = t == tanyaKirim;
    final menuSampai = t == tanyaSampai;
    final menuBatal = t == tanyaBatal;
    final menuAlamat = t == tanyaAlamat;
    if (!(menuBayar || menuKirim || menuSampai || menuBatal || menuAlamat)) {
      return null;
    }
    if (daftar.isEmpty) {
      return 'Belum ada pesanan sanak di ${umkm.nama}. '
          'Kalau sudah memesan, cek menu Profil > Pesanan saya, ya.';
    }
    // Pesanan aktif terbaru (belum selesai/batal), kalau tidak ada pakai yang terakhir.
    final aktif = daftar
        .where(
          (p) =>
              p.status != StatusPesanan.selesai &&
              p.status != StatusPesanan.dibatalkan,
        )
        .toList();
    final p = (aktif.isNotEmpty ? aktif : daftar).first;
    final no = p.no;
    final hari = kurirDariNama(p.kurir).hari;

    if (menuAlamat) {
      return switch (p.status) {
        StatusPesanan.dikirim || StatusPesanan.selesai =>
          'Pesanan $no sudah dikirim, jadi alamatnya tidak bisa diubah lagi. '
              'Hubungi kurir ${p.kurir} dengan nomor resi ${p.resi.isEmpty ? '-' : p.resi}, ya.',
        StatusPesanan.dibatalkan =>
          'Pesanan $no sudah dibatalkan. Silakan pesan ulang dengan alamat yang benar.',
        _ =>
          'Baik, sanak. Tuliskan alamat baru lengkap (nama, nomor HP, jalan, '
              'kecamatan, kota, kode pos) di chat ini. Penjual akan mengecek '
              'sebelum paket $no dikirim. Kalau mendesak, pesanan juga bisa '
              'dibatalkan lalu dipesan ulang dengan alamat baru.',
      };
    }
    if (menuBatal) {
      return p.bisaDibatalkan
          ? 'Pesanan $no masih bisa dibatalkan selama belum dikirim. '
                'Ketuk "Batalkan pesanan" di bawah, atau buka Lacak pesanan > Batalkan pesanan.'
                '${p.perluRefund ? ' Dana ${rupiah(p.total)} akan dikembalikan ke ${p.metodeBayar}.' : ''}'
          : 'Pesanan $no sudah ${labelStatusPendek(p.status).toLowerCase()}, '
                'jadi tidak bisa dibatalkan lagi.';
    }
    if (menuBayar || q.contains('bayar')) {
      return switch (p.status) {
        StatusPesanan.menunggu =>
          'Pembayaran pesanan $no belum kami terima. Selesaikan sebelum '
              '${formatTanggal(p.batasBayar)} lewat ${p.metodeBayar}, ya.',
        StatusPesanan.dibayar =>
          p.cod
              ? 'Pesanan $no memakai COD, jadi dibayar saat paket tiba. '
                    'Penjual sedang mengecek pesananmu.'
              : 'Pembayaran pesanan $no sudah diterima ✅. Penjual sedang mengecek '
                    'pesananmu dan akan segera mengemasnya.',
        StatusPesanan.dikemas ||
        StatusPesanan.dikirim ||
        StatusPesanan.selesai =>
          'Pembayaran pesanan $no sudah dikonfirmasi ✅ '
              '(${labelStatusPendek(p.status).toLowerCase()}).',
        StatusPesanan.dibatalkan =>
          'Pesanan $no dibatalkan.'
              '${p.refund != null ? ' Dana ${rupiah(p.refund!.jumlah)} dikembalikan ke ${p.refund!.tujuan} dalam 1-3 hari kerja.' : ''}',
      };
    }
    if (menuKirim) {
      return switch (p.status) {
        StatusPesanan.menunggu =>
          'Pesanan $no akan dikemas setelah pembayaran diterima.',
        StatusPesanan.dibayar =>
          'Pesanan $no sedang menunggu konfirmasi penjual. Biasanya dikemas '
              'dan dikirim dalam 1×24 jam kerja.',
        StatusPesanan.dikemas =>
          'Pesanan $no sedang dikemas 📦 dan akan segera diserahkan ke kurir ${p.kurir}.',
        StatusPesanan.dikirim =>
          'Pesanan $no sudah dikirim lewat ${p.kurir}'
              '${p.resi.isEmpty ? '' : ' dengan nomor resi ${p.resi}'} 🚚.',
        StatusPesanan.selesai =>
          'Pesanan $no sudah sampai. Terima kasih, sanak!',
        StatusPesanan.dibatalkan => 'Pesanan $no sudah dibatalkan.',
      };
    }
    // menuSampai
    final dikirim = p.waktuStatus(StatusPesanan.dikirim);
    return switch (p.status) {
      StatusPesanan.dikirim =>
        'Pesanan $no sedang dalam perjalanan. Perkiraan tiba sekitar '
            '${formatTanggal((dikirim ?? DateTime.now()).add(Duration(days: hari)))} '
            '(kurir ${p.kurir}, $hari hari). Pantau di "Lacak paket", ya.',
      StatusPesanan.selesai => 'Pesanan $no sudah sampai. Selamat menikmati!',
      StatusPesanan.dibatalkan => 'Pesanan $no sudah dibatalkan.',
      _ =>
        'Pesanan $no belum dikirim. Setelah dikirim, perjalanan dengan '
            '${p.kurir} sekitar $hari hari.',
    };
  }

  static String _teksStok(Umkm umkm) {
    final daftar = produkUmkm(umkm.id);
    if (daftar.isEmpty) return 'Stok sedang kami perbarui, sanak.';
    return 'Stok saat ini:\n${daftar.map((x) => x.habis ? '• ${x.nama}: habis' : '• ${x.nama}: ${x.stok} ${x.satuanStok}').join('\n')}';
  }
}
