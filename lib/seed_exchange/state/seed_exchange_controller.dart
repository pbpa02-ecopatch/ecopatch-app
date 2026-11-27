import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';

/// State layar list Seed Exchange: filter, halaman, dan status pemuatan.
class SeedExchangeController extends ChangeNotifier {
  SeedExchangeController({
    SeedExchangeService? service,
    SeedExchangeFilter filter = const SeedExchangeFilter(),
  })  : _service = service ?? SeedExchangeService(),
        _filter = filter;

  final SeedExchangeService _service;

  SeedExchangeFilter _filter;
  List<SeedExchange> _listings = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasNext = false;
  int _total = 0;
  int _generation = 0;
  bool _disposed = false;

  SeedExchangeFilter get filter => _filter;
  SeedExchangeService get service => _service;
  List<SeedExchange> get listings => _listings;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  bool get hasNext => _hasNext;
  int get total => _total;

  /// Memuat halaman pertama. [refresh] mempertahankan list lama selama request
  /// berjalan agar pull-to-refresh tidak mengosongkan layar.
  Future<void> load({bool refresh = false}) async {
    final generation = ++_generation;
    _page = 1;
    _error = null;
    _isLoadingMore = false;

    final keepList = refresh && _listings.isNotEmpty;
    if (!keepList) {
      _listings = const [];
      _isLoading = true;
    }
    _notify();

    try {
      final result = await _service.fetchListings(filter: _filter);
      if (generation != _generation || _disposed) return;
      _listings = result.results;
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _error = _messageFor(error);
      if (!keepList) {
        _hasNext = false;
        _total = 0;
      }
    } finally {
      if (generation == _generation && !_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasNext) return;

    final generation = _generation;
    _isLoadingMore = true;
    _error = null;
    _notify();

    try {
      final result = await _service.fetchListings(
        filter: _filter,
        page: _page + 1,
      );
      if (generation != _generation || _disposed) return;
      _page += 1;
      _listings = [..._listings, ...result.results];
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _error = _messageFor(error);
    } finally {
      if (generation == _generation && !_disposed) {
        _isLoadingMore = false;
        _notify();
      }
    }
  }

  Future<void> retry() => load(refresh: _listings.isNotEmpty);

  Future<void> setSearch(String value) => updateFilter(
        value.trim().isEmpty
            ? _filter.copyWith(clearSearch: true)
            : _filter.copyWith(search: value.trim()),
      );

  Future<void> setItemType(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearItemType: true)
            : _filter.copyWith(itemType: value),
      );

  Future<void> setCity(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearCity: true)
            : _filter.copyWith(city: value),
      );

  Future<void> setTransactionType(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearTransactionType: true)
            : _filter.copyWith(transactionType: value),
      );

  Future<void> setStatus(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearStatus: true)
            : _filter.copyWith(status: value),
      );

  Future<void> resetFilters() => updateFilter(const SeedExchangeFilter());

  Future<void> updateFilter(SeedExchangeFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    await load();
  }

  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    return 'Tidak bisa memuat listing. Periksa koneksi lalu coba lagi.';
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
