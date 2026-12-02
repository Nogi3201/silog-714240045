import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

/// Halaman detail untuk satu pengiriman.
///
/// Menampilkan informasi pengiriman, informasi pelanggan, rincian barang,
/// pembaruan status beserta pencatatan koordinat saat "Diterima", serta
/// pengambilan foto bukti serah terima.
class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;

  const DetailPengirimanPage({super.key, required this.pengiriman});

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  static const List<String> _urutanStatus = [
    'Draft',
    'Menunggu Pickup',
    'Dalam Perjalanan',
    'Tiba di Kota Tujuan',
    'Diterima',
  ];

  final _layananLokasi = LayananLokasi();
  final _pemilihGambar = ImagePicker();

  bool _sedangAmbilLokasi = false;
  bool _sedangAmbilFoto = false;

  /// Memformat angka sebagai mata uang Rupiah.
  String _formatRupiah(double nilai) {
    final angka = nilai.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(angka[i]);
    }
    return 'Rp${buffer.toString()}';
  }

  /// Memformat tanggal menjadi dd/MM/yyyy.
  String _formatTanggal(DateTime tanggal) {
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${tanggal.year}';
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'Diterima':
        return Colors.green.shade100;
      case 'Dalam Perjalanan':
        return Colors.blue.shade100;
      case 'Tiba di Kota Tujuan':
        return Colors.teal.shade100;
      case 'Menunggu Pickup':
        return Colors.orange.shade100;
      default:
        return Colors.grey.shade200;
    }
  }

  Color _warnaTeksStatus(String status) {
    switch (status) {
      case 'Diterima':
        return Colors.green.shade800;
      case 'Dalam Perjalanan':
        return Colors.blue.shade800;
      case 'Tiba di Kota Tujuan':
        return Colors.teal.shade800;
      case 'Menunggu Pickup':
        return Colors.orange.shade800;
      default:
        return Colors.grey.shade700;
    }
  }

  Future<void> _ubahStatusPengiriman(String statusBaru) async {
    final p = widget.pengiriman;
    if (statusBaru == p.status) return;

    if (statusBaru == 'Diterima') {
      setState(() => _sedangAmbilLokasi = true);
      try {
        final pos = await _layananLokasi.posisiSekarang();
        if (!mounted) return;
        setState(() {
          p.ubahStatus(statusBaru);
          p.latitudeDiterima = pos.latitude;
          p.longitudeDiterima = pos.longitude;
          p.waktuDiterima = DateTime.now();
          _sedangAmbilLokasi = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status Diterima & koordinat tercatat: '
              '${pos.latitude.toStringAsFixed(6)}, '
              '${pos.longitude.toStringAsFixed(6)}',
            ),
          ),
        );
      } on LokasiDitolak catch (e) {
        if (!mounted) return;
        setState(() {
          p.ubahStatus(statusBaru);
          _sedangAmbilLokasi = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status diubah ke Diterima, namun koordinat gagal dicatat: ${e.pesan}',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          p.ubahStatus(statusBaru);
          _sedangAmbilLokasi = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status diubah ke Diterima, namun koordinat gagal dicatat: $e',
            ),
          ),
        );
      }
      return;
    }

    setState(() {
      p.ubahStatus(statusBaru);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status diperbarui menjadi $statusBaru')),
    );
  }

  Future<void> _ambilFotoBukti(ImageSource sumber) async {
    setState(() => _sedangAmbilFoto = true);
    try {
      final XFile? foto = await _pemilihGambar.pickImage(
        source: sumber,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (foto == null) {
        if (mounted) setState(() => _sedangAmbilFoto = false);
        return;
      }
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      setState(() {
        widget.pengiriman.fotoBuktiBytes = bytes;
        widget.pengiriman.fotoBuktiNama = foto.name;
        _sedangAmbilFoto = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto bukti serah terima berhasil disimpan')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sedangAmbilFoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pengiriman;
    final indeksSaatIni = _urutanStatus.indexOf(p.status);
    final opsiStatusBerikutnya = indeksSaatIni < 0
        ? _urutanStatus
        : _urutanStatus.sublist(indeksSaatIni);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.resi),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_long),
                        const SizedBox(width: 8),
                        const Text(
                          'Nomor Resi',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.resi,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _warnaStatus(p.status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.status,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _warnaTeksStatus(p.status),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: p.status,
                      decoration: const InputDecoration(
                        labelText: 'Perbarui Status Pengiriman',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: opsiStatusBerikutnya
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s),
                            ),
                          )
                          .toList(),
                      onChanged: _sedangAmbilLokasi
                          ? null
                          : (nilai) {
                              if (nilai != null) {
                                _ubahStatusPengiriman(nilai);
                              }
                            },
                    ),
                    if (_sedangAmbilLokasi) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 4),
                      const Text(
                        'Mengambil koordinat lokasi serah terima...',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _KartuSeksi(
              judul: 'Informasi Pengiriman',
              ikon: Icons.local_shipping_outlined,
              children: [
                _BarisSeksi(
                  label: 'Gudang Asal',
                  nilai: '${p.asal.nama} (${p.asal.kota})',
                ),
                _BarisSeksi(label: 'Kota Tujuan', nilai: p.kotaTujuan),
                _BarisSeksi(
                  label: 'Tanggal Kirim',
                  nilai: _formatTanggal(p.tanggalKirim),
                ),
                if (p.latitudeDiterima != null && p.longitudeDiterima != null)
                  _BarisSeksi(
                    label: 'Koordinat Diterima',
                    nilai:
                        '${p.latitudeDiterima!.toStringAsFixed(6)}, '
                        '${p.longitudeDiterima!.toStringAsFixed(6)}',
                    tebal: true,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _KartuSeksi(
              judul: 'Informasi Pelanggan',
              ikon: Icons.person_outline,
              children: [
                _BarisSeksi(
                  label: 'Kode Pelanggan',
                  nilai: p.pelanggan.kode,
                ),
                _BarisSeksi(label: 'Nama', nilai: p.pelanggan.nama),
                _BarisSeksi(
                  label: 'Telepon',
                  nilai: p.pelanggan.nomorTelepon,
                ),
                _BarisSeksi(label: 'Alamat', nilai: p.pelanggan.alamat),
              ],
            ),
            const SizedBox(height: 12),
            _KartuSeksi(
              judul: 'Rincian Barang',
              ikon: Icons.inventory_2_outlined,
              children: [
                _BarisSeksi(label: 'Kode Barang', nilai: p.barang.kode),
                _BarisSeksi(label: 'Nama Barang', nilai: p.barang.nama),
                _BarisSeksi(label: 'Satuan', nilai: p.barang.satuan),
                _BarisSeksi(
                  label: 'Berat Satuan',
                  nilai: '${p.barang.beratKg} kg',
                ),
                _BarisSeksi(
                  label: 'Harga Satuan',
                  nilai: _formatRupiah(p.barang.hargaSatuan),
                ),
                _BarisSeksi(
                  label: 'Jumlah',
                  nilai: '${p.jumlah} ${p.barang.satuan}',
                ),
                const Divider(),
                _BarisSeksi(
                  label: 'Total Nilai Barang',
                  nilai: _formatRupiah(p.nilaiBarang),
                  tebal: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _KartuSeksi(
              judul: 'Bukti Serah Terima',
              ikon: Icons.photo_camera_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _sedangAmbilFoto
                            ? null
                            : () => _ambilFotoBukti(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Kamera'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _sedangAmbilFoto
                            ? null
                            : () => _ambilFotoBukti(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                if (_sedangAmbilFoto) ...[
                  const SizedBox(height: 12),
                  const Center(child: CircularProgressIndicator()),
                ] else if (p.fotoBuktiBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      p.fotoBuktiBytes!,
                      width: double.infinity,
                      height: 220,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (p.fotoBuktiNama != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      p.fotoBuktiNama!,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada foto bukti serah terima.',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Daftar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu seksi dengan judul dan daftar baris informasi.
class _KartuSeksi extends StatelessWidget {
  final String judul;
  final IconData ikon;
  final List<Widget> children;

  const _KartuSeksi({
    required this.judul,
    required this.ikon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, size: 20),
                const SizedBox(width: 8),
                Text(
                  judul,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Satu baris label dan nilai pada kartu informasi.
class _BarisSeksi extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;

  const _BarisSeksi({
    required this.label,
    required this.nilai,
    this.tebal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          const Text(': ', style: TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              nilai,
              style: TextStyle(
                fontSize: 13,
                fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
