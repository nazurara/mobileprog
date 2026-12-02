import 'package:flutter/material.dart';

import '../../data/chat_data.dart';
import '../../data/keranjang_data.dart' show formatJam;
import '../../data/pesanan_data.dart';
import '../../data/umkm_data.dart';
import '../../pages/pesan_page.dart' show labelWaktu;
import '../../theme/app_theme.dart';
import '../../widgets/kartu_info_chat.dart';
import '../../widgets/tekan.dart';
import '../../widgets/ui_dasar.dart';
import '../komponen_panel.dart';
import '../panel_data.dart';
import 'pesanan_masuk_page.dart' show bukaDetailPesananPanel;

// =====================================================================
//  CHAT PENJUAL: daftar chat dari pembeli + halaman balas
// =====================================================================

class ChatPenjualPage extends StatelessWidget {
  final PanelChat model;
  const ChatPenjualPage({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final daftar = model.daftar;
        if (daftar.isEmpty) {
          return const KosongPanel(
            ikon: Icons.chat_bubble_outline_rounded,
            teks: 'Belum ada chat dari pembeli.\nPertanyaan pembeli akan muncul di sini.',
          );
        }
        return Column(
          children: [
            for (var i = 0; i < daftar.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MunculPelan(
                  jeda: (i % 8) * 40,
                  child: Kartu(
                    onTap: () => bukaChatPembeli(context, daftar[i]),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: w.lembut,
                          child: Text(
                            daftar[i].namaPembeli.isEmpty
                                ? '?'
                                : daftar[i].namaPembeli[0].toUpperCase(),
                            style: Huruf.isi(
                              context,
                              16,
                              warna: w.aksen,
                              tebal: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                daftar[i].namaPembeli,
                                style: Huruf.isi(
                                  context,
                                  14,
                                  tebal: FontWeight.w700,
                                ),
                              ),
                              Text(
                                daftar[i].pesanTerakhir.replaceAll('\n', ' '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Huruf.isi(
                                  context,
                                  12.5,
                                  warna: daftar[i].belumDibaca > 0
                                      ? w.teks
                                      : w.teksLembut,
                                  tebal: daftar[i].belumDibaca > 0
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              Text(
                                labelWaktu(daftar[i].waktu),
                                style: Huruf.isi(
                                  context,
                                  11,
                                  warna: w.teksLembut,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (daftar[i].belumDibaca > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: w.aksen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${daftar[i].belumDibaca}',
                              style: Huruf.isi(
                                context,
                                11,
                                warna: Colors.white,
                                tebal: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Membuka halaman balas chat untuk satu pembeli.
Future<void> bukaChatPembeli(BuildContext context, ChatMasuk chat) =>
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _ChatTokoPage(chat: chat)),
    );

class _ChatTokoPage extends StatefulWidget {
  final ChatMasuk chat;
  const _ChatTokoPage({required this.chat});

  @override
  State<_ChatTokoPage> createState() => _ChatTokoPageState();
}

class _ChatTokoPageState extends State<_ChatTokoPage> {
  late final PercakapanToko _chat = PercakapanToko(widget.chat);
  final _teks = TextEditingController();
  final _gulir = ScrollController();
  int _jumlah = 0;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_keBawah);
  }

  @override
  void dispose() {
    _chat.removeListener(_keBawah);
    _chat.dispose();
    _teks.dispose();
    _gulir.dispose();
    super.dispose();
  }

  void _keBawah() {
    if (_chat.pesan.length == _jumlah) return;
    _jumlah = _chat.pesan.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_gulir.hasClients) {
        _gulir.animateTo(
          _gulir.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirim() async {
    final t = _teks.text.trim();
    if (t.isEmpty) return;
    _teks.clear();
    try {
      await _chat.kirim(t);
    } catch (_) {
      if (mounted) kabar(context, 'Pesan gagal terkirim.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final umkm = umkmById(widget.chat.umkmId);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: _chat,
              builder: (context, _) {
                final pesan = _chat.pesan;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                      child: Row(
                        children: [
                          TombolBulat(
                            ikon: Icons.arrow_back_ios_new_rounded,
                            tanpaLatar: true,
                            tooltip: 'Kembali',
                            onTap: () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.chat.namaPembeli,
                                  style: Huruf.judul(context, 20),
                                ),
                                Text(
                                  'Pembeli • chat ke ${umkm.nama}',
                                  style: Huruf.isi(
                                    context,
                                    11.5,
                                    warna: w.teksLembut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: w.garis),
                    Expanded(
                      child: _chat.ada == false
                          ? const KosongPanel(
                              ikon: Icons.mark_chat_unread_outlined,
                              teks:
                                  'Pembeli ini belum pernah mengirim chat.\n'
                                  'Balasan bisa dikirim setelah pembeli menyapa lebih dulu.',
                            )
                          : ListView(
                              controller: _gulir,
                              padding: const EdgeInsets.all(16),
                              children: [
                                for (var i = 0; i < pesan.length; i++) ...[
                                  if (i == 0 ||
                                      pesan[i].waktu
                                              .difference(pesan[i - 1].waktu)
                                              .inMinutes >
                                          30)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      child: Center(
                                        child: Text(
                                          labelWaktu(pesan[i].waktu),
                                          style: Huruf.isi(
                                            context,
                                            11,
                                            warna: w.teksLembut,
                                          ),
                                        ),
                                      ),
                                    ),
                                  _Gelembung(pesan: pesan[i]),
                                ],
                              ],
                            ),
                    ),
                    if (_chat.ada == true)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                        child: Container(
                          padding: const EdgeInsets.only(left: 16, right: 6),
                          decoration: BoxDecoration(
                            color: w.kartu,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: w.garis),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _teks,
                                  minLines: 1,
                                  maxLines: 4,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _kirim(),
                                  decoration: const InputDecoration(
                                    hintText: 'Balas pembeli...',
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                              Tekan(
                                tooltip: 'Kirim',
                                onTap: _kirim,
                                skalaTekan: 0.85,
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: w.aksen,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.arrow_upward_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Gelembung dari sisi penjual: pesan penjual (termasuk otomatis) di kanan.
class _Gelembung extends StatelessWidget {
  final PesanChat pesan;
  const _Gelembung({required this.pesan});

  @override
  Widget build(BuildContext context) {
    if (pesan.infoPesanan) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: KartuInfoChat(
            pesan: pesan,
            labelTombol: 'Lihat pesanan',
            onBuka: (id) async {
              final p = await PesananService.ambil(id);
              if (!context.mounted) return;
              if (p == null) {
                kabar(context, 'Pesanan tidak ditemukan.');
                return;
              }
              await bukaDetailPesananPanel(context, p);
            },
          ),
        ),
      );
    }
    final w = context.wm;
    final kanan = !pesan.dariSaya; // dari penjual
    return Align(
      alignment: kanan ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width.clamp(0.0, 760.0) * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        decoration: BoxDecoration(
          color: kanan ? WM.marun : w.kartu,
          border: kanan ? null : Border.all(color: w.garis),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(kanan ? 20 : 6),
            bottomRight: Radius.circular(kanan ? 6 : 20),
          ),
        ),
        child: Column(
          crossAxisAlignment: kanan
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (pesan.otomatis) ...[
              Text(
                pesan.bot ? 'DIJAWAB CHATBOT' : 'BALASAN OTOMATIS',
                style: Huruf.label(
                  context,
                  ukuran: 9,
                ).copyWith(color: WM.emasMuda),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              pesan.teks,
              style: Huruf.isi(
                context,
                14,
                warna: kanan ? Colors.white : w.teks,
                tinggi: 1.45,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              formatJam(pesan.waktu),
              style: Huruf.isi(
                context,
                10.5,
                warna: kanan ? Colors.white70 : w.teksLembut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
