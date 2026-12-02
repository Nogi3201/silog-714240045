
import 'package:flutter/material.dart';
import '../data/data_contoh.dart';
import '../data/preferensi.dart';
import '../data/stok_repository.dart';
import '../main.dart';
import '../model/pengiriman.dart';
import '../widget/kartu_pengiriman.dart';
import 'detail_pengiriman_page.dart';
import 'form_pengiriman_page.dart';
import 'order_page.dart';
import 'peta_armada_page.dart';
import 'pindai_page.dart';
import 'stok_page.dart';

class DaftarPengirimanPage extends StatefulWidget {
  const DaftarPengirimanPage({super.key});

  @override
  State<DaftarPengirimanPage> createState() =>
      _DaftarPengirimanPageState();
}

class _DaftarPengirimanPageState
    extends State<DaftarPengirimanPage> {
  late List<Pengiriman> _daftar;
  String _filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    _daftar = List<Pengiriman>.from(daftarPengirimanContoh);
  }

  List<Pengiriman> get _hasilSaring {
    if (_filterStatus == 'Semua') {
      return _daftar;
    }

    return _daftar
        .where((p) => p.status == _filterStatus)
        .toList();
  }

  Future<void> _bukaFormulir() async {
    final hasil = await Navigator.push<Pengiriman>(
      context,
      MaterialPageRoute(
        builder: (_) => FormPengirimanPage(
          nomorResiTerdaftar:
              _daftar.map((p) => p.resi).toList(),
        ),
      ),
    );

    if (!mounted || hasil == null) return;

    setState(() {
      _daftar.insert(0, hasil);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pengiriman ${hasil.resi} berhasil ditambahkan',
        ),
      ),
    );
  }

  void _bukaStokPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StokPage()),
    );
  }

  void _bukaOrderPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrderPage()),
    );
  }

  Future<void> _bukaPindaiPage() async {
    final hasil = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(builder: (_) => const PindaiPage()),
    );

    if (!mounted || hasil == null || hasil.isEmpty) return;

    final gudangAktif = await Preferensi.ambilGudangTerakhir() ?? 'GDG-JKT';
    final ringkasan = await StokRepository.instance.tambahStokDariPemindaian(
      hasil,
      kodeGudangAktif: gudangAktif,
    );

    if (!mounted) return;

    final pesanBagian = <String>[];
    if (ringkasan.bertambah > 0) {
      pesanBagian.add(
        '+${ringkasan.bertambah} unit ditambahkan ke $gudangAktif',
      );
    }
    if (ringkasan.tidakTerdaftar.isNotEmpty) {
      pesanBagian.add(
        'Kode tidak terdaftar di $gudangAktif: '
        '${ringkasan.tidakTerdaftar.join(', ')}',
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pesanBagian.isEmpty
              ? 'Tidak ada kode barang yang diproses.'
              : pesanBagian.join(' • '),
        ),
      ),
    );
  }

  void _bukaPetaArmadaPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PetaArmadaPage(daftarPengiriman: _daftar),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const opsi = [
      'Semua',
      'Draft',
      'Menunggu Pickup',
      'Dalam Perjalanan',
      'Tiba di Kota Tujuan',
      'Diterima',
    ];

    final appState = SiLogApp.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pengiriman'),
        actions: [
          // Tombol navigasi ke Pindai Kode Barang
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Pindai Kode Barang',
            onPressed: _bukaPindaiPage,
          ),
          // Tombol navigasi ke Posisi Armada
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Posisi Armada',
            onPressed: _bukaPetaArmadaPage,
          ),
          // Tombol navigasi ke Order Layanan Web
          IconButton(
            icon: const Icon(Icons.cloud_sync_outlined),
            tooltip: 'Order Layanan Web',
            onPressed: _bukaOrderPage,
          ),
          // Tombol navigasi ke Stok Gudang
          IconButton(
            icon: const Icon(Icons.warehouse_outlined),
            tooltip: 'Stok Gudang',
            onPressed: _bukaStokPage,
          ),
          // Tombol toggle mode gelap
          IconButton(
            icon: Icon(
              appState.modeGelap
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            tooltip: appState.modeGelap ? 'Mode Terang' : 'Mode Gelap',
            onPressed: () {
              appState.ubahModeGelap(!appState.modeGelap);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: Row(
              children: opsi.map((o) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(o),
                    selected: _filterStatus == o,
                    onSelected: (_) {
                      setState(() {
                        _filterStatus = o;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          Text(
            'Menampilkan ${_hasilSaring.length} '
            'dari ${_daftar.length} data',
          ),

          Expanded(
            child: _hasilSaring.isEmpty
                ? const Center(
                    child: Text('Tidak ada data pengiriman'),
                  )
                : ListView.builder(
                    itemCount: _hasilSaring.length,
                    itemBuilder: (context, i) {
                      final item = _hasilSaring[i];

                      return KartuPengiriman(
                        pengiriman: item,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetailPengirimanPage(
                                pengiriman: item,
                              ),
                            ),
                          );
                          if (mounted) {
                            setState(() {});
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed: _bukaFormulir,
        icon: const Icon(Icons.add),
        label: const Text('Pengiriman Baru'),
      ),
    );
  }
}
