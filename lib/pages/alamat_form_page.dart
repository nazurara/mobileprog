import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/keranjang_data.dart';
import '../theme/app_theme.dart';

// =====================================================================
//  FORM ALAMAT PENGIRIMAN
//  Dipakai di Checkout dan Profil > Alamat tersimpan.
//  Hasilnya dikirim balik lewat Navigator.pop(context, Alamat(...)).
// =====================================================================

// ---------------------------------------------------------------------
//  HALAMAN FORM ALAMAT (gaya Shopee)
// ---------------------------------------------------------------------

class AlamatFormPage extends StatefulWidget {
  final Alamat? awal;

  const AlamatFormPage({super.key, this.awal});

  @override
  State<AlamatFormPage> createState() => _AlamatFormPageState();
}

class _AlamatFormPageState extends State<AlamatFormPage> {
  final _kunci = GlobalKey<FormState>();

  late final TextEditingController _nama = TextEditingController(
    text: widget.awal?.nama,
  );
  late final TextEditingController _telp = TextEditingController(
    text: widget.awal?.telp,
  );
  late final TextEditingController _kota = TextEditingController(
    text: widget.awal?.kota,
  );
  late final TextEditingController _kecamatan = TextEditingController(
    text: widget.awal?.kecamatan,
  );
  late final TextEditingController _kodePos = TextEditingController(
    text: widget.awal?.kodePos,
  );
  late final TextEditingController _jalan = TextEditingController(
    text: widget.awal?.jalan,
  );
  late final TextEditingController _detail = TextEditingController(
    text: widget.awal?.detail,
  );

  late String _provinsi = widget.awal?.provinsi ?? 'Sumatera Barat';
  late String _label = widget.awal?.label ?? 'Rumah';

  @override
  void dispose() {
    _nama.dispose();
    _telp.dispose();
    _kota.dispose();
    _kecamatan.dispose();
    _kodePos.dispose();
    _jalan.dispose();
    _detail.dispose();
    super.dispose();
  }

  String? _wajib(String? v, String nama) =>
      (v == null || v.trim().isEmpty) ? '$nama wajib diisi' : null;

  String? _cekTelp(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Nomor telepon wajib diisi';
    if (!RegExp(r'^[0-9+]{9,15}$').hasMatch(t)) {
      return 'Nomor telepon tidak valid';
    }
    return null;
  }

  String? _cekKodePos(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Kode pos wajib diisi';
    if (!RegExp(r'^[0-9]{5}$').hasMatch(t)) return 'Kode pos harus 5 angka';
    return null;
  }

  Future<void> _pilihProvinsi() async {
    final hasil = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Pilih Provinsi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: daftarProvinsi.length,
                itemBuilder: (_, i) {
                  final p = daftarProvinsi[i];
                  return ListTile(
                    title: Text(p),
                    trailing: p == _provinsi
                        ? Icon(
                            Icons.check,
                            color: Theme.of(ctx).colorScheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, p),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (hasil != null && mounted) setState(() => _provinsi = hasil);
  }

  void _simpan() {
    if (!_kunci.currentState!.validate()) return;
    Navigator.pop(
      context,
      Alamat(
        nama: _nama.text.trim(),
        telp: _telp.text.trim(),
        provinsi: _provinsi,
        kota: _kota.text.trim(),
        kecamatan: _kecamatan.text.trim(),
        kodePos: _kodePos.text.trim(),
        jalan: _jalan.text.trim(),
        detail: _detail.text.trim(),
        label: _label,
      ),
    );
  }

  /// Jarak antar kolom isian.
  Widget _baris(Widget isi) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: isi);

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.awal == null ? 'Alamat Baru' : 'Ubah Alamat'),
        backgroundColor: tema.colorScheme.inversePrimary,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _kunci,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // ----- Kontak -----
                _Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kontak',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _baris(
                        TextFormField(
                          controller: _nama,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => _wajib(v, 'Nama lengkap'),
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                          ),
                        ),
                      ),
                      _baris(
                        TextFormField(
                          controller: _telp,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+]'),
                            ),
                            LengthLimitingTextInputFormatter(15),
                          ],
                          validator: _cekTelp,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Telepon',
                            hintText: 'Contoh: 081234567890',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ----- Alamat -----
                _Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Alamat',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _baris(
                        InkWell(
                          onTap: _pilihProvinsi,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Provinsi',
                              suffixIcon: Icon(Icons.chevron_right),
                            ),
                            child: Text(_provinsi),
                          ),
                        ),
                      ),
                      _baris(
                        TextFormField(
                          controller: _kota,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => _wajib(v, 'Kota/Kabupaten'),
                          decoration: const InputDecoration(
                            labelText: 'Kota / Kabupaten',
                            hintText: 'Contoh: Kota Padang',
                          ),
                        ),
                      ),
                      _baris(
                        TextFormField(
                          controller: _kecamatan,
                          textCapitalization: TextCapitalization.words,
                          validator: (v) => _wajib(v, 'Kecamatan'),
                          decoration: const InputDecoration(
                            labelText: 'Kecamatan',
                          ),
                        ),
                      ),
                      _baris(
                        TextFormField(
                          controller: _kodePos,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(5),
                          ],
                          validator: _cekKodePos,
                          decoration: const InputDecoration(
                            labelText: 'Kode Pos',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ----- Detail alamat -----
                _Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detail Alamat',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _baris(
                        TextFormField(
                          controller: _jalan,
                          maxLines: 2,
                          validator: (v) => _wajib(v, 'Nama jalan'),
                          decoration: const InputDecoration(
                            labelText: 'Nama Jalan, Gedung, No. Rumah',
                          ),
                        ),
                      ),
                      _baris(
                        TextFormField(
                          controller: _detail,
                          decoration: const InputDecoration(
                            labelText: 'Detail Lainnya (opsional)',
                            hintText: 'Contoh: Blok / Unit No., patokan',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ----- Penanda -----
                _Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tandai Sebagai',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final l in const ['Rumah', 'Kantor'])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  l,
                                  style: TextStyle(
                                    color: _label == l
                                        ? Colors.white
                                        : context.wm.teks,
                                  ),
                                ),
                                selected: _label == l,
                                onSelected: (_) => setState(() => _label = l),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _simpan,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Simpan Alamat'),
          ),
        ),
      ),
    );
  }
}

/// Kartu putih (ikut tema terang/gelap) untuk tiap bagian form.
class _Kartu extends StatelessWidget {
  final Widget child;
  const _Kartu({required this.child});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: w.kartu,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: w.garis),
      ),
      child: child,
    );
  }
}
