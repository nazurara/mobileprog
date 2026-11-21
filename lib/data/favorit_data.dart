import 'package:flutter/foundation.dart';

import '../services/data_akun.dart';

// =====================================================================
//  DATA FAVORIT (wishlist), per akun.
//  Akun yang login: tersimpan di Firebase. Tamu: hilang saat ditutup.
//  Yang disimpan hanya id produk.
// =====================================================================

class FavoritModel extends ChangeNotifier with DataAkun {
  FavoritModel._();
  static final FavoritModel instance = FavoritModel._();

  /// Id produk favorit, yang terbaru di depan.
  final List<int> _ids = [];

  List<int> get ids => List.unmodifiable(_ids);
  int get jumlah => _ids.length;

  bool adalah(int id) => _ids.contains(id);

  void tambah(int id) {
    if (adalah(id)) return;
    _ids.insert(0, id);
    notifyListeners();
  }

  void hapus(int id) {
    if (_ids.remove(id)) notifyListeners();
  }

  void toggle(int id) => adalah(id) ? hapus(id) : tambah(id);

  // ----- Simpan ke Firebase (lihat DataAkun) -----

  @override
  String get namaDok => 'favorit';

  @override
  Map<String, dynamic> keMap() => {'ids': _ids};

  @override
  void dariMap(Map<String, dynamic> d) {
    for (final id in ((d['ids'] as List?) ?? []).whereType<num>()) {
      if (!_ids.contains(id.toInt())) _ids.add(id.toInt());
    }
  }

  @override
  void kosongkan() => _ids.clear();
}
