// Ringkasan isi file:
// - Kelola data rak, catatan, dan kesiapan akun untuk menulis.
// - Terapkan pencarian, filter, dan urutan serta hitung aktivitas jurnal.
// - Teruskan aksi simpan, unggah foto, dan hapus ke layanan jurnal.

import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/services/journal_service.dart';

/// Data satu hari pada kalender 7 hari terakhir.
class WeekDayActivity {
  final DateTime date;
  final String dayName;
  final bool hasEntry;
  final bool isToday;

  const WeekDayActivity({
    required this.date,
    required this.dayName,
    required this.hasEntry,
    required this.isToday,
  });
}

/// State management untuk modul Garden Journal.
class JournalProvider extends ChangeNotifier {
  JournalProvider({JournalService? service})
      : _service = service ?? JournalService();

  final JournalService _service;

  JournalService get service => _service;

  bool _isLoading = false;
  bool _needsLogin = false;
  String? _errorMessage;

  List<GardenJournalBook> _books = [];
  List<GardenJournalEntry> _allEntries = [];
  List<GardenJournalEntry> _filteredEntries = [];
  bool _hasEcoPatch = false;
  bool _hasUserPlants = false;
  bool _hasPlannedPlants = false;
  List<UserPatchPlant> _userPlants = [];
  List<String>? _ecopatchNames;

  // Filter state
  String _searchQuery = '';
  String? _selectedCondition;
  String? _selectedEcopatch;
  String? _selectedPhotoFilter; // null | 'with_photo' | 'without_photo'
  String _selectedSort = 'newest';

  bool get isLoading => _isLoading;
  bool get needsLogin => _needsLogin;
  String? get errorMessage => _errorMessage;
  List<GardenJournalBook> get books => _books;
  List<GardenJournalEntry> get allEntries => _allEntries;
  List<GardenJournalEntry> get filteredEntries => _filteredEntries;
  bool get hasEcoPatch => _hasEcoPatch;
  bool get hasUserPlants => _hasUserPlants;
  bool get hasPlannedPlants => _hasPlannedPlants;
  List<UserPatchPlant> get userPlants => _userPlants;
  List<String> get ecopatchNames => _ecopatchNames ?? const [];
  // Pengguna bisa menulis kalau sudah punya EcoPatch dan tanaman yang memenuhi syarat.
  bool get canWriteJournal => _hasEcoPatch && _hasUserPlants;

  /// Daftar buku tersaring (pencarian, EcoPatch, kondisi, foto) dan terurut sesuai [selectedSort].
  List<GardenJournalBook> get filteredBooks {
    final query = _searchQuery.trim().toLowerCase();
    final ecopatchFilter = _selectedEcopatch?.trim().toLowerCase();
    final list = _books.where((b) {
      final matchesSearch = query.isEmpty ||
          b.plantName.toLowerCase().contains(query) ||
          b.ecopatchName.toLowerCase().contains(query);
      final matchesCond = _selectedCondition == null ||
          _selectedCondition!.isEmpty ||
          b.latestCondition == _selectedCondition;
      final matchesEcopatch = ecopatchFilter == null ||
          ecopatchFilter.isEmpty ||
          b.ecopatchName.toLowerCase() == ecopatchFilter;

      bool matchesPhoto = true;
      if (_selectedPhotoFilter != null && _selectedPhotoFilter!.isNotEmpty) {
        final plantEntries = getEntriesForPlant(
          b.plantName,
          ecopatchName: b.ecopatchName,
        );
        if (_selectedPhotoFilter == 'with_photo') {
          matchesPhoto = plantEntries.isNotEmpty
              ? plantEntries.any((e) => e.image != null && e.image!.isNotEmpty)
              : (b.imageUrl != null && b.imageUrl!.isNotEmpty);
        } else if (_selectedPhotoFilter == 'without_photo') {
          matchesPhoto = plantEntries.isNotEmpty
              ? plantEntries.any((e) => e.image == null || e.image!.isEmpty)
              : (b.imageUrl == null || b.imageUrl!.isEmpty);
        }
      }

      return matchesSearch && matchesCond && matchesEcopatch && matchesPhoto;
    }).toList();

    list.sort((a, b) {
      switch (_selectedSort) {
        case 'oldest':
          final cmp = (a.latestDate ?? '').compareTo(b.latestDate ?? '');
          return cmp != 0
              ? cmp
              : a.plantName.toLowerCase().compareTo(b.plantName.toLowerCase());
        case 'a_z':
          return a.plantName.toLowerCase().compareTo(b.plantName.toLowerCase());
        case 'z_a':
          return b.plantName.toLowerCase().compareTo(a.plantName.toLowerCase());
        case 'newest':
        default:
          final cmp = (b.latestDate ?? '').compareTo(a.latestDate ?? '');
          return cmp != 0
              ? cmp
              : a.plantName.toLowerCase().compareTo(b.plantName.toLowerCase());
      }
    });
    return list;
  }

