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

  // Filter state
  String _searchQuery = '';
  String? _selectedCondition;
  String _selectedSort = 'newest';

  bool get isLoading => _isLoading;
  bool get needsLogin => _needsLogin;
  String? get errorMessage => _errorMessage;
  List<GardenJournalBook> get books => _books;
  List<GardenJournalEntry> get allEntries => _allEntries;
  List<GardenJournalEntry> get filteredEntries => _filteredEntries;

  /// Daftar buku tersaring (pencarian & kondisi) dan terurut sesuai [selectedSort].
  List<GardenJournalBook> get filteredBooks {
    final query = _searchQuery.trim().toLowerCase();
    final list = _books.where((b) {
      final matchesSearch = query.isEmpty ||
          b.plantName.toLowerCase().contains(query) ||
          b.ecopatchName.toLowerCase().contains(query);
      final matchesCond = _selectedCondition == null ||
          _selectedCondition!.isEmpty ||
          b.latestCondition == _selectedCondition;
      return matchesSearch && matchesCond;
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

  String get searchQuery => _searchQuery;
  String? get selectedCondition => _selectedCondition;
  String get selectedSort => _selectedSort;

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

  /// Memuat data rak buku dan seluruh entri jurnal dari API.
  Future<void> loadData() async {
    if (_service.token == null || _service.token!.isEmpty) {
      _isLoading = false;
      _needsLogin = true;
      _books = [];
      _allEntries = [];
      _filteredEntries = [];
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _needsLogin = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final booksFuture = _service.fetchBooks(sort: _selectedSort);
      final entriesFuture = _service.fetchEntries(sort: _selectedSort);

      final results = await Future.wait([booksFuture, entriesFuture]);
      _books = results[0] as List<GardenJournalBook>;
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
    _selectedSort = 'newest';
    _applyLocalFilters();
    notifyListeners();
  }

  void _applyLocalFilters() {
    _filteredEntries = _allEntries.where((entry) {
      final matchSearch = _searchQuery.isEmpty ||
          entry.plantName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          entry.title.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchCondition = _selectedCondition == null ||
          _selectedCondition!.isEmpty ||
          entry.plantCondition == _selectedCondition;

      return matchSearch && matchCondition;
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

  /// Mengambil semua entri untuk tanaman tertentu, terurut tanggal terbaru lebih dulu.
  List<GardenJournalEntry> getEntriesForPlant(String plantName) {
    final list = _allEntries
        .where((e) => e.plantName.toLowerCase() == plantName.toLowerCase())
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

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

  /// Menghapus satu entri dan memuat ulang data.
  Future<void> deleteEntry(int id) async {
    await _service.deleteEntry(id);
    await loadData();
  }
}
