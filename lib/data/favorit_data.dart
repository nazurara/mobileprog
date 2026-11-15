import 'package:flutter/foundation.dart';

// =====================================================================
//  DATA FAVORIT (wishlist)
//  Disimpan di memori: hilang saat aplikasi ditutup, sama seperti
//  riwayat pesanan. Yang disimpan hanya id produk.
// =====================================================================

class FavoritModel extends ChangeNotifier {
  FavoritModel._();
  static final FavoritModel instance = FavoritModel._();

  /// Id produk favorit, yang terbaru di depan.
  final List<int> _ids = [];

  List<int> get ids => List.unmodifiable(_ids);
  int get jumlah => _ids.length;

  bool adalah(int id) => _ids.contains(id);

  void tambah(int id) {
    if (_ids.contains(id)) return;
    _ids.insert(0, id);
    notifyListeners();
  }

  void hapus(int id) {
    if (_ids.remove(id)) notifyListeners();
  }

  void toggle(int id) {
    if (adalah(id)) {
      hapus(id);
    } else {
      tambah(id);
    }
  }
}