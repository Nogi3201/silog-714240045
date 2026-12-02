import 'package:flutter/material.dart';

import '../data/order_api.dart';
import '../data/stok_repository.dart';
import '../model/order.dart';

/// Halaman daftar Order dari layanan web (Modul 09).
class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _api = OrderApi();
  final _cache = StokRepository.instance;
  final _cariC = TextEditingController();

  late Future<List<Order>> _future;
  String? _pesanPeringatan;
  String _kataCari = '';

  @override
  void initState() {
    super.initState();
    _future = _ambilDenganCadangan();
  }

  @override
  void dispose() {
    _api.tutup();
    _cariC.dispose();
    super.dispose();
  }

  Future<List<Order>> _ambilDenganCadangan() async {
    try {
      final daring = await _api.ambilDaftar();
      await _cache.simpanSemuaOrder(daring);
      _pesanPeringatan = null;
      return daring;
    } on GagalApi catch (e) {
      final lokal = await _cache.ambilSemuaOrder();
      if (lokal.isEmpty) rethrow;
      _pesanPeringatan =
          'Menampilkan data tersimpan (mungkin belum terbaru). $e';
      return lokal;
    }
  }

  Future<void> _muatUlang() async {
    setState(() {
      _future = _ambilDenganCadangan();
    });
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  Future<void> _kirimContoh() async {
    try {
      final hasil = await _api.kirimOrder(
        Order(
          idPelanggan: 7,
          judul: 'Order pengiriman Bandung - Surabaya',
          keterangan: '3 koli, berat total 42 kg, layanan reguler',
        ),
      );
      _tampilkanPesan('Order terkirim dengan id ${hasil.id}');
    } on GagalApi catch (e) {
      _tampilkanPesan('Gagal: $e');
    }
  }

  Future<void> _dialogPerbarui(Order order, List<Order> daftarSaatIni) async {
    if (order.id == null) {
      _tampilkanPesan('Order belum memiliki ID untuk diperbarui');
      return;
    }

    final judulC = TextEditingController(text: order.judul);
    final ketC = TextEditingController(text: order.keterangan);
    final formKey = GlobalKey<FormState>();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Perbarui Order #${order.id}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: judulC,
                decoration: const InputDecoration(
                  labelText: 'Judul Order',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: ketC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Keterangan',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Keterangan wajib diisi'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan != true) {
      judulC.dispose();
      ketC.dispose();
      return;
    }

    final orderBaru = order.salinDengan(
      judul: judulC.text.trim(),
      keterangan: ketC.text.trim(),
    );
    judulC.dispose();
    ketC.dispose();

    try {
      final hasil = await _api.perbaruiOrder(orderBaru);
      final diperbarui = daftarSaatIni
          .map((item) => item.id == order.id ? hasil : item)
          .toList();
      await _cache.simpanSemuaOrder(diperbarui);
      if (!mounted) return;
      setState(() {
        _future = Future.value(diperbarui);
      });
      _tampilkanPesan('Order #${hasil.id} berhasil diperbarui');
    } on GagalApi catch (e) {
      _tampilkanPesan('Gagal memperbarui: $e');
    }
  }

  Future<void> _konfirmasiHapus(Order order, List<Order> daftarSaatIni) async {
    if (order.id == null) {
      _tampilkanPesan('Order belum memiliki ID untuk dihapus');
      return;
    }

    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Order'),
        content: Text('Yakin ingin menghapus order #${order.id} "${order.judul}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju != true) return;

    try {
      await _api.hapusOrder(order.id!);
      final tersisa =
          daftarSaatIni.where((item) => item.id != order.id).toList();
      await _cache.simpanSemuaOrder(tersisa);
      if (!mounted) return;
      setState(() {
        _future = Future.value(tersisa);
      });
      _tampilkanPesan('Order #${order.id} berhasil dihapus');
    } on GagalApi catch (e) {
      _tampilkanPesan('Gagal menghapus: $e');
    }
  }

  List<Order> _saringOrder(List<Order> data) {
    final kata = _kataCari.trim().toLowerCase();
    if (kata.isEmpty) return data;
    return data
        .where((o) => o.judul.toLowerCase().contains(kata))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order dari Layanan Web'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: _muatUlang,
          ),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return RefreshIndicator(
              onRefresh: _muatUlang,
              child: ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Belum ada order yang tercatat')),
                ],
              ),
            );
          }

          final hasilCari = _saringOrder(data);

          return Column(
            children: [
              if (_pesanPeringatan != null)
                Material(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Theme.of(context)
                              .colorScheme
                              .onTertiaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _pesanPeringatan!,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _cariC,
                  decoration: InputDecoration(
                    hintText: 'Cari order berdasarkan judul...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataCari.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _cariC.clear();
                              setState(() => _kataCari = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (nilai) {
                    setState(() => _kataCari = nilai);
                  },
                ),
              ),
              Expanded(
                child: hasilCari.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.search_off,
                                size: 48,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tidak ada order dengan judul "$_kataCari"',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _muatUlang,
                        child: ListView.separated(
                          itemCount: hasilCari.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final o = hasilCari[i];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text('${o.id ?? '-'}'),
                              ),
                              title: Text(
                                o.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                o.keterangan,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Plg ${o.idPelanggan}'),
                                  PopupMenuButton<String>(
                                    onSelected: (aksi) {
                                      if (aksi == 'edit') {
                                        _dialogPerbarui(o, data);
                                      } else if (aksi == 'hapus') {
                                        _konfirmasiHapus(o, data);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Perbarui'),
                                      ),
                                      PopupMenuItem(
                                        value: 'hapus',
                                        child: Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _kirimContoh,
        icon: const Icon(Icons.cloud_upload),
        label: const Text('Kirim Order'),
      ),
    );
  }
}

