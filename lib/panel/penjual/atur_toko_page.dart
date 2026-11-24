import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../widgets/peta.dart';
import '../../services/foto_service.dart';
import '../../data/dummy_data.dart' show daftarKategori;
import '../../models/umkm.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../widgets/gambar.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';

// =====================================================================
//  ATUR TOKO
//  Penjual: profil toko + balasan otomatis + tanya-jawab chat.
//  Admin  : semua itu + kategori, status terkurasi, aktif, urutan,
//           dan membuat UMKM baru.
// =====================================================================

class _BarisTanya {
  final TextEditingController tanya;
  final TextEditingController jawab;
  final TextEditingController kunci;

  _BarisTanya(TanyaJawab t)
    : tanya = TextEditingController(text: t.tanya),
      jawab = TextEditingController(text: t.jawab),
      kunci = TextEditingController(text: t.kunci.join(', '));

  void dispose() {
    tanya.dispose();
    jawab.dispose();
    kunci.dispose();
  }

  TanyaJawab? get nilai {
    final t = tanya.text.trim();
    final j = jawab.text.trim();
    if (t.isEmpty || j.isEmpty) return null;
    final k = kunci.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
    return TanyaJawab(t, j, kunci: k);
  }
}

class AturTokoPage extends StatefulWidget {
  /// null = UMKM baru (khusus admin).
  final Umkm? umkm;
  final bool admin;

  /// true = tampil sebagai halaman sendiri (dengan judul & tombol kembali).
  final bool halamanSendiri;

  const AturTokoPage({
    super.key,
    this.umkm,
    this.admin = false,
    this.halamanSendiri = false,
  });

  @override
  State<AturTokoPage> createState() => _AturTokoPageState();
}

class _AturTokoPageState extends State<AturTokoPage> {
  final _kunci = GlobalKey<FormState>();
  late final Umkm? _u = widget.umkm;
  late final _id = TextEditingController(text: _u?.id);
  late final _nama = TextEditingController(text: _u?.nama);
  late final _kota = TextEditingController(text: _u?.kota);
  late final _pemilik = TextEditingController(text: _u?.pemilik);
  late final _tahun = TextEditingController(
    text: (_u?.tahunBerdiri ?? 0) == 0 ? '' : '${_u!.tahunBerdiri}',
  );
  late final _deskripsi = TextEditingController(text: _u?.deskripsi);
  late final _foto = TextEditingController(text: _u?.foto);
  late final _logo = TextEditingController(text: _u?.logo);
  late final _alamatToko = TextEditingController(text: _u?.alamatToko);
  late final _jamBuka = TextEditingController(text: _u?.jamBuka);
  late LatLng? _titik = _u?.punyaLokasi == true
      ? LatLng(_u!.lat!, _u.lng!)
      : null;
  late final _sapaan = TextEditingController(text: _u?.pesanOtomatis);
  late final _urutan = TextEditingController(text: '${_u?.urutan ?? 0}');
  late final List<_BarisTanya> _tanya = [
    for (final t in _u?.tanyaJawab ?? const <TanyaJawab>[]) _BarisTanya(t),
  ];
  late String _kategori = _u?.kategori ?? daftarKategori.first;
  late bool _terverifikasi = _u?.terverifikasi ?? true;
  late bool _aktif = _u?.aktif ?? true;
  bool _menyimpan = false;

  @override
  void dispose() {
    for (final c in [
      _id,
      _nama,
      _kota,
      _pemilik,
      _tahun,
      _deskripsi,
      _foto,
      _logo,
      _alamatToko,
      _jamBuka,
      _sapaan,
      _urutan,
    ]) {
      c.dispose();
    }
    for (final t in _tanya) {
      t.dispose();
    }
    super.dispose();
  }

