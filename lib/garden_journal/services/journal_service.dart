// Ringkasan isi file:
// - Ambil rak buku, data tanaman pengguna, dan catatan dari API jurnal.
// - Ubah respons API menjadi data yang bisa dipakai layar jurnal.
// - Kirim catatan baru, perubahan, foto, dan permintaan hapus ke server.

import 'dart:typed_data';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';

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

  // Ambil data untuk mengisi rak dan menentukan apakah pengguna sudah siap menulis.
  /// Mengambil ringkasan rak buku dan status EcoPatch/tanaman user dari `GET /api/journals/books/`.
  Future<JournalBooksResponse> fetchBooksSummary({String? sort}) async {
    final query = <String, String>{};
    if (sort != null && sort.trim().isNotEmpty) {
      query['sort'] = sort.trim();
    }
    final json = await _client.getJson(_endpoint('books/'), query: query);
    final rawBooks = json['books'] ?? json['results'];
    final rawBookList = rawBooks is List
        ? rawBooks
            .map((e) => GardenJournalBook.fromJson(e as Map<String, dynamic>))
            .toList()
        : const <GardenJournalBook>[];

    // Deduplikasi 1 buku per pasangan (plantName, ecopatchName).
    final seenBookKeys = <String>{};
    final books = <GardenJournalBook>[];
    for (final b in rawBookList) {
      final plantKey = b.plantName.trim().toLowerCase();
      final patchKey = b.ecopatchName.trim().toLowerCase();
      if (plantKey.isEmpty || !seenBookKeys.add('$plantKey::$patchKey')) {
        continue;
      }
      books.add(b);
    }

    final hasUserPlantsField = json.containsKey('user_plants');
    final rawPlants = json['user_plants'];
    var userPlants = rawPlants is List
        ? rawPlants
            .map((e) => UserPatchPlant.fromJson(e as Map<String, dynamic>))
            .toList()
        : <UserPatchPlant>[];

    var hasUserPlants = json.containsKey('has_user_plants')
        ? (json['has_user_plants'] as bool? ?? false)
        : books.isNotEmpty;
    var hasEcoPatch = json.containsKey('has_ecopatch')
        ? (json['has_ecopatch'] as bool? ?? false)
        : (hasUserPlants || books.isNotEmpty);
    var hasPlannedPlants = json['has_planned_plants'] as bool? ?? false;
    final rawPatchNames = json['ecopatch_names'];
    var ecopatchNames = rawPatchNames is List
        ? rawPatchNames
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    // Fallback ke API My EcoPatch bila endpoint books/ belum mengirim `user_plants`
    if (!hasUserPlantsField) {
      try {
        final patchService = EcoPatchService(client: _client);
        final patches = await patchService.fetchPatches();
        hasEcoPatch = patches.isNotEmpty || books.isNotEmpty;
        ecopatchNames = patches
            .map((p) => p.name.trim())
            .where((n) => n.isNotEmpty)
            .toList();
        final plantLists = await Future.wait(
          patches.map((p) => patchService.fetchPlants(p.id)),
        );
        final resolved = <UserPatchPlant>[];
        final seen = <String>{};
        var plannedFound = false;
        for (var i = 0; i < patches.length; i++) {
          final patch = patches[i];
          for (final pp in plantLists[i]) {
            if (pp.status == 'removed' || pp.name.trim().isEmpty) continue;
            if (pp.status == 'planned') plannedFound = true;
            final key = '${pp.name.trim().toLowerCase()}::${patch.id}';
            if (seen.add(key)) {
              resolved.add(UserPatchPlant(
                plantName: pp.name.trim(),
                ecopatchId: patch.id,
                ecopatchName: patch.name,
                status: pp.status,
              ));
            }
          }
        }
        userPlants = resolved;
        hasUserPlants = userPlants.isNotEmpty;
        hasPlannedPlants = plannedFound;
      } catch (_) {
        // Biarkan fallback default dari `books` jika endpoint ecopatches tidak tersedia.
      }
    }

    return JournalBooksResponse(
      books: books,
      hasEcoPatch: hasEcoPatch,
      hasUserPlants: hasUserPlants,
      hasPlannedPlants: hasPlannedPlants,
      userPlants: userPlants,
      ecopatchNames: ecopatchNames,
    );
  }

  /// Mengambil daftar rak buku per tanaman dari `GET /api/journals/books/`.
  Future<List<GardenJournalBook>> fetchBooks({String? sort}) async {
    final query = <String, String>{};
    if (sort != null && sort.trim().isNotEmpty) {
      query['sort'] = sort.trim();
    }
    final json = await _client.getJson(_endpoint('books/'), query: query);
    final rawBooks = json['books'] ?? json['results'];
    if (rawBooks is List) {
      return rawBooks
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

    final allEntries = <GardenJournalEntry>[];
    for (var page = 1; page <= 50; page++) {
      final pageQuery = <String, String>{
        ...query,
        if (page > 1) 'page': '$page',
      };
      final json = await _client.getJson(_endpoint(), query: pageQuery);
      final rawResults = json['results'];
      if (rawResults is List) {
        allEntries.addAll(
          rawResults
              .map((e) => GardenJournalEntry.fromJson(e as Map<String, dynamic>)),
        );
      }
      if (json['next'] == null || rawResults is! List || rawResults.isEmpty) {
        break;
      }
    }
    return allEntries;
  }

  /// Mengambil detail satu catatan jurnal berdasarkan ID.
  Future<GardenJournalEntry> fetchEntryDetail(int id) async {
    final json = await _client.getJson(_endpoint('$id/'));
    return GardenJournalEntry.fromJson(json);
  }

  // Buat catatan lewat JSON atau lewat multipart kalau pengguna menyertakan foto.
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

  // Perbarui catatan yang dipilih dan sertakan foto jika pengguna memilih foto baru.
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

  // Kirim foto saja saat pengguna memilih unggah cepat dari halaman buku.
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
