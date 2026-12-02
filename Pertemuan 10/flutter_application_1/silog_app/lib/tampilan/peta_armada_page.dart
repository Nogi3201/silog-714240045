import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class PetaArmadaPage extends StatefulWidget {
  final List<Pengiriman> daftarPengiriman;

  const PetaArmadaPage({
    super.key,
    this.daftarPengiriman = const [],
  });

  @override
  State<PetaArmadaPage> createState() => _PetaArmadaPageState();
}

class _PetaArmadaPageState extends State<PetaArmadaPage> {
  final _layanan = LayananLokasi();
  final _peta = MapController();

  // Titik acuan: Gudang Utama Bandung
  static const _gudang = LatLng(-6.8842, 107.5731);

  LatLng? _posisiSaya;
  String? _pesanError;
  double? _ketelitian;

  List<Pengiriman> get _pengirimanDiterimaDenganLokasi => widget.daftarPengiriman
      .where(
        (p) =>
            p.status == 'Diterima' &&
            p.latitudeDiterima != null &&
            p.longitudeDiterima != null,
      )
      .toList();

  Future<void> _bacaPosisi() async {
    setState(() => _pesanError = null);
    try {
      final Position p = await _layanan.posisiSekarang();
      final titik = LatLng(p.latitude, p.longitude);
      if (!mounted) return;
      setState(() {
        _posisiSaya = titik;
        _ketelitian = p.accuracy;
      });
      _peta.move(titik, 14);
    } on LokasiDitolak catch (e) {
      if (!mounted) return;
      setState(() => _pesanError = e.pesan);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pesanError = 'Gagal membaca lokasi: $e');
    }
  }

  void _tampilkanInfoPenerimaan(Pengiriman p) {
    final lat = p.latitudeDiterima!.toStringAsFixed(6);
    final lon = p.longitudeDiterima!.toStringAsFixed(6);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${p.resi} (${p.pelanggan.nama}) - Diterima di $lat, $lon',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jarak = _posisiSaya == null
        ? null
        : _layanan.jarakMeter(
            _gudang.latitude,
            _gudang.longitude,
            _posisiSaya!.latitude,
            _posisiSaya!.longitude,
          );

    final titikDiterima = _pengirimanDiterimaDenganLokasi;

    return Scaffold(
      appBar: AppBar(title: const Text('Posisi Armada')),
      body: Column(
        children: [
          if (_pesanError != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade50,
              padding: const EdgeInsets.all(12),
              child: Text(
                _pesanError!,
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _peta,
              options: const MapOptions(
                initialCenter: _gudang,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.ac.ulbi.silog',
                ),
                MarkerLayer(
                  markers: [
                    const Marker(
                      point: _gudang,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.warehouse,
                        size: 36,
                        color: Colors.brown,
                      ),
                    ),
                    if (_posisiSaya != null)
                      Marker(
                        point: _posisiSaya!,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.local_shipping,
                          size: 36,
                          color: Colors.indigo,
                        ),
                      ),
                    ...titikDiterima.map(
                      (p) => Marker(
                        point: LatLng(p.latitudeDiterima!, p.longitudeDiterima!),
                        width: 120,
                        height: 54,
                        child: GestureDetector(
                          onTap: () => _tampilkanInfoPenerimaan(p),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade700,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  p.resi,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.location_on,
                                size: 30,
                                color: Colors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_posisiSaya != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [_gudang, _posisiSaya!],
                        strokeWidth: 3,
                        color: Colors.indigo,
                      ),
                    ],
                  ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (_posisiSaya != null) ...[
                  Text(
                    'Koordinat: ${_posisiSaya!.latitude.toStringAsFixed(6)}, '
                    '${_posisiSaya!.longitude.toStringAsFixed(6)}',
                  ),
                  Text('Ketelitian: ${_ketelitian?.toStringAsFixed(0)} meter'),
                  Text(
                    'Jarak dari gudang: '
                    '${(jarak! / 1000).toStringAsFixed(2)} km',
                  ),
                  const SizedBox(height: 8),
                ],
                if (titikDiterima.isNotEmpty) ...[
                  Text(
                    'Titik serah terima tercatat: ${titikDiterima.length} pengiriman',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bacaPosisi,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Baca Posisi Saya'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
