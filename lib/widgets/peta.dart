import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;

import '../theme/app_theme.dart';

export 'package:flutter_map/flutter_map.dart'
    show
        CameraFit,
        InteractiveFlag,
        Marker,
        MarkerLayer,
        Polyline,
        PolylineLayer,
        StrokePattern;
export 'package:latlong2/latlong.dart' show LatLng;

// =====================================================================
//  PETA (OpenStreetMap lewat flutter_map, gratis tanpa API key)
//  Ubin peta jalan & satelit dari Esri (tanpa API key; CARTO sekarang
//  meminta API key). Rute jalan asli dari OSRM.
//  Dipakai di: profil UMKM (lokasi toko), atur toko (pilih titik),
//  dan lacak pesanan (rute pengiriman).
// =====================================================================

/// Peta dasar dengan gaya Warung Minang + keterangan sumber peta.
class PetaDasar extends StatelessWidget {
  final List<Widget> lapisan;
  final LatLng? pusat;
  final double zoom;
  final CameraFit? pas;

  /// false = peta diam (tidak bisa digeser/zoom), cocok untuk kartu kecil.
  final bool bisaDigeser;
  final void Function(LatLng titik)? onKetuk;
  final MapController? pengendali;

  /// true = foto satelit (seperti mode satelit di Google Maps).
  final bool satelit;

  const PetaDasar({
    super.key,
    this.lapisan = const [],
    this.pusat,
    this.zoom = 13,
    this.pas,
    this.bisaDigeser = true,
    this.onKetuk,
    this.pengendali,
    this.satelit = false,
  });

  @override
  Widget build(BuildContext context) {
    final gelap = context.modeGelap;
    return FlutterMap(
      mapController: pengendali,
      options: MapOptions(
        initialCenter: pusat ?? pusatSumbar,
        initialZoom: zoom,
        initialCameraFit: pas,
        minZoom: 4,
        maxZoom: 18,
        backgroundColor: gelap
            ? const Color(0xFF262626)
            : const Color(0xFFF2EFE9),
        interactionOptions: InteractionOptions(
          flags: bisaDigeser
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onKetuk == null ? null : (_, titik) => onKetuk!(titik),
      ),
      children: [
        if (satelit) ...[
          TileLayer(
            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
            userAgentPackageName: 'id.warungminang.app',
          ),
          // Nama kota & jalan di atas foto satelit.
          TileLayer(
            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
            userAgentPackageName: 'id.warungminang.app',
          ),
        ] else if (gelap) ...[
          TileLayer(
            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
            maxNativeZoom: 16,
            userAgentPackageName: 'id.warungminang.app',
          ),
          TileLayer(
            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
            maxNativeZoom: 16,
            userAgentPackageName: 'id.warungminang.app',
          ),
        ] else
          // Peta jalan berwarna (mirip Google Maps).
          TileLayer(
            urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
            userAgentPackageName: 'id.warungminang.app',
          ),
        ...lapisan,
        RichAttributionWidget(
          showFlutterMapAttribution: false,
          attributions: [
            const TextSourceAttribution('OpenStreetMap contributors'),
            TextSourceAttribution(satelit ? 'Esri, Maxar' : 'Esri'),
            const TextSourceAttribution('OSRM'),
          ],
        ),
      ],
    );
  }
}

/// Penanda berbentuk pin: lingkaran berisi ikon/gambar + ujung lancip.
/// Ukuran marker yang cocok: width 46, height 58, alignment topCenter.
class PinPeta extends StatelessWidget {
  final IconData? ikon;
  final Widget? isi;
  final Color? warna;

  const PinPeta({super.key, this.ikon, this.isi, this.warna});

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    final c = warna ?? w.aksen;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipOval(
            child: ColoredBox(
              color: c,
              child:
                  isi ??
                  Icon(ikon ?? Icons.place, color: Colors.white, size: 22),
            ),
          ),
        ),
        CustomPaint(size: const Size(14, 10), painter: _Ujung(c)),
      ],
    );
  }
}

class _Ujung extends CustomPainter {
  final Color warna;
  _Ujung(this.warna);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width / 2, s.height)
      ..close();
    canvas.drawPath(p, Paint()..color = warna);
  }

  @override
  bool shouldRepaint(_Ujung old) => old.warna != warna;
}

