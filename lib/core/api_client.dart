import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'config.dart';

/// Respons non-2xx dari API, membawa status dan pesan yang bisa ditampilkan.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.fields = const {}});

  final int statusCode;
  final String message;

  /// Error validasi per field, misalnya `{'title': ['Judul wajib diisi.']}`.
  final Map<String, List<String>> fields;

  /// 401 (belum login) atau 403 (bukan pemilik / tidak punya izin).
  bool get isAuthError => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Klien HTTP untuk API Django EcoPatch.
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.token,
    this.timeout = const Duration(seconds: 15),
  })  : _client = client ?? http.Client(),
        baseUrl = _trimSlash(baseUrl ?? apiBaseUrl);

  final http.Client _client;
  final String baseUrl;

  /// Batas waktu tiap request. Tanpa ini, koneksi yang menggantung membuat
  /// spinner berputar selamanya tanpa pesan.
  final Duration timeout;

  /// Token DRF. Null atau kosong berarti request dikirim sebagai guest.
  String? token;

  /// Memberi tahu My EcoPatch bahwa tanaman ditambah dari Plant Library.
  final ecoPatchRevision = ValueNotifier<int>(0);

  /// Jalankan [future] dengan [timeout], lalu ubah timeout menjadi
  /// [ApiException] agar bisa ditampilkan seperti error API lainnya.
  Future<T> _withTimeout<T>(Future<T> future) async {
    try {
      return await future.timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        408,
        'Koneksi terlalu lama. Periksa jaringan lalu coba lagi.',
      );
    }
  }

  static String _trimSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  Map<String, String> _headers({bool json = false}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json; charset=UTF-8',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Token $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final response =
        await _withTimeout(_client.get(_uri(path, query), headers: _headers()));
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _withTimeout(_client.post(
      _uri(path),
      headers: _headers(json: true),
      body: jsonEncode(body),
    ));
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _withTimeout(_client.patch(
      _uri(path),
      headers: _headers(json: true),
      body: jsonEncode(body),
    ));
    return _decodeObject(response);
  }

  Future<void> delete(String path) async {
    final response =
        await _withTimeout(_client.delete(_uri(path), headers: _headers()));
    _ensureSuccess(response);
  }

  /// Mengirim form multipart, dipakai untuk listing yang membawa foto.
  ///
  /// Server menolak unggahan yang `content_type`-nya bukan `image/jpeg`,
  /// `image/png`, atau `image/webp`, jadi tipenya ditentukan dari nama file
  /// (atau [imageContentType] bila pemanggil sudah tahu).
  Future<Map<String, dynamic>> sendMultipart(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    Uint8List? image,
    String? imageName,
    String imageField = 'image',
    String? imageContentType,
  }) async {
    final request = http.MultipartRequest(method, _uri(path))
      ..headers.addAll(_headers())
      ..fields.addAll(fields);

    if (image != null) {
      final name = imageName ?? 'foto.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          imageField,
          image,
          filename: name,
          contentType: _imageType(imageContentType ?? _typeForName(name)),
        ),
      );
    }

    final response = await _withTimeout(() async {
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    }());
    return _decodeObject(response);
  }

  static MediaType? _imageType(String? value) =>
      value == null ? null : MediaType.parse(value);

  static String? _typeForName(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return null;
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    _ensureSuccess(response);
    if (response.body.isEmpty) return const {};

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;

    // Sebagian endpoint bisa mengembalikan list langsung bila pagination mati.
    if (decoded is List) {
      return {
        'count': decoded.length,
        'next': null,
        'previous': null,
        'results': decoded,
      };
    }

    throw const FormatException('Respons API bukan objek JSON.');
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw _error(response);
  }

  ApiException _error(http.Response response) {
    final fields = <String, List<String>>{};
    var message = '';

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String) message = detail;

        decoded.forEach((key, value) {
          if (key == 'detail') return;
          final messages = _messages(value);
          if (messages.isNotEmpty) fields[key] = messages;
        });

        if (message.isEmpty) {
          message = fields.values.expand((item) => item).join('\n');
        }
      }
    } on FormatException {
      // Body bukan JSON, misalnya halaman 404 HTML.
    }

    if (message.isEmpty) message = 'Permintaan gagal (${response.statusCode}).';
    return ApiException(response.statusCode, message, fields: fields);
  }

  List<String> _messages(dynamic value) {
    if (value is String) return [value];
    if (value is List) return value.expand(_messages).toList();
    if (value is Map) return value.values.expand(_messages).toList();
    return const [];
  }
}
