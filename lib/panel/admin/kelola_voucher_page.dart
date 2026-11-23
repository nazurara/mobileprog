import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/keranjang_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';

// =====================================================================
//  KELOLA VOUCHER (panel admin, Fase C)
//  Voucher tersimpan di Firestore "voucher/{KODE}". Sebelum admin
//  menyimpan voucher apa pun, aplikasi memakai voucher bawaan.
// =====================================================================

class KelolaVoucherPage extends StatelessWidget {
  const KelolaVoucherPage({super.key});

  Future<void> _form(BuildContext context, [Voucher? v]) async {
    final hasil = await showModalBottomSheet<Voucher>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _FormVoucher(awal: v),
    );
    if (hasil == null || !context.mounted) return;
    try {
      // Kode diganti -> simpan baru lalu hapus yang lama.
      await VoucherService.simpan(hasil);
      if (v != null && v.kode != hasil.kode) {
        await VoucherService.hapus(v.kode);
      }
      if (context.mounted) kabar(context, 'Voucher ${hasil.kode} disimpan');
    } catch (_) {
      if (context.mounted) {
        kabar(context, 'Gagal menyimpan. Periksa peran admin.');
      }
    }
  }

  Future<void> _hapus(BuildContext context, Voucher v) async {
    if (!await konfirmasi(
      context,
      'Hapus ${v.kode}?',
      'Voucher ini tidak bisa dipakai lagi di checkout.',
      ya: 'Hapus',
    )) {
      return;
    }
    try {
      await VoucherService.hapus(v.kode);
      if (context.mounted) kabar(context, 'Voucher dihapus');
    } catch (_) {
      if (context.mounted) kabar(context, 'Gagal menghapus.');
    }
  }

  Future<void> _ubahAktif(BuildContext context, Voucher v, bool aktif) async {
    try {
      await VoucherService.simpan(
        Voucher(
          kode: v.kode,
          judul: v.judul,
          syarat: v.syarat,
          minBelanja: v.minBelanja,
          potonganTetap: v.potonganTetap,
          gratisOngkir: v.gratisOngkir,
          maksimal: v.maksimal,
          aktif: aktif,
        ),
      );
    } catch (_) {
      if (context.mounted) kabar(context, 'Gagal menyimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: VoucherService.instance,
      builder: (context, _) {
        final m = VoucherService.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    m.masihBawaan
                        ? 'Masih memakai voucher bawaan aplikasi.'
                        : '${m.berlaku.length} dari ${m.semua.length} voucher aktif.',
                    style: Huruf.isi(context, 13, warna: w.teksLembut),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: TombolUtama(
                    teks: 'Voucher baru',
                    ikon: Icons.add_rounded,
                    tinggi: 46,
                    onPressed: () => _form(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (m.masihBawaan) ...[
              Kartu(
                warna: w.lembut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Voucher bawaan',
                      style: Huruf.isi(context, 14, tebal: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      voucherBawaan.map((v) => v.kode).join(', '),
                      style: Huruf.isi(context, 13, warna: w.teksLembut),
                    ),
                    const SizedBox(height: 12),
                    TombolUtama(
                      teks: 'Salin ke Firestore supaya bisa diubah',
                      sekunder: true,
                      tinggi: 46,
                      onPressed: () async {
                        try {
                          await VoucherService.salinBawaan();
                          if (context.mounted) {
                            kabar(context, 'Voucher bawaan disalin');
                          }
                        } catch (_) {
                          if (context.mounted) {
                            kabar(context, 'Gagal. Periksa peran admin.');
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ] else
              for (var i = 0; i < m.semua.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MunculPelan(
                    jeda: i * 40,
                    child: _KartuVoucher(
                      voucher: m.semua[i],
                      onUbah: () => _form(context, m.semua[i]),
                      onHapus: () => _hapus(context, m.semua[i]),
                      onAktif: (a) => _ubahAktif(context, m.semua[i], a),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _KartuVoucher extends StatelessWidget {
  final Voucher voucher;
  final VoidCallback onUbah;
  final VoidCallback onHapus;
  final ValueChanged<bool> onAktif;

  const _KartuVoucher({
    required this.voucher,
    required this.onUbah,
    required this.onHapus,
    required this.onAktif,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final v = voucher;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: v.aktif ? 1 : 0.55,
      child: Kartu(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: w.lembut,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                v.gratisOngkir
                    ? Icons.local_shipping_outlined
                    : Icons.confirmation_number_outlined,
                color: w.aksen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.kode,
                    style: Huruf.isi(
                      context,
                      14,
                      warna: w.aksen,
                      tebal: FontWeight.w800,
                      jarak: 1,
                    ),
                  ),
                  Text(
                    v.judul,
                    style: Huruf.isi(context, 13, tebal: FontWeight.w600),
                  ),
                  Text(
                    v.syarat,
                    style: Huruf.isi(context, 12, warna: w.teksLembut),
                  ),
                ],
              ),
            ),
            Switch(value: v.aktif, onChanged: onAktif),
            Tekan(
              tooltip: 'Ubah',
              onTap: onUbah,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.edit_outlined, color: w.teksLembut),
              ),
            ),
            Tekan(
              tooltip: 'Hapus',
              onTap: onHapus,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.delete_outline, color: Colors.red.shade400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormVoucher extends StatefulWidget {
  final Voucher? awal;

  const _FormVoucher({this.awal});

  @override
  State<_FormVoucher> createState() => _FormVoucherState();
}

class _FormVoucherState extends State<_FormVoucher> {
  final _kunci = GlobalKey<FormState>();
  late final Voucher? _v = widget.awal;
  late final _kode = TextEditingController(text: _v?.kode);
  late final _judul = TextEditingController(text: _v?.judul);
  late final _min = TextEditingController(
    text: _v == null ? '' : '${_v.minBelanja}',
  );
  late final _nilai = TextEditingController(
    text: _v == null
        ? ''
        : '${_v.gratisOngkir ? _v.maksimal : _v.potonganTetap}',
  );
  late bool _ongkir = _v?.gratisOngkir ?? false;

  @override
  void dispose() {
    for (final c in [_kode, _judul, _min, _nilai]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    if (!_kunci.currentState!.validate()) return;
    final min = bacaAngka(_min.text);
    final nilai = bacaAngka(_nilai.text);
    final judul = _judul.text.trim().isNotEmpty
        ? _judul.text.trim()
        : (_ongkir
              ? 'Gratis ongkir s.d. ${formatRupiah(nilai)}'
              : 'Hemat ${formatRupiah(nilai)}');
    Navigator.pop(
      context,
      Voucher(
        kode: _kode.text.trim().toUpperCase(),
        judul: judul,
        syarat: min == 0
            ? 'Tanpa minimal belanja'
            : 'Min. belanja ${formatRupiah(min)}',
        minBelanja: min,
        potonganTetap: _ongkir ? 0 : nilai,
        gratisOngkir: _ongkir,
        maksimal: _ongkir ? nilai : 0,
        aktif: _v?.aktif ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          18 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _kunci,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _v == null ? 'Voucher baru' : 'Ubah ${_v.kode}',
                style: Huruf.judul(context, 22),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextFormField(
                  controller: _kode,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  validator: wajib,
                  decoration: const InputDecoration(
                    labelText: 'Kode (huruf & angka)',
                    hintText: 'mis. RANTAU10',
                  ),
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Potongan harga'),
                    icon: Icon(Icons.sell_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Gratis ongkir'),
                    icon: Icon(Icons.local_shipping_outlined),
                  ),
                ],
                selected: {_ongkir},
                onSelectionChanged: (s) => setState(() => _ongkir = s.first),
              ),
              const SizedBox(height: 14),
              IsianPanel(
                label: _ongkir ? 'Maksimal potongan ongkir' : 'Besar potongan',
                controller: _nilai,
                keyboard: TextInputType.number,
                petunjuk: _ongkir ? '20000' : '10000',
                validator: (v) =>
                    angka(v) ?? (bacaAngka(v ?? '') == 0 ? 'Harus > 0' : null),
              ),
              IsianPanel(
                label: 'Minimal belanja (0 = tanpa minimal)',
                controller: _min,
                keyboard: TextInputType.number,
                petunjuk: '50000',
                validator: angka,
              ),
              IsianPanel(
                label: 'Judul (opsional, dibuat otomatis kalau kosong)',
                controller: _judul,
                petunjuk: 'mis. Hemat Rp10.000 untuk sanak',
              ),
              TombolUtama(teks: 'Simpan voucher', onPressed: _simpan),
            ],
          ),
        ),
      ),
    );
  }
}