  /// "Dapur Uni Rani" -> "dapur-uni-rani"
  String _buatId(String nama) => nama
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    final id =
        _u?.id ??
        (_id.text.trim().isEmpty ? _buatId(_nama.text) : _buatId(_id.text));
    if (id.isEmpty) {
      kabar(context, 'Id toko tidak valid.');
      return;
    }
    final tanya = _tanya.map((t) => t.nilai).nonNulls.toList();
    final data = <String, dynamic>{
      'nama': _nama.text.trim(),
      'kota': _kota.text.trim(),
      'pemilik': _pemilik.text.trim(),
      'tahunBerdiri': bacaAngka(_tahun.text),
      'deskripsi': _deskripsi.text.trim(),
      'foto': _foto.text.trim(),
      'logo': _logo.text.trim(),
      'alamatToko': _alamatToko.text.trim(),
      'jamBuka': _jamBuka.text.trim(),
      if (_titik != null) 'lat': _titik!.latitude,
      if (_titik != null) 'lng': _titik!.longitude,
      'pesanOtomatis': _sapaan.text.trim(),
      'tanyaJawab': tanya.map((t) => t.toMap()).toList(),
      'diperbarui': FieldValue.serverTimestamp(),
      // Kolom berikut hanya boleh diubah admin (lihat Firestore Rules).
      if (widget.admin) ...{
        'kategori': _kategori,
        'terverifikasi': _terverifikasi,
        'aktif': _aktif,
        'urutan': bacaAngka(_urutan.text),
      },
    };