/// Pin peta sebagai Marker (ujung pin tepat di titik).
Marker markerPin(LatLng titik, Widget pin) => Marker(
  point: titik,
  width: 46,
  height: 56,
  alignment: Alignment.topCenter,
  child: pin,
);

// ---------------------------------------------------------------------
//  HITUNGAN
// ---------------------------------------------------------------------

/// Tengah Sumatera Barat (sekitar Bukittinggi–Padang Panjang).
const LatLng pusatSumbar = LatLng(-0.45, 100.4);

/// Jarak garis lurus dua titik (km), rumus haversine.
double jarakKm(LatLng a, LatLng b) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.latitude)) *
          math.cos(rad(b.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(h));
}

/// Rute melengkung (kurva Bezier) supaya tampak seperti jalur perjalanan.
List<LatLng> ruteMelengkung(LatLng a, LatLng b, {int titik = 48}) {
  final dx = b.longitude - a.longitude;
  final dy = b.latitude - a.latitude;
  // Titik kendali digeser tegak lurus dari tengah garis.
  final c = LatLng(
    (a.latitude + b.latitude) / 2 + dx * 0.18,
    (a.longitude + b.longitude) / 2 - dy * 0.18,
  );
  return [for (var i = 0; i <= titik; i++) _bezier(a, c, b, i / titik)];
}

LatLng _bezier(LatLng a, LatLng c, LatLng b, double t) {
  final u = 1 - t;
  return LatLng(
    u * u * a.latitude + 2 * u * t * c.latitude + t * t * b.latitude,
    u * u * a.longitude + 2 * u * t * c.longitude + t * t * b.longitude,
  );
}

// ---------------------------------------------------------------------
//  RUTE MENGIKUTI JALAN ASLI (OSRM, gratis tanpa API key)
//  Kalau gagal (offline, server sibuk, beda pulau tanpa jalan), dipakai
//  rute melengkung sebagai cadangan.
// ---------------------------------------------------------------------

final Map<String, Future<RuteJalan?>> _cacheRute = {};

/// Rute jalan asli + jarak (km) & perkiraan waktu (menit).
class RuteJalan {
  final List<LatLng> titik;
  final double km;
  final double menit;
  const RuteJalan(this.titik, this.km, this.menit);
}

Future<RuteJalan?> ambilRuteJalan(LatLng a, LatLng b) {
  String f(double x) => x.toStringAsFixed(5);
  final kunci =
      '${f(a.latitude)},${f(a.longitude)};${f(b.latitude)},${f(b.longitude)}';
  return _cacheRute.putIfAbsent(kunci, () async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${f(a.longitude)},${f(a.latitude)};${f(b.longitude)},${f(b.latitude)}'
        '?overview=full&geometries=geojson',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rute = (data['routes'] as List?)?.firstOrNull as Map?;
      if (rute == null) return null;
      final koordinat = (rute['geometry']?['coordinates'] as List?) ?? [];
      var titik = [
        for (final k in koordinat)
          LatLng((k[1] as num).toDouble(), (k[0] as num).toDouble()),
      ];
      if (titik.length < 2) return null;
      // Diringankan supaya animasi tetap mulus.
      if (titik.length > 600) {
        final langkah = (titik.length / 600).ceil();
        titik = [
          for (var i = 0; i < titik.length; i += langkah) titik[i],
          titik.last,
        ];
      }
      return RuteJalan(
        titik,
        ((rute['distance'] as num?) ?? 0) / 1000,
        ((rute['duration'] as num?) ?? 0) / 60,
      );
    } catch (e) {
      debugPrint('rute jalan: $e');
      _cacheRute.remove(kunci); // coba lagi lain kali
      return null;
    }
  });
}

