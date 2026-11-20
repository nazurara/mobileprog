import 'package:flutter/material.dart';

/// Kunci untuk menampilkan notifikasi dari luar halaman (mis. dari service).
/// Dipasang di MaterialApp(scaffoldMessengerKey: kunciPesan).
final GlobalKey<ScaffoldMessengerState> kunciPesan =
    GlobalKey<ScaffoldMessengerState>();

void tampilPesan(String teks) {
  kunciPesan.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}
