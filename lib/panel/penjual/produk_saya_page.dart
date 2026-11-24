import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/dummy_data.dart' show daftarProdukAwal;
import '../../data/umkm_data.dart';
import '../../models/product.dart';
import '../../services/katalog_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';
import '../../services/foto_service.dart';
import '../../widgets/gambar.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';

// =====================================================================
//  PRODUK SAYA (penjual) / SEMUA PRODUK (admin)
//  Ubah harga, stok, varian, foto (galeri/link), sembunyikan, tambah, hapus.
// =====================================================================

CollectionReference<Map<String, dynamic>> get _koleksi =>
    FirebaseFirestore.instance.collection('produk');

class ProdukSayaPage extends StatefulWidget {
  /// UMKM penjual. null = admin (semua UMKM).
  final String? umkmId;

  const ProdukSayaPage({super.key, this.umkmId});

  @override
  State<ProdukSayaPage> createState() => _ProdukSayaPageState();
}

class _ProdukSayaPageState extends State<ProdukSayaPage> {
  String? _filterUmkm;
  String _cari = '';

  bool get _admin => widget.umkmId == null;

  Future<void> _ubahAktif(Product p, bool aktif) async {
    try {
      await _koleksi.doc('${p.id}').update({'aktif': aktif});
      if (mounted) {
        kabar(
          context,
          aktif ? '${p.nama} ditampilkan' : '${p.nama} disembunyikan',
        );
      }
    } catch (_) {
      if (mounted) kabar(context, 'Gagal menyimpan. Periksa peran akunmu.');
    }
  }

  Future<void> _ubahStok(Product p) async {
    // Stok per varian diatur di form produk.
    if (p.stokPerVarian) {
      _form(produk: p);
      return;
    }
    final c = TextEditingController(text: '${p.stok}');
    final hasil = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Stok ${p.nama}', style: Huruf.judul(ctx, 20)),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(suffixText: p.satuanStok),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, bacaAngka(c.text)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    c.dispose();
    if (hasil == null) return;
    try {
      await _koleksi.doc('${p.id}').update({'stok': hasil});
      if (mounted) kabar(context, 'Stok diperbarui');
    } catch (_) {
      if (mounted) kabar(context, 'Gagal menyimpan stok.');
    }
  }