  /// Daftar unik nama EcoPatch yang tersedia untuk dropdown filter.
  List<String> get availableEcopatches {
    final names = <String>{};
    for (final b in _books) {
      if (b.ecopatchName.trim().isNotEmpty) names.add(b.ecopatchName.trim());
    }
    for (final e in _allEntries) {
      if (e.ecopatchName.trim().isNotEmpty) names.add(e.ecopatchName.trim());
    }
    for (final p in _userPlants) {
      if (p.ecopatchName.trim().isNotEmpty) names.add(p.ecopatchName.trim());
    }
    for (final name in (_ecopatchNames ?? const <String>[])) {
      if (name.trim().isNotEmpty) names.add(name.trim());
    }
    final sorted = names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  String get searchQuery => _searchQuery;
  String? get selectedCondition => _selectedCondition;
  String? get selectedEcopatch => _selectedEcopatch;
  String? get selectedPhotoFilter => _selectedPhotoFilter;
  String get selectedSort => _selectedSort;
  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedCondition != null ||
      _selectedEcopatch != null ||
      _selectedPhotoFilter != null ||
      _selectedSort != 'newest';

  int get totalBooks => _books.length;
  int get totalEntries => _allEntries.length;

  /// Jumlah hari unik user menulis catatan.
  int get daysWrittenCount {
    final uniqueDays = <String>{};
    for (final e in _allEntries) {
      final ymd = '${e.date.year}-${e.date.month}-${e.date.day}';
      uniqueDays.add(ymd);
    }
    return uniqueDays.length;
  }

  // Siapkan aktivitas tujuh hari terakhir untuk kalender di halaman jurnal.
  /// Data aktivitas 7 hari terakhir untuk strip kalender.
  List<WeekDayActivity> get last7Days {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = <WeekDayActivity>[];

    final datesWithEntries = <String>{};
    for (final e in _allEntries) {
      datesWithEntries.add('${e.date.year}-${e.date.month}-${e.date.day}');
    }

    final dayNames = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

    for (int i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key = '${d.year}-${d.month}-${d.day}';
      days.add(WeekDayActivity(
        date: d,
        dayName: dayNames[d.weekday % 7],
        hasEntry: datesWithEntries.contains(key),
        isToday: i == 0,
      ));
    }

    return days;
  }

  // Ambil ringkasan rak dan catatan bersama untuk menyiapkan tampilan akun.
  /// Memuat data rak buku dan seluruh entri jurnal dari API.
  Future<void> loadData({bool silent = false}) async {
    if (_service.token == null || _service.token!.isEmpty) {
      _isLoading = false;
      _needsLogin = true;
      _books = [];
      _allEntries = [];
      _filteredEntries = [];
      _hasEcoPatch = false;
      _hasUserPlants = false;
      _hasPlannedPlants = false;
      _userPlants = [];
      _ecopatchNames = [];
      _errorMessage = null;
      notifyListeners();
      return;
    }

    if (!silent) {
      _isLoading = true;
      _needsLogin = false;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final booksFuture = _service.fetchBooksSummary(sort: _selectedSort);
      final entriesFuture = _service.fetchEntries(sort: _selectedSort);

      final results = await Future.wait([booksFuture, entriesFuture]);
      final summary = results[0] as JournalBooksResponse;
      _books = summary.books;
      _hasEcoPatch = summary.hasEcoPatch;
      _hasUserPlants = summary.hasUserPlants;
      _hasPlannedPlants = summary.hasPlannedPlants;
      _userPlants = summary.userPlants;
      _ecopatchNames = summary.ecopatchNames;
      _allEntries = results[1] as List<GardenJournalEntry>;

      _applyLocalFilters();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      if (e is ApiException && e.isAuthError) {
        _needsLogin = true;
        _errorMessage = null;
      } else {
        _errorMessage = 'Gagal memuat catatan jurnal: $e';
      }
      notifyListeners();
    }
  }

  /// Mengatur query pencarian nama tanaman.
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyLocalFilters();
    notifyListeners();
  }

  /// Mengatur filter kondisi tanaman.
  void setCondition(String? condition) {
    _selectedCondition = condition;
    _applyLocalFilters();
    notifyListeners();
  }

  /// Mengatur filter EcoPatch.
  void setEcopatch(String? ecopatch) {
    _selectedEcopatch = ecopatch;
    _applyLocalFilters();
    notifyListeners();
  }

  /// Mengatur filter foto (`null`, `'with_photo'`, `'without_photo'`).
  void setPhotoFilter(String? photoFilter) {
    _selectedPhotoFilter = photoFilter;
    _applyLocalFilters();
    notifyListeners();
  }