/// Titik di rute pada progres [t] (0 = awal, 1 = akhir), dihitung
/// menurut JARAK sepanjang rute (bukan jumlah titik), supaya kurir
/// bergerak rata di jalan yang berkelok.
LatLng titikDiRuteMenurutJarak(List<LatLng> rute, double t) {
  if (rute.length < 2) return rute.isEmpty ? pusatSumbar : rute.first;
  final panjang = <double>[0];
  for (var i = 1; i < rute.length; i++) {
    panjang.add(panjang.last + jarakKm(rute[i - 1], rute[i]));
  }
  final target = panjang.last * t.clamp(0.0, 1.0);
  for (var i = 1; i < rute.length; i++) {
    if (panjang[i] >= target) {
      final seg = panjang[i] - panjang[i - 1];
      final f = seg == 0 ? 0.0 : (target - panjang[i - 1]) / seg;
      final a = rute[i - 1], b = rute[i];
      return LatLng(
        a.latitude + (b.latitude - a.latitude) * f,
        a.longitude + (b.longitude - a.longitude) * f,
      );
    }
  }
  return rute.last;
}

/// Bagian rute yang sudah ditempuh sampai progres [t].
List<LatLng> ruteDitempuh(List<LatLng> rute, double t) {
  if (rute.length < 2) return rute;
  final panjang = <double>[0];
  for (var i = 1; i < rute.length; i++) {
    panjang.add(panjang.last + jarakKm(rute[i - 1], rute[i]));
  }
  final target = panjang.last * t.clamp(0.0, 1.0);
  final hasil = <LatLng>[rute.first];
  for (var i = 1; i < rute.length && panjang[i] < target; i++) {
    hasil.add(rute[i]);
  }
  hasil.add(titikDiRuteMenurutJarak(rute, t));
  return hasil;
}

/// Titik di rute pada progres [t] (0 = awal, 1 = akhir).
LatLng titikDiRute(List<LatLng> rute, double t) {
  if (rute.isEmpty) return pusatSumbar;
  final i = (t.clamp(0.0, 1.0) * (rute.length - 1));
  final a = rute[i.floor()];
  final b = rute[i.ceil()];
  final f = i - i.floor();
  return LatLng(
    a.latitude + (b.latitude - a.latitude) * f,
    a.longitude + (b.longitude - a.longitude) * f,
  );
}

// ---------------------------------------------------------------------
//  PERKIRAAN TITIK ALAMAT PEMBELI
//  Alamat pembeli tidak punya koordinat, jadi dipakai titik kota
//  (kalau dikenal) atau ibu kota provinsinya.
// ---------------------------------------------------------------------

const Map<String, LatLng> _kota = {
  'padang': LatLng(-0.9471, 100.4172),
  'bukittinggi': LatLng(-0.3056, 100.3692),
  'payakumbuh': LatLng(-0.2240, 100.6320),
  'padang panjang': LatLng(-0.4667, 100.4000),
  'pariaman': LatLng(-0.6260, 100.1200),
  'solok': LatLng(-0.7890, 100.6550),
  'sawahlunto': LatLng(-0.6810, 100.7770),
  'batusangkar': LatLng(-0.4560, 100.5900),
  'tanah datar': LatLng(-0.4560, 100.5900),
  'agam': LatLng(-0.3264, 100.0629),
  'pesisir selatan': LatLng(-1.3500, 100.5700),
  'pekanbaru': LatLng(0.5071, 101.4478),
  'medan': LatLng(3.5952, 98.6722),
  'jambi': LatLng(-1.6101, 103.6131),
  'palembang': LatLng(-2.9761, 104.7754),
  'bengkulu': LatLng(-3.8004, 102.2655),
  'bandar lampung': LatLng(-5.3971, 105.2668),
  'batam': LatLng(1.0456, 104.0305),
  'banda aceh': LatLng(5.5483, 95.3238),
  'jakarta': LatLng(-6.2088, 106.8456),
  'jakarta pusat': LatLng(-6.1862, 106.8341),
  'jakarta selatan': LatLng(-6.2615, 106.8106),
  'jakarta barat': LatLng(-6.1683, 106.7589),
  'jakarta timur': LatLng(-6.2250, 106.9004),
  'jakarta utara': LatLng(-6.1384, 106.8640),
  'bogor': LatLng(-6.5950, 106.8166),
  'depok': LatLng(-6.4025, 106.7942),
  'tangerang': LatLng(-6.1783, 106.6319),
  'tangerang selatan': LatLng(-6.2886, 106.7179),
  'bekasi': LatLng(-6.2383, 106.9756),
  'bandung': LatLng(-6.9175, 107.6191),
  'semarang': LatLng(-6.9667, 110.4167),
  'yogyakarta': LatLng(-7.7956, 110.3695),
  'surabaya': LatLng(-7.2575, 112.7521),
  'malang': LatLng(-7.9666, 112.6326),
  'denpasar': LatLng(-8.6705, 115.2126),
  'makassar': LatLng(-5.1477, 119.4327),
  'balikpapan': LatLng(-1.2379, 116.8529),
  'pontianak': LatLng(-0.0263, 109.3425),
  'manado': LatLng(1.4748, 124.8421),
};