  void _form({Product? produk}) {
    final umkmId =
        produk?.umkmId ?? widget.umkmId ?? _filterUmkm ?? daftarUmkm.first.id;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProdukFormPage(produk: produk, umkmId: umkmId, admin: _admin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: KatalogService.instance,
      builder: (context, _) {
        final katalog = KatalogService.instance;
        final umkmId = widget.umkmId ?? _filterUmkm;
        final kata = _cari.toLowerCase();
        final daftar = katalog.semuaProduk.where((p) {
          if (umkmId != null && p.umkmId != umkmId) return false;
          return kata.isEmpty || p.nama.toLowerCase().contains(kata);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!katalog.dariServer)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Kartu(
                  warna: Colors.orange.withValues(alpha: 0.1),
                  child: Text(
                    'Katalog belum ada di Firestore. Masuk sekali dengan akun admin supaya data awal '
                    'diunggah, baru produk bisa diubah dari sini.',
                    style: Huruf.isi(context, 12.5, tinggi: 1.4),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _cari = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Cari produk',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: w.teksLembut,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 150,
                  child: TombolUtama(
                    teks: 'Produk baru',
                    ikon: Icons.add_rounded,
                    onPressed: () => _form(),
                  ),
                ),
              ],
            ),
            if (_admin) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChipPilih(
                    label: 'Semua UMKM',
                    aktif: _filterUmkm == null,
                    onTap: () => setState(() => _filterUmkm = null),
                  ),
                  for (final u in katalog.semuaUmkm)
                    ChipPilih(
                      label: u.nama,
                      aktif: _filterUmkm == u.id,
                      onTap: () => setState(() => _filterUmkm = u.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (daftar.isEmpty)
              const KosongPanel(
                ikon: Icons.inventory_2_outlined,
                teks: 'Belum ada produk.',
              )
            else
              LayoutBuilder(
                builder: (context, c) {
                  final kolom = c.maxWidth >= 900 ? 2 : 1;
                  final lebar = (c.maxWidth - 12 * (kolom - 1)) / kolom;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final p in daftar)
                        SizedBox(
                          width: lebar,
                          child: _KartuProdukPanel(
                            produk: p,
                            admin: _admin,
                            onAktif: (v) => _ubahAktif(p, v),
                            onStok: () => _ubahStok(p),
                            onUbah: () => _form(produk: p),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _KartuProdukPanel extends StatelessWidget {
  final Product produk;
  final bool admin;
  final ValueChanged<bool> onAktif;
  final VoidCallback onStok;
  final VoidCallback onUbah;

  const _KartuProdukPanel({
    required this.produk,
    required this.admin,
    required this.onAktif,
    required this.onStok,
    required this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final p = produk;
    final menipis = p.stok <= 5;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: p.aktif ? 1 : 0.6,
      child: Kartu(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            FotoProduk(produk: p, ukuran: 72, sudut: 14),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          p.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Huruf.isi(
                            context,
                            14.5,
                            tebal: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (p.unggulan) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.star_rounded, size: 16, color: w.emas),
                      ],
                    ],
                  ),
                  if (admin)
                    Text(
                      umkmById(p.umkmId).nama,
                      style: Huruf.isi(context, 11.5, warna: w.teksLembut),
                    ),
                  Text(
                    '${p.hargaRupiah}  •  ${p.varian.length} pilihan',
                    style: Huruf.isi(
                      context,
                      12.5,
                      warna: w.aksen,
                      tebal: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Tekan(
                    onTap: onStok,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: menipis
                            ? Colors.orange.withValues(alpha: 0.14)
                            : w.hijauLatar,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Stok ${p.stok} ${p.satuanStok}',
                            style: Huruf.isi(
                              context,
                              11.5,
                              warna: menipis ? Colors.orange.shade800 : w.hijau,
                              tebal: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.edit_outlined,
                            size: 13,
                            color: menipis ? Colors.orange.shade800 : w.hijau,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Tooltip(
                  message: p.aktif ? 'Tampil di toko' : 'Disembunyikan',
                  child: Switch(value: p.aktif, onChanged: onAktif),
                ),
                IconButton(
                  tooltip: 'Ubah produk',
                  onPressed: onUbah,
                  icon: Icon(Icons.edit_note_rounded, color: w.aksen),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
//  FORM PRODUK (tambah / ubah)
// =====================================================================

class ProdukFormPage extends StatefulWidget {
  final Product? produk;
  final String umkmId;
  final bool admin;

  const ProdukFormPage({
    super.key,
    this.produk,
    required this.umkmId,
    this.admin = false,
  });

  @override
  State<ProdukFormPage> createState() => _ProdukFormPageState();
}

class _BarisVarian {
  final TextEditingController label;
  final TextEditingController harga;
  final TextEditingController stok;
  _BarisVarian(String l, int h, [int? s])
    : label = TextEditingController(text: l),
      harga = TextEditingController(text: h == 0 ? '' : '$h'),
      stok = TextEditingController(text: s == null ? '' : '$s');
  void dispose() {
    label.dispose();
    harga.dispose();
    stok.dispose();
  }
}

class _ProdukFormPageState extends State<ProdukFormPage> {
  final _kunci = GlobalKey<FormState>();
  late final Product? _p = widget.produk;
  late final _nama = TextEditingController(text: _p?.nama);
  late final _gambar = TextEditingController(text: _p?.gambar);
  late final _satuan = TextEditingController(text: _p?.satuan);
  late final _satuanStok = TextEditingController(
    text: _p?.satuanStok ?? 'bungkus',
  );
  late final _stok = TextEditingController(text: '${_p?.stok ?? 0}');
  late final _label = TextEditingController(text: _p?.label);
  late final _tagline = TextEditingController(text: _p?.tagline);
  late final _deskripsi = TextEditingController(text: _p?.deskripsi);
  late final _komposisi = TextEditingController(text: _p?.komposisi);
  late final _catatan = TextEditingController(text: _p?.catatan);
  late final List<_BarisVarian> _varian = [
    for (final v
        in (_p?.varian.isNotEmpty ?? false)
            ? _p!.varian
            : [Varian('', _p?.harga ?? 0)])
      _BarisVarian(v.label, v.harga, v.stok),
  ];
  late bool _stokPerVarian = _p?.stokPerVarian ?? false;
  late bool _aktif = _p?.aktif ?? true;
  late bool _unggulan = _p?.unggulan ?? false;
  late String _umkmId = widget.umkmId;
  bool _menyimpan = false;

  @override
  void dispose() {
    for (final c in [
      _nama,
      _gambar,
      _satuan,
      _satuanStok,
      _stok,
      _label,
      _tagline,
      _deskripsi,
      _komposisi,
      _catatan,
    ]) {
      c.dispose();
    }
    for (final v in _varian) {
      v.dispose();
    }
    super.dispose();
  }

  /// Foto yang sudah ada di aplikasi (bisa dipilih tanpa mengetik link).
  List<String> get _fotoTersedia => {
    for (final p in daftarProdukAwal) p.gambar,
    for (final u in daftarUmkmAwal) u.foto,
  }.where((g) => g.isNotEmpty).toList();

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    final varian = [
      for (final v in _varian)
        if (v.label.text.trim().isNotEmpty)
          Varian(
            v.label.text.trim(),
            bacaAngka(v.harga.text),
            stok: _stokPerVarian ? bacaAngka(v.stok.text) : null,
          ),
    ];
    if (varian.isEmpty) {
      kabar(context, 'Isi minimal satu pilihan ukuran/warna dengan harganya.');
      return;
    }
    final umkm = umkmById(_umkmId);
    final semua = KatalogService.instance.semuaProduk;
    final id =
        _p?.id ??
        (semua.isEmpty
            ? 1
            : semua.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
    final harga = varian.map((v) => v.harga).reduce((a, b) => a < b ? a : b);

    final produk = Product(
      id: id,
      nama: _nama.text.trim(),
      harga: harga,
      kategori: umkm.kategori,
      deskripsi: _deskripsi.text.trim(),
      umkmId: _umkmId,
      gambar: _gambar.text.trim(),
      varian: varian,
      satuan: _satuan.text.trim(),
      satuanStok: _satuanStok.text.trim().isEmpty
          ? 'buah'
          : _satuanStok.text.trim(),
      stok: _stokPerVarian
          ? varian.fold<int>(0, (s, v) => s + (v.stok ?? 0))
          : bacaAngka(_stok.text),
      label: _label.text.trim(),
      tagline: _tagline.text.trim(),
      komposisi: _komposisi.text.trim(),
      catatan: _catatan.text.trim(),
      aktif: _aktif,
      unggulan: _unggulan,
      urutan: _p?.urutan ?? id,
      terjual: _p?.terjual ?? 0,
    );

    setState(() => _menyimpan = true);
    try {
      await _koleksi.doc('$id').set({
        ...produk.toMap(),
        'diperbarui': FieldValue.serverTimestamp(),
      });
      // Foto galeri lama yang sudah diganti dihapus supaya tidak menumpuk.
      final lama = _p?.gambar ?? '';
      if (lama != produk.gambar) FotoService.hapus(lama);
      if (!mounted) return;
      Navigator.pop(context);
      kabar(context, _p == null ? 'Produk ditambahkan' : 'Perubahan disimpan');
    } catch (_) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      kabar(context, 'Gagal menyimpan. Periksa peran akunmu.');
    }
  }

  Future<void> _hapus() async {
    final p = _p;
    if (p == null) return;
    final ya = await konfirmasi(
      context,
      'Hapus ${p.nama}?',
      'Produk dihapus permanen dari katalog. Pesanan lama tetap tersimpan. '
          'Kalau hanya ingin menyembunyikan sementara, matikan saja tombol "Tampil di toko".',
      ya: 'Hapus',
    );
    if (!ya) return;
    try {
      await _koleksi.doc('${p.id}').delete();
      FotoService.hapus(p.gambar);
      if (!mounted) return;
      Navigator.pop(context);
      kabar(context, 'Produk dihapus');
    } catch (_) {
      if (mounted) kabar(context, 'Gagal menghapus.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _kunci,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              BatasLebar(
                maks: 760,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    JudulHalaman(
                      _p == null ? 'Produk baru' : 'Ubah produk',
                      sub: umkmById(_umkmId).nama,
                    ),
                    const SizedBox(height: 16),
                    if (widget.admin && _p == null) ...[
                      Text(
                        'UMKM',
                        style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _umkmId,
                        items: [
                          for (final u in KatalogService.instance.semuaUmkm)
                            DropdownMenuItem(
                              value: u.id,
                              child: Text('${u.nama} (${u.kategori})'),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => _umkmId = v ?? _umkmId),
                      ),
                      const SizedBox(height: 14),
                    ],
                    // Pratinjau foto
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        height: 200,
                        child: Gambar(
                          _gambar.text.trim(),
                          cadangan: Container(
                            color: w.lembut,
                            alignment: Alignment.center,
                            child: Text(
                              'Pratinjau foto',
                              style: Huruf.isi(
                                context,
                                13,
                                warna: w.teksLembut,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TombolGaleri(
                      umkmId: _umkmId,
                      onDapat: (f) {
                        // Foto galeri sebelumnya yang belum disimpan dibuang.
                        final tadi = _gambar.text.trim();
                        if (tadi != (_p?.gambar ?? '')) FotoService.hapus(tadi);
                        setState(() => _gambar.text = f);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (FotoService.dariGaleri(_gambar.text.trim()))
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
                                final tadi = _gambar.text.trim();
                                if (tadi != (_p?.gambar ?? '')) {
                                  FotoService.hapus(tadi);
                                }
                                setState(() => _gambar.clear());
                              },
                              child: const Text('Hapus foto'),
                            ),
                          ],
                        ),
                      )
                    else
                      IsianPanel(
                        label: 'Atau tempel link gambar (https://...)',
                        controller: _gambar,
                        petunjuk: 'https://...',
                        onUbah: (_) => setState(() {}),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final f in _fotoTersedia)
                          Tekan(
                            onTap: () => setState(() => _gambar.text = f),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _gambar.text == f ? w.aksen : w.garis,
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: Gambar(f),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    IsianPanel(
                      label: 'Nama produk',
                      controller: _nama,
                      validator: wajib,
                    ),
                    Text(
                      'Pilihan ukuran/warna & harga',
                      style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < _varian.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _varian[i].label,
                                decoration: const InputDecoration(
                                  hintText: 'mis. 250 g / Marun',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: _varian[i].harga,
                                keyboardType: TextInputType.number,
                                validator: angka,
                                decoration: const InputDecoration(
                                  prefixText: 'Rp ',
                                  hintText: '38000',
                                ),
                              ),
                            ),
                            if (_stokPerVarian) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _varian[i].stok,
                                  keyboardType: TextInputType.number,
                                  validator: angka,
                                  decoration: const InputDecoration(
                                    hintText: 'Stok',
                                  ),
                                ),
                              ),
                            ],
                            IconButton(
                              tooltip: 'Hapus pilihan',
                              onPressed: _varian.length == 1
                                  ? null
                                  : () {
                                      final v = _varian[i];
                                      setState(() => _varian.removeAt(i));
                                      // Buang setelah kolomnya hilang dari layar.
                                      WidgetsBinding.instance
                                          .addPostFrameCallback(
                                            (_) => v.dispose(),
                                          );
                                    },
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                          ],
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () =>
                            setState(() => _varian.add(_BarisVarian('', 0))),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Tambah pilihan'),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _stokPerVarian,
                      onChanged: (v) => setState(() => _stokPerVarian = v),
                      title: Text(
                        'Stok terpisah per pilihan',
                        style: Huruf.isi(context, 13.5, tebal: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'mis. 250 g tinggal 3, 500 g masih 10',
                        style: Huruf.isi(context, 12, warna: w.teksLembut),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (!_stokPerVarian) ...[
                          Expanded(
                            child: IsianPanel(
                              label: 'Stok',
                              controller: _stok,
                              keyboard: TextInputType.number,
                              validator: angka,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: IsianPanel(
                            label: 'Satuan stok',
                            controller: _satuanStok,
                            petunjuk: 'bungkus / helai / buah',
                          ),
                        ),
                      ],
                    ),
                    IsianPanel(
                      label: 'Satuan jual (opsional)',
                      controller: _satuan,
                      petunjuk: 'mis. 250 g, helai, isi 12',
                    ),
                    IsianPanel(
                      label: 'Label di foto (opsional)',
                      controller: _label,
                      petunjuk: 'mis. Resep turun-temurun',
                    ),
                    IsianPanel(
                      label: 'Judul cerita (opsional)',
                      controller: _tagline,
                      petunjuk: 'mis. Renyahnya bikin pulang kampung.',
                    ),
                    IsianPanel(
                      label: 'Deskripsi',
                      controller: _deskripsi,
                      baris: 4,
                      validator: wajib,
                    ),
                    IsianPanel(
                      label: 'Komposisi / bahan (opsional)',
                      controller: _komposisi,
                    ),
                    IsianPanel(
                      label: 'Catatan simpan (opsional)',
                      controller: _catatan,
                      petunjuk: 'mis. Tahan 60 hari',
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tampil di toko'),
                      subtitle: const Text(
                        'Matikan untuk menyembunyikan sementara',
                      ),
                      value: _aktif,
                      onChanged: (v) => setState(() => _aktif = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Produk unggulan'),
                      subtitle: const Text(
                        'Tampil di "Paling dirindukan" pada Beranda',
                      ),
                      value: _unggulan,
                      onChanged: (v) => setState(() => _unggulan = v),
                    ),
                    const SizedBox(height: 16),
                    TombolUtama(
                      teks: 'Simpan',
                      memuat: _menyimpan,
                      onPressed: _simpan,
                    ),
                    if (_p != null) ...[
                      const SizedBox(height: 10),
                      TombolUtama(
                        teks: 'Hapus produk',
                        sekunder: true,
                        onPressed: _menyimpan ? null : _hapus,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