  /// Mengatur urutan catatan (`newest`, `oldest`, `a_z`, `z_a`).
  void setSort(String sort) {
    _selectedSort = sort;
    _applyLocalFilters();
    notifyListeners();
  }

  /// Reset semua filter ke kondisi awal.
  void resetFilters() {
    _searchQuery = '';
    _selectedCondition = null;
    _selectedEcopatch = null;
    _selectedPhotoFilter = null;
    _selectedSort = 'newest';
    _applyLocalFilters();
    notifyListeners();
  }

  // Pakai pilihan pengguna untuk menyaring dan mengurutkan catatan yang sudah dimuat.
  void _applyLocalFilters() {
    final ecopatchFilter = _selectedEcopatch?.trim().toLowerCase();
    _filteredEntries = _allEntries.where((entry) {
      final matchSearch = _searchQuery.isEmpty ||
          entry.plantName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          entry.title.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchCondition = _selectedCondition == null ||
          _selectedCondition!.isEmpty ||
          entry.plantCondition == _selectedCondition;

      final matchEcopatch = ecopatchFilter == null ||
          ecopatchFilter.isEmpty ||
          entry.ecopatchName.toLowerCase() == ecopatchFilter;

      final hasPhoto = entry.image != null && entry.image!.isNotEmpty;
      final matchPhoto = _selectedPhotoFilter == null ||
          _selectedPhotoFilter!.isEmpty ||
          (_selectedPhotoFilter == 'with_photo' && hasPhoto) ||
          (_selectedPhotoFilter == 'without_photo' && !hasPhoto);

      return matchSearch && matchCondition && matchEcopatch && matchPhoto;
    }).toList();

    _filteredEntries.sort((a, b) {
      switch (_selectedSort) {
        case 'oldest':
          return a.date.compareTo(b.date);
        case 'a_z':
          return a.plantName.toLowerCase().compareTo(b.plantName.toLowerCase());
        case 'z_a':
          return b.plantName.toLowerCase().compareTo(a.plantName.toLowerCase());
        case 'newest':
        default:
          return b.date.compareTo(a.date);
      }
    });
  }

  /// Mengambil semua entri untuk tanaman (dan opsional EcoPatch) tertentu,
  /// terurut tanggal terbaru lebih dulu.
  List<GardenJournalEntry> getEntriesForPlant(
    String plantName, {
    String? ecopatchName,
  }) {
    final targetPlant = plantName.trim().toLowerCase();
    final targetPatch = ecopatchName?.trim().toLowerCase();
    final list = _allEntries.where((e) {
      if (e.plantName.trim().toLowerCase() != targetPlant) return false;
      if (targetPatch != null) {
        return e.ecopatchName.trim().toLowerCase() == targetPatch;
      }
      return true;
    }).toList();
    list.sort((a, b) {
      final cmp = b.date.compareTo(a.date);
      return cmp != 0 ? cmp : b.id.compareTo(a.id);
    });
    return list;
  }

  // Simpan catatan baru lewat layanan jurnal agar bisa muncul di rak.
  /// Membuat entri baru dan memuat ulang data.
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
    final created = await _service.createEntry(
      plantName: plantName,
      date: date,
      title: title,
      notes: notes,
      plantCondition: plantCondition,
      plantHeight: plantHeight,
      ecopatchName: ecopatchName,
      coverPattern: coverPattern,
      coverColor: coverColor,
      image: image,
      imageName: imageName,
    );
    await loadData();
    return created;
  }

  // Muat ulang rak setelah perubahan catatan tersimpan.
  /// Mengubah entri dan memuat ulang data.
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
    final updated = await _service.updateEntry(
      id,
      plantName: plantName,
      date: date,
      title: title,
      notes: notes,
      plantCondition: plantCondition,
      plantHeight: plantHeight,
      ecopatchName: ecopatchName,
      coverPattern: coverPattern,
      coverColor: coverColor,
      image: image,
      imageName: imageName,
    );
    await loadData();
    return updated;
  }

  // Muat ulang jurnal setelah foto baru tersimpan agar tampil di catatan.
  /// Upload foto cepat untuk satu catatan.
  Future<GardenJournalEntry> quickUploadPhoto(
    int id,
    Uint8List imageBytes,
    String filename,
  ) async {
    final updated = await _service.quickUploadPhoto(id, imageBytes, filename);
    await loadData();
    return updated;
  }

  // Setelah server menghapus catatan, muat ulang data untuk memperbarui rak.
  /// Menghapus satu entri dan memuat ulang data.
  Future<void> deleteEntry(int id) async {
    await _service.deleteEntry(id);
    await loadData();
  }
}
