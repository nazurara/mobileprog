import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'auth_service.dart';

// =====================================================================
//  FOTO DARI GALERI
//  Firebase Storage butuh paket berbayar (Blaze), jadi foto yang dipilih
//  penjual dikecilkan lalu disimpan sebagai teks base64 di Firestore:
//    foto/{id} = { data, umkmId, uid, dibuat }
//  Kolom "gambar" produk / "foto" toko berisi "foto:{id}".
//  Widget Gambar (widgets/gambar.dart) otomatis menampilkannya.
// =====================================================================

const String awalanFoto = 'foto:';

/// Foto terlalu besar untuk disimpan walau sudah dikecilkan.
class FotoTerlaluBesar implements Exception {
  const FotoTerlaluBesar();
}

class FotoService {
  FotoService._();

  static CollectionReference<Map<String, dynamic>> get _koleksi =>
      FirebaseFirestore.instance.collection('foto');

  /// Batas aman ukuran foto (dokumen Firestore maks. 1 MB, base64 +33%).
  static const int _maksByte = 690 * 1024;

  static bool dariGaleri(String sumber) => sumber.startsWith(awalanFoto);

  /// Membuka galeri, mengecilkan foto, lalu mengunggahnya.
  /// Hasil: "foto:{id}", atau null kalau batal memilih.
  static Future<String?> pilihDanUnggah({required String umkmId}) async {
    final picker = ImagePicker();
    // Percobaan pertama ukuran sedang; kalau masih besar, lebih kecil lagi.
    const ukuran = [(1080.0, 75), (800.0, 60)];
    XFile? file;
    Uint8List? bytes;
    for (final (sisi, kualitas) in ukuran) {
      file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: sisi,
        maxHeight: sisi,
        imageQuality: kualitas,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      bytes = await file.readAsBytes();
      if (bytes.length <= _maksByte) break;
    }
    if (bytes == null || bytes.length > _maksByte) {
      throw const FotoTerlaluBesar();
    }

    final dok = _koleksi.doc();
    await dok.set({
      'data': base64Encode(bytes),
      'umkmId': umkmId,
      'uid': AuthService.instance.uid ?? '',
      'dibuat': FieldValue.serverTimestamp(),
    });
    _cache[dok.id] = Future.value(bytes);
    return '$awalanFoto${dok.id}';
  }

  // Foto yang sudah dimuat disimpan di memori supaya tidak diunduh ulang.
  static final Map<String, Future<Uint8List?>> _cache = {};

  static Future<Uint8List?> muat(String sumber) {
    final id = sumber.substring(awalanFoto.length);
    return _cache.putIfAbsent(id, () async {
      try {
        final d = await _koleksi.doc(id).get();
        final teks = d.data()?['data'];
        return teks is String ? base64Decode(teks) : null;
      } catch (e) {
        debugPrint('foto $id: $e');
        _cache.remove(id); // boleh dicoba lagi nanti
        return null;
      }
    });
  }

  /// Menghapus foto galeri yang sudah tidak dipakai (gagal pun tidak apa).
  static Future<void> hapus(String sumber) async {
    if (!dariGaleri(sumber)) return;
    final id = sumber.substring(awalanFoto.length);
    _cache.remove(id);
    try {
      await _koleksi.doc(id).delete();
    } catch (e) {
      debugPrint('hapus foto $id: $e');
    }
  }
}
