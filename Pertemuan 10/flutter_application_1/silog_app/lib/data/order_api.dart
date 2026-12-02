import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../model/order.dart';

/// Exception terstruktur untuk kegagalan pemanggilan REST API.
class GagalApi implements Exception {
  final String pesan;
  final int? kode;

  GagalApi(this.pesan, {this.kode});

  @override
  String toString() => pesan;
}

/// Layanan komunikasi REST API untuk data Order (Modul 09).
class OrderApi {
  static const _basis = 'https://jsonplaceholder.typicode.com';
  static const _batasWaktu = Duration(seconds: 12);
  static const _headerJson = {
    'Content-Type': 'application/json; charset=UTF-8',
  };

  final http.Client _client;

  OrderApi({http.Client? client}) : _client = client ?? http.Client();

  /// Menjalankan permintaan HTTP dengan batas waktu dan penanganan error seragam.
  Future<T> _jalankan<T>(
    Future<http.Response> Function() permintaan,
    T Function(http.Response res) padaSukses, {
    String pesanTimeout = 'Waktu tunggu habis, periksa jaringan Anda',
  }) async {
    try {
      final res = await permintaan().timeout(_batasWaktu);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return padaSukses(res);
      }

      switch (res.statusCode) {
        case 400:
          throw GagalApi(
            'Permintaan tidak sah, periksa kembali data input',
            kode: 400,
          );
        case 401:
          throw GagalApi(
            'Akses tidak diizinkan, silakan masuk kembali',
            kode: 401,
          );
        case 404:
          throw GagalApi('Data order tidak ditemukan', kode: 404);
        default:
          if (res.statusCode >= 500) {
            throw GagalApi(
              'Server sedang bermasalah, coba beberapa saat lagi',
              kode: res.statusCode,
            );
          }
          throw GagalApi('Permintaan ditolak server', kode: res.statusCode);
      }
    } on GagalApi {
      rethrow;
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi(pesanTimeout);
    } on FormatException {
      throw GagalApi('Format data dari server tidak sesuai');
    } on http.ClientException {
      throw GagalApi('Gagal terhubung ke server');
    }
  }

  /// Mengambil daftar order dari server melalui HTTP GET.
  Future<List<Order>> ambilDaftar({int limit = 10}) {
    final url = Uri.parse('$_basis/posts?_limit=$limit');
    return _jalankan(
      () => _client.get(url),
      (res) {
        if (res.body.trim().isEmpty) {
          throw GagalApi('Respons dari server kosong', kode: res.statusCode);
        }
        final decoded = jsonDecode(res.body);
        if (decoded is! List<dynamic>) {
          throw const FormatException('Respons daftar bukan berupa JSON array');
        }
        return decoded
            .map((e) => Order.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  /// Mengirim order baru ke server melalui HTTP POST.
  Future<Order> kirimOrder(Order order) {
    final url = Uri.parse('$_basis/posts');
    return _jalankan(
      () => _client.post(
        url,
        headers: _headerJson,
        body: jsonEncode(order.toJson()),
      ),
      (res) {
        if (res.body.trim().isEmpty) {
          throw GagalApi('Respons dari server kosong', kode: res.statusCode);
        }
        final decoded = jsonDecode(res.body);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Respons order bukan berupa JSON object');
        }
        return Order.fromJson(decoded);
      },
      pesanTimeout: 'Waktu tunggu habis saat mengirim order',
    );
  }

  /// Memperbarui order yang sudah ada melalui HTTP PUT.
  Future<Order> perbaruiOrder(Order order) {
    if (order.id == null) {
      throw GagalApi('ID order tidak valid untuk diperbarui', kode: 400);
    }
    final url = Uri.parse('$_basis/posts/${order.id}');
    final payload = <String, dynamic>{
      'id': order.id,
      ...order.toJson(),
    };
    return _jalankan(
      () => _client.put(
        url,
        headers: _headerJson,
        body: jsonEncode(payload),
      ),
      (res) {
        if (res.body.trim().isEmpty) {
          return order;
        }
        final decoded = jsonDecode(res.body);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Respons pembaruan bukan JSON object');
        }
        return Order.fromJson(decoded);
      },
      pesanTimeout: 'Waktu tunggu habis saat memperbarui order',
    );
  }

  /// Menghapus order berdasarkan id melalui HTTP DELETE.
  Future<void> hapusOrder(int id) {
    final url = Uri.parse('$_basis/posts/$id');
    return _jalankan(
      () => _client.delete(url),
      (_) {},
      pesanTimeout: 'Waktu tunggu habis saat menghapus order',
    );
  }

  /// Menutup HTTP client untuk membebaskan resource.
  void tutup() => _client.close();
}

