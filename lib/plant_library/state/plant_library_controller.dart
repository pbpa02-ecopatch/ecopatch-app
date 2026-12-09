import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';

enum PlantLibraryTab {
  catalog('Semua Tanaman'),
  recommendations('Rekomendasi');

  const PlantLibraryTab(this.label);

  final String label;
}

/// State layar Plant Library: pencarian, filter, pagination, dan rekomendasi.
class PlantLibraryController extends ChangeNotifier {
  PlantLibraryController({
    PlantService? service,
    PlantFilter filter = const PlantFilter(),
  })  : _service = service ?? PlantService(),
        _filter = filter;

  final PlantService _service;

  PlantLibraryTab _tab = PlantLibraryTab.catalog;
  PlantFilter _filter;
  List<Plant> _plants = const [];
  List<Plant> _recommendations = const [];
  List<EcoPatchSummary> _patches = const [];
  int? _selectedPatchId;

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  bool _isLoadingRecommendations = false;
  String? _error;
  bool _isLoadMoreError = false;
  String? _patchError;
  String? _recommendationError;
  bool _recommendationAuthExpired = false;
  int _page = 1;
  bool _hasNext = false;
  int _total = 0;

  int _catalogGeneration = 0;
  int _recGeneration = 0;
  bool _disposed = false;

  PlantService get service => _service;
  PlantLibraryTab get tab => _tab;
  PlantFilter get filter => _filter;
  List<Plant> get plants => _plants;
  List<Plant> get recommendations => _recommendations;
  List<EcoPatchSummary> get patches => _patches;
  int? get selectedPatchId => _selectedPatchId;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isLoadingRecommendations => _isLoadingRecommendations;
  String? get error => _error;
  bool get isLoadMoreError => _isLoadMoreError;
  String? get patchError => _patchError;
  String? get recommendationError => _recommendationError;
  bool get recommendationAuthExpired => _recommendationAuthExpired;
  bool get hasNext => _hasNext;
  int get total => _total;

  Future<void> setTab(PlantLibraryTab tab) async {
    if (_tab == tab) return;
    _tab = tab;
    _notify();
    if (tab == PlantLibraryTab.recommendations) {
      await loadRecommendations();
    } else if (_plants.isEmpty && !_isLoading) {
      await load();
    }
  }

