import 'dart:typed_data';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';

/// Pemanggil REST API DRF untuk modul Garden Journal.
///
/// Mendukung endpoint (base: `/journals/`):
/// - `GET  /api/journals/`         (List semua jurnal user)
/// - `POST /api/journals/`         (Buat catatan baru)
/// - `GET  /api/journals/books/`   (Rak buku per tanaman)
/// - `GET  /api/journals/<id>/`    (Detail catatan)
/// - `PATCH /api/journals/<id>/`   (Ubah catatan / unggah foto)
/// - `DELETE /api/journals/<id>/`  (Hapus catatan)
class JournalService {
  JournalService({ApiClient? client, String? basePath})
      : _client = client ?? ApiClient(),
        basePath = basePath ?? '/journals/';

  final ApiClient _client;

  /// Path dasar endpoint. Default `/journals/` sesuai routing Django API mobile
  /// (`path('journals/', ...)` di `ecopatch_project/api_urls.py`).
  String basePath;

  String? get token => _client.token;
  set token(String? value) => _client.token = value;

  String _endpoint([String sub = '']) {
    final cleanBase = basePath.endsWith('/') ? basePath : '$basePath/';
    final cleanSub = sub.startsWith('/') ? sub.substring(1) : sub;
    return '$cleanBase$cleanSub';
  }

  /// Mengambil daftar rak buku per tanaman dari `GET /api/journals/books/`.
  Future<List<GardenJournalBook>> fetchBooks({String? sort}) async {
    final query = <String, String>{};
    if (sort != null && sort.trim().isNotEmpty) {
      query['sort'] = sort.trim();
    }
    final json = await _client.getJson(_endpoint('books/'), query: query);
    final rawBooks = json['books'];
    if (rawBooks is List) {
      return rawBooks
          .map((e) => GardenJournalBook.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    // Fallback jika API mengembalikan results biasa
    final rawResults = json['results'];
    if (rawResults is List) {
      return rawResults
          .map((e) => GardenJournalBook.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }

  /// Mengambil daftar catatan jurnal milik user dengan filter opsional.
  Future<List<GardenJournalEntry>> fetchEntries({
    String? plantName,
    String? ecopatchName,
    String? condition,
    String? sort,
  }) async {
    final query = <String, String>{};
    if (plantName != null && plantName.trim().isNotEmpty) {
      query['plant_name'] = plantName.trim();
    }
    if (ecopatchName != null && ecopatchName.trim().isNotEmpty) {
      query['ecopatch_name'] = ecopatchName.trim();
    }
    if (condition != null && condition.trim().isNotEmpty) {
      query['condition'] = condition.trim();
    }
    if (sort != null && sort.trim().isNotEmpty) {
      query['sort'] = sort.trim();
    }

    final json = await _client.getJson(_endpoint(), query: query);
    final rawResults = json['results'];
    if (rawResults is List) {
      return rawResults
          .map((e) => GardenJournalEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }

  /// Mengambil detail satu catatan jurnal berdasarkan ID.
  Future<GardenJournalEntry> fetchEntryDetail(int id) async {
    final json = await _client.getJson(_endpoint('$id/'));
    return GardenJournalEntry.fromJson(json);
  }

  /// Membuat catatan jurnal baru. Jika ada foto ([image]), dikirim lewat multipart.
  Future<GardenJournalEntry> createEntry({
    required String plantName,
    required DateTime date,
    required String title,
    required String notes,
    String plantCondition = 'healthy',
    double? plantHeight,
    String ecopatchName = '',
    String coverPattern = 'flowers',
    String coverColor = '',
    Uint8List? image,
    String? imageName,
  }) async {
    final fields = <String, String>{
      'plant_name': plantName.trim(),
      'date': "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'title': title.trim(),
      'notes': notes.trim(),
      'plant_condition': plantCondition,
      'cover_pattern': coverPattern,
      'cover_color': coverColor,
      if (ecopatchName.trim().isNotEmpty) 'ecopatch_name': ecopatchName.trim(),
      if (plantHeight != null) 'plant_height': plantHeight.toString(),
    };

    if (image != null) {
      final json = await _client.sendMultipart(
        _endpoint(),
        method: 'POST',
        fields: fields,
        image: image,
        imageName: imageName ?? 'journal_photo.jpg',
      );
      return GardenJournalEntry.fromJson(json);
    } else {
      final json = await _client.postJson(_endpoint(), fields);
      return GardenJournalEntry.fromJson(json);
    }
  }

  /// Mengubah catatan jurnal yang sudah ada.
  Future<GardenJournalEntry> updateEntry(
    int id, {
    required String plantName,
    required DateTime date,
    required String title,
    required String notes,
    String plantCondition = 'healthy',
    double? plantHeight,
    String ecopatchName = '',
    String coverPattern = 'flowers',
    String coverColor = '',
    Uint8List? image,
    String? imageName,
  }) async {
    final fields = <String, String>{
      'plant_name': plantName.trim(),
      'date': "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'title': title.trim(),
      'notes': notes.trim(),
      'plant_condition': plantCondition,
      'cover_pattern': coverPattern,
      'cover_color': coverColor,
      if (ecopatchName.trim().isNotEmpty) 'ecopatch_name': ecopatchName.trim(),
      if (plantHeight != null) 'plant_height': plantHeight.toString(),
    };

    if (image != null) {
      final json = await _client.sendMultipart(
        _endpoint('$id/'),
        method: 'PATCH',
        fields: fields,
        image: image,
        imageName: imageName ?? 'journal_photo.jpg',
      );
      return GardenJournalEntry.fromJson(json);
    } else {
      final json = await _client.patchJson(_endpoint('$id/'), fields);
      return GardenJournalEntry.fromJson(json);
    }
  }

  /// Mengunggah foto cepat ke catatan yang sudah ada.
  Future<GardenJournalEntry> quickUploadPhoto(
    int id,
    Uint8List imageBytes,
    String filename,
  ) async {
    final json = await _client.sendMultipart(
      _endpoint('$id/'),
      method: 'PATCH',
      image: imageBytes,
      imageName: filename,
    );
    return GardenJournalEntry.fromJson(json);
  }

  /// Menghapus satu catatan jurnal.
  Future<void> deleteEntry(int id) async {
    await _client.delete(_endpoint('$id/'));
  }
}