const Map<String, LatLng> _provinsi = {
  'aceh': LatLng(5.5483, 95.3238),
  'sumatera utara': LatLng(3.5952, 98.6722),
  'sumatera barat': LatLng(-0.9471, 100.4172),
  'riau': LatLng(0.5071, 101.4478),
  'kepulauan riau': LatLng(0.9186, 104.4665),
  'jambi': LatLng(-1.6101, 103.6131),
  'sumatera selatan': LatLng(-2.9761, 104.7754),
  'kepulauan bangka belitung': LatLng(-2.1316, 106.1169),
  'bengkulu': LatLng(-3.8004, 102.2655),
  'lampung': LatLng(-5.3971, 105.2668),
  'dki jakarta': LatLng(-6.2088, 106.8456),
  'banten': LatLng(-6.1200, 106.1503),
  'jawa barat': LatLng(-6.9175, 107.6191),
  'jawa tengah': LatLng(-6.9667, 110.4167),
  'di yogyakarta': LatLng(-7.7956, 110.3695),
  'jawa timur': LatLng(-7.2575, 112.7521),
  'bali': LatLng(-8.6705, 115.2126),
  'nusa tenggara barat': LatLng(-8.5833, 116.1167),
  'nusa tenggara timur': LatLng(-10.1772, 123.6070),
  'kalimantan barat': LatLng(-0.0263, 109.3425),
  'kalimantan tengah': LatLng(-2.2161, 113.9135),
  'kalimantan selatan': LatLng(-3.3194, 114.5908),
  'kalimantan timur': LatLng(-0.5022, 117.1536),
  'kalimantan utara': LatLng(2.8441, 117.3616),
  'sulawesi utara': LatLng(1.4748, 124.8421),
  'gorontalo': LatLng(0.5435, 123.0568),
  'sulawesi tengah': LatLng(-0.8917, 119.8707),
  'sulawesi barat': LatLng(-2.6786, 118.8869),
  'sulawesi selatan': LatLng(-5.1477, 119.4327),
  'sulawesi tenggara': LatLng(-3.9985, 122.5129),
  'maluku': LatLng(-3.6954, 128.1814),
  'maluku utara': LatLng(0.7893, 127.3842),
  'papua': LatLng(-2.5337, 140.7181),
  'papua barat': LatLng(-0.8615, 134.0620),
  'papua barat daya': LatLng(-0.8762, 131.2558),
  'papua selatan': LatLng(-8.4932, 140.4018),
  'papua tengah': LatLng(-3.3666, 135.4960),
  'papua pegunungan': LatLng(-4.0956, 138.9420),
};

/// Perkiraan titik tujuan dari nama kota & provinsi.
LatLng titikAlamat(String kota, String provinsi) {
  final k = kota
      .toLowerCase()
      .replaceFirst(RegExp(r'^(kota|kabupaten|kab\.?)\s+'), '')
      .trim();
  return _kota[k] ??
      _provinsi[provinsi.toLowerCase().trim()] ??
      const LatLng(-6.2088, 106.8456);
}

/// Tombol kecil "Satelit" / "Peta" untuk ditaruh di atas peta.
class TombolLapisanPeta extends StatelessWidget {
  final bool satelit;
  final VoidCallback onTap;

  const TombolLapisanPeta({
    super.key,
    required this.satelit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.wm;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                satelit ? Icons.map_outlined : Icons.satellite_alt,
                size: 18,
                color: w.aksen,
              ),
              const SizedBox(width: 6),
              Text(
                satelit ? 'Peta' : 'Satelit',
                style: Huruf.isi(context, 12.5, tebal: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