  /// Memuat halaman pertama katalog tanaman.
  Future<void> load({bool refresh = false}) async {
    final generation = ++_catalogGeneration;
    _error = null;
    _isLoadMoreError = false;
    _isLoadingMore = false;

    final keepList = refresh && _plants.isNotEmpty;
    _isRefreshing = keepList;
    if (!keepList) {
      _plants = const [];
      _isLoading = true;
    }
    _notify();

    try {
      final result = await _service.fetchPlants(filter: _filter, page: 1);
      if (generation != _catalogGeneration || _disposed) return;
      _page = 1;
      _plants = result.results;
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (err) {
      if (generation != _catalogGeneration || _disposed) return;
      _error = _messageFor(err);
      if (!keepList) {
        _hasNext = false;
        _total = 0;
      }
    } finally {
      if (generation == _catalogGeneration && !_disposed) {
        _isLoading = false;
        _isRefreshing = false;
        _notify();
      }
    }
  }

  Future<void> refreshAfterMutation() async {
    await Future.wait([
      load(refresh: true),
      if (_tab == PlantLibraryTab.recommendations) loadRecommendations(),
    ]);
  }

  Future<void> loadMore() async {
    if (_isLoading || _isRefreshing || _isLoadingMore || !_hasNext) return;
    final generation = _catalogGeneration;
    _isLoadingMore = true;
    _error = null;
    _isLoadMoreError = false;
    _notify();

    try {
      final nextPage = _page + 1;
      final result =
          await _service.fetchPlants(filter: _filter, page: nextPage);
      if (generation != _catalogGeneration || _disposed) return;
      _page = nextPage;
      _plants = [..._plants, ...result.results];
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (err) {
      if (generation != _catalogGeneration || _disposed) return;
      _error = _messageFor(err);
      _isLoadMoreError = true;
    } finally {
      if (generation == _catalogGeneration && !_disposed) {
        _isLoadingMore = false;
        _notify();
      }
    }
  }

  Future<void> setSearch(String search) async {
    if (_filter.search == search) return;
    _filter = _filter.copyWith(search: search);
    await load();
  }

  Future<void> setFilter(PlantFilter filter) async {
    _filter = filter;
    await load();
  }

  Future<void> toggleSunlight(String value) async {
    final next = _filter.sunlight == value ? '' : value;
    await setFilter(_filter.copyWith(sunlight: next));
  }

  Future<void> toggleDifficulty(String value) async {
    final next = _filter.difficulty == value ? '' : value;
    await setFilter(_filter.copyWith(difficulty: next));
  }

  Future<void> toggleIndoorOutdoor(String value) async {
    final next = _filter.indoorOutdoor == value ? '' : value;
    await setFilter(_filter.copyWith(indoorOutdoor: next));
  }

  Future<void> resetFilters() async {
    if (_filter.isEmpty) return;
    _filter = const PlantFilter();
    await load();
  }

  /// Memuat daftar EcoPatch user dan rekomendasi tanaman untuk patch terpilih.
  Future<void> loadRecommendations({int? patchId}) async {
    final generation = ++_recGeneration;
    final token = _service.token;
    _patchError = null;
    _recommendationError = null;
    _recommendationAuthExpired = false;
    _recommendations = const [];
    _isLoadingRecommendations = token != null && token.isNotEmpty;
    if (!_isLoadingRecommendations) {
      _patches = const [];
      _selectedPatchId = null;
      _notify();
      return;
    }
    _notify();

    bool isCurrent() =>
        !_disposed && generation == _recGeneration && token == _service.token;
    var loadingPatches = true;
    try {
      final patches = await _service.fetchUserPatches();
      if (!isCurrent()) return;
      _patches = patches;
      final requestedId = patchId ?? _selectedPatchId;
      final targetId = patches.any((p) => p.id == requestedId)
          ? requestedId
          : patches.firstOrNull?.id;
      _selectedPatchId = targetId;
      if (targetId == null) return;

      loadingPatches = false;
      final recs = await _service.fetchRecommendations(targetId);
      if (!isCurrent()) return;
      _recommendations = recs;
    } catch (error) {
      if (!isCurrent()) return;
      _recommendationAuthExpired =
          error is ApiException && error.statusCode == 401;
      final message = _recommendationAuthExpired
          ? 'Sesi kamu sudah berakhir. Silakan masuk ulang untuk melihat rekomendasi EcoPatch.'
          : _messageFor(error);
      if (loadingPatches) {
        _patchError = message;
      } else {
        _recommendationError = message;
      }
    } finally {
      if (isCurrent()) {
        _isLoadingRecommendations = false;
        _notify();
      }
    }
  }

  Future<void> selectPatch(int patchId) async {
    if (_selectedPatchId == patchId && _recommendations.isNotEmpty) return;
    await loadRecommendations(patchId: patchId);
  }

  /// Dipanggil saat akun login / logout berubah.
  Future<void> onAuthChanged() async {
    ++_recGeneration;
    _patches = const [];
    _selectedPatchId = null;
    _recommendations = const [];
    _patchError = null;
    _recommendationError = null;
    _recommendationAuthExpired = false;
    _isLoadingRecommendations = false;
    if (_tab == PlantLibraryTab.recommendations) {
      await loadRecommendations();
    } else {
      _notify();
    }
  }

  Future<void> deletePlant(int id) async {
    await _service.deletePlant(id);
    removeUnavailablePlant(id);
  }

  void removeUnavailablePlant(int id) {
    if (_total > 0 && _plants.any((plant) => plant.id == id)) _total -= 1;
    _plants = _plants.where((p) => p.id != id).toList(growable: false);
    _recommendations =
        _recommendations.where((p) => p.id != id).toList(growable: false);
    _notify();
  }

  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    return 'Tidak bisa terhubung ke server. Periksa koneksimu lalu coba lagi.';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
