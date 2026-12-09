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

  // --- State yang dibaca layar ---
  SeedExchangeFilter _filter;
  SeedExchangeTab _tab = SeedExchangeTab.browse;
  final Map<SeedExchangeTab, int> _tabTotals = <SeedExchangeTab, int>{};
  List<SeedExchange> _listings = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  bool _hasNext = false;
  int _total = 0;

  // --- Penjaga balapan ---
  /// Naik tiap [load]; respons dari request lama diabaikan bila nomornya
  /// sudah tidak sama, jadi hasil basi tidak menimpa hasil terbaru.
  int _generation = 0;

  /// True setelah [dispose], supaya request yang terlambat tidak memanggil
  /// notifyListeners pada controller yang sudah dibuang.
  bool _disposed = false;

  // Getter di bawah dibaca layar; semua perubahan lewat method controller
  // supaya listener selalu diberi tahu.
  SeedExchangeFilter get filter => _filter;
  SeedExchangeTab get tab => _tab;
  SeedExchangeService get service => _service;
  List<SeedExchange> get listings => _listings;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  bool get hasNext => _hasNext;
  int get total => _total;

  /// Total terakhir yang diketahui untuk tiap tab, untuk badge angka.
  int? totalFor(SeedExchangeTab tab) => _tabTotals[tab];

  /// Jumlah booking yang tersimpan selama sesi berjalan.
  int get bookedCount => _service.bookedListings.length;

  /// Pindah tab. [force] memuat ulang walau tab-nya sama, misalnya setelah
  /// membuat listing baru supaya Listing Saya langsung terisi.
  Future<void> setTab(SeedExchangeTab tab, {bool force = false}) async {
    if (tab == _tab && !force) return;
    _tab = tab;
    await load();
  }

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

    if (_tab == SeedExchangeTab.bookings) {
      final items = _service.bookedListings
          .where(_filter.matches)
          .toList(growable: false);
      if (generation != _generation || _disposed) return;
      _listings = items;
      _hasNext = false;
      _total = items.length;
      _tabTotals[SeedExchangeTab.bookings] = items.length;
      _isLoading = false;
      _notify();
      return;
    }

    try {
      var page = 1;
      var result = await _service.fetchListings(filter: _filterForTab());
      var visible = _visibleInTab(result.results);
      // Lewati halaman yang seluruhnya tersaring supaya layar tidak kosong
      // padahal masih ada listing lain di halaman berikutnya.
      while (_tab == SeedExchangeTab.browse &&
          visible.isEmpty &&
          result.hasNext &&
          page < _maxAutoPages) {
        page += 1;
        result = await _service.fetchListings(
          filter: _filterForTab(),
          page: page,
        );
        if (generation != _generation || _disposed) return;
        visible = _visibleInTab(result.results);
      }
      if (generation != _generation || _disposed) return;
      _page = page;
      _listings = visible;
      _hasNext = result.hasNext;
      _total = _tab == SeedExchangeTab.browse ? visible.length : result.count;
      _tabTotals[_tab] = _total;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      // Guest di web tetap melihat tab Listing Saya kosong, bukan galat.
      if (_tab == SeedExchangeTab.mine && _service.token == null) {
        _listings = const [];
        _hasNext = false;
        _total = 0;
        _tabTotals[SeedExchangeTab.mine] = 0;
      } else {
        _error = _messageFor(error);
        if (!keepList) {
          _hasNext = false;
          _total = 0;
        }
      }
    } finally {
      if (generation == _generation && !_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  /// Memuat halaman berikutnya dan menambahkannya ke list. Tidak berlaku untuk
  /// tab Booking Saya karena datanya lokal dan tidak berhalaman.
  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasNext) return;
    if (_tab == SeedExchangeTab.bookings) return;

    final generation = _generation;
    _isLoadingMore = true;
    _error = null;
    _notify();

    try {
      var page = _page + 1;
      var result = await _service.fetchListings(
        filter: _filterForTab(),
        page: page,
      );
      var visible = _visibleInTab(result.results);
      while (_tab == SeedExchangeTab.browse &&
          visible.isEmpty &&
          result.hasNext &&
          page < _maxAutoPages) {
        page += 1;
        result = await _service.fetchListings(
          filter: _filterForTab(),
          page: page,
        );
        if (generation != _generation || _disposed) return;
        visible = _visibleInTab(result.results);
      }
      if (generation != _generation || _disposed) return;
      _page = page;
      // Halaman berikutnya bisa tumpang tindih (mis. ada listing baru masuk
      // saat memuat), jadi saring id yang sudah tampil agar kartu tidak ganda.
      final seenIds = _listings.map((listing) => listing.id).toSet();
      final fresh = visible
          .where((listing) => seenIds.add(listing.id))
          .toList(growable: false);
      _listings = [..._listings, ...fresh];
      _hasNext = result.hasNext;
      _total = _tab == SeedExchangeTab.browse ? _listings.length : result.count;
      _tabTotals[_tab] = _total;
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

  /// Filter aktif ditambah penanda `mine` bila sedang di tab Listing Saya.
  SeedExchangeFilter _filterForTab() => _filter.copyWith(
        mine: _tab == SeedExchangeTab.mine,
      );

  /// Batas halaman yang dilewati otomatis saat semua hasilnya tersaring.
  static const int _maxAutoPages = 20;

  /// Web tidak menampilkan listing sendiri maupun yang sudah tidak available
  /// di tab Jelajahi, jadi saring juga di sisi aplikasi.
  List<SeedExchange> _visibleInTab(List<SeedExchange> items) {
    if (_tab != SeedExchangeTab.browse) return items;
    return items
        .where((listing) => listing.isAvailable && !listing.isOwner)
        .toList(growable: false);
  }

  /// Coba lagi setelah galat; list lama dipertahankan bila ada.
  Future<void> retry() => load(refresh: _listings.isNotEmpty);

  /// Setel kata kunci pencarian; teks kosong menghapusnya.
  Future<void> setSearch(String value) => updateFilter(
        value.trim().isEmpty
            ? _filter.copyWith(clearSearch: true)
            : _filter.copyWith(search: value.trim()),
      );

  /// Setel filter jenis listing; null berarti semua jenis.
  Future<void> setItemType(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearItemType: true)
            : _filter.copyWith(itemType: value),
      );

  /// Setel filter kota; null berarti semua kota.
  Future<void> setCity(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearCity: true)
            : _filter.copyWith(city: value),
      );

  /// Setel filter transaksi; null berarti semua transaksi.
  Future<void> setTransactionType(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearTransactionType: true)
            : _filter.copyWith(transactionType: value),
      );

  /// Setel filter status; null berarti semua status.
  Future<void> setStatus(String? value) => updateFilter(
        value == null
            ? _filter.copyWith(clearStatus: true)
            : _filter.copyWith(status: value),
      );

  /// Hapus semua filter dan pencarian.
  Future<void> resetFilters() => updateFilter(const SeedExchangeFilter());

  /// Ganti filter dan muat ulang; tidak melakukan apa-apa bila filternya sama.
  Future<void> updateFilter(SeedExchangeFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    await load();
  }

  /// Pesan galat untuk pengguna; galat non-API dianggap masalah koneksi.
  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    return 'Tidak bisa memuat listing. Periksa koneksi lalu coba lagi.';
  }

  /// notifyListeners yang aman setelah controller dibuang.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