    setState(() => _menyimpan = true);
    try {
      await FirebaseFirestore.instance
          .collection('umkm')
          .doc(id)
          .set(data, SetOptions(merge: true));
      final lama = _u?.foto ?? '';
      if (lama != data['foto']) FotoService.hapus(lama);
      final logoLama = _u?.logo ?? '';
      if (logoLama != data['logo']) FotoService.hapus(logoLama);
      if (!mounted) return;
      setState(() => _menyimpan = false);
      kabar(context, 'Profil toko disimpan');
      if (widget.halamanSendiri) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      kabar(context, 'Gagal menyimpan. Periksa peran akunmu.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final isi = Form(
      key: _kunci,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 160,
              child: Gambar(
                _foto.text.trim(),
                cadangan: Container(
                  color: w.lembut,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.storefront_outlined,
                    size: 48,
                    color: w.aksen,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (widget.admin && _u == null)
            IsianPanel(
              label: 'Id toko (opsional, dibuat dari nama)',
              controller: _id,
              petunjuk: 'mis. dapur-uni-rani',
            ),
          IsianPanel(label: 'Nama toko', controller: _nama, validator: wajib),
          Row(
            children: [
              Expanded(
                child: IsianPanel(
                  label: 'Kota',
                  controller: _kota,
                  validator: wajib,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: IsianPanel(
                  label: 'Berdiri sejak',
                  controller: _tahun,
                  keyboard: TextInputType.number,
                  petunjuk: '2009',
                ),
              ),
            ],
          ),
          IsianPanel(label: 'Pemilik / pengelola', controller: _pemilik),
          IsianPanel(label: 'Cerita toko', controller: _deskripsi, baris: 3),
          TombolGaleri(
            umkmId: _u?.id ?? _buatId(_nama.text),
            onDapat: (f) {
              final tadi = _foto.text.trim();
              if (tadi != (_u?.foto ?? '')) FotoService.hapus(tadi);
              setState(() => _foto.text = f);
            },
          ),
          const SizedBox(height: 12),
          if (FotoService.dariGaleri(_foto.text.trim()))
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: w.hijau, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Memakai foto dari galeri',
                      style: Huruf.isi(context, 13, warna: w.hijau),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final tadi = _foto.text.trim();
                      if (tadi != (_u?.foto ?? '')) FotoService.hapus(tadi);
                      setState(() => _foto.clear());
                    },
                    child: const Text('Hapus foto'),
                  ),
                ],
              ),
            )
          else
            IsianPanel(
              label: 'Atau tempel link foto toko (https://...)',
              controller: _foto,
              onUbah: (_) => setState(() {}),
            ),
          _BagianLogo(
            logo: _logo,
            umkmId: _u?.id ?? _buatId(_nama.text),
            logoTersimpan: _u?.logo ?? '',
            onUbah: () => setState(() {}),
          ),
          const SizedBox(height: 18),
          Text('Lokasi toko offline', style: Huruf.judul(context, 18)),
          const SizedBox(height: 10),
          IsianPanel(
            label: 'Alamat toko',
            controller: _alamatToko,
            petunjuk: 'Jl. ..., Kota, Sumatera Barat',
            baris: 2,
          ),
          IsianPanel(
            label: 'Jam buka',
            controller: _jamBuka,
            petunjuk: 'mis. Setiap hari, 08.00–20.00',
          ),
          Text(
            _titik == null
                ? 'Ketuk peta untuk menandai lokasi toko'
                : 'Titik toko: ${_titik!.latitude.toStringAsFixed(5)}, '
                      '${_titik!.longitude.toStringAsFixed(5)} • ketuk untuk memindahkan',
            style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 260,
              child: PetaDasar(
                pusat: _titik ?? pusatSumbar,
                zoom: _titik == null ? 8 : 15,
                onKetuk: (t) => setState(() => _titik = t),
                lapisan: [
                  if (_titik != null)
                    MarkerLayer(
                      markers: [
                        markerPin(
                          _titik!,
                          const PinPeta(ikon: Icons.storefront_rounded),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (widget.admin) ...[
            Text(
              'Kategori',
              style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: daftarKategori.contains(_kategori)
                  ? _kategori
                  : daftarKategori.first,
              items: [
                for (final k in daftarKategori)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _kategori = v ?? _kategori),
            ),
            const SizedBox(height: 14),
            IsianPanel(
              label: 'Urutan tampil',
              controller: _urutan,
              keyboard: TextInputType.number,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('UMKM terkurasi'),
              subtitle: const Text('Tanda centang hijau di toko'),
              value: _terverifikasi,
              onChanged: (v) => setState(() => _terverifikasi = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Toko aktif'),
              subtitle: const Text(
                'Matikan untuk menyembunyikan toko dari pembeli',
              ),
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
            ),
          ],
          JudulBagianPanel('Balasan otomatis'),
          IsianPanel(
            label: 'Sapaan pertama di chat',
            controller: _sapaan,
            baris: 3,
            petunjuk: 'Salamaik datang, sanak! ...',
          ),
          Text(
            'Pertanyaan cepat & jawabannya. Tulis {stok} untuk menampilkan stok terbaru. '
            'Kata kunci dipisah koma, mis. tahan, awet, kedaluwarsa.',
            style: Huruf.isi(context, 12, warna: w.teksLembut, tinggi: 1.4),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _tanya.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Kartu(
                padding: const EdgeInsets.fromLTRB(14, 14, 6, 6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tanya[i].tanya,
                            decoration: const InputDecoration(
                              hintText: 'Pertanyaan, mis. Tahan berapa lama?',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus',
                          onPressed: () {
                            final t = _tanya[i];
                            setState(() => _tanya.removeAt(i));
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => t.dispose(),
                            );
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextFormField(
                        controller: _tanya[i].jawab,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          hintText: 'Jawaban otomatis',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 8, bottom: 8),
                      child: TextFormField(
                        controller: _tanya[i].kunci,
                        decoration: const InputDecoration(
                          hintText: 'Kata kunci (pisah koma)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(
                () => _tanya.add(_BarisTanya(const TanyaJawab('', ''))),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah pertanyaan'),
            ),
          ),
          const SizedBox(height: 16),
          TombolUtama(
            teks: 'Simpan profil toko',
            memuat: _menyimpan,
            onPressed: _simpan,
          ),
        ],
      ),
    );

    if (!widget.halamanSendiri) return isi;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            BatasLebar(
              maks: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  JudulHalaman(_u == null ? 'UMKM baru' : 'Atur ${_u.nama}'),
                  const SizedBox(height: 14),
                  isi,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Foto profil (logo) toko: pratinjau bulat + pilih dari galeri / link.
class _BagianLogo extends StatelessWidget {
  final TextEditingController logo;
  final String umkmId;
  final String logoTersimpan;
  final VoidCallback onUbah;

  const _BagianLogo({
    required this.logo,
    required this.umkmId,
    required this.logoTersimpan,
    required this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final sekarang = logo.text.trim();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: w.garis, width: 2),
            ),
            child: ClipOval(
              child: Gambar(
                sekarang,
                cadangan: Container(
                  color: w.lembut,
                  child: Icon(Icons.storefront_outlined, color: w.aksen),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto profil toko',
                  style: Huruf.isi(context, 13, tebal: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TombolGaleri(
                  umkmId: umkmId,
                  onDapat: (f) {
                    if (sekarang != logoTersimpan) FotoService.hapus(sekarang);
                    logo.text = f;
                    onUbah();
                  },
                ),
                if (sekarang.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      if (sekarang != logoTersimpan) {
                        FotoService.hapus(sekarang);
                      }
                      logo.clear();
                      onUbah();
                    },
                    child: const Text('Hapus foto profil'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
