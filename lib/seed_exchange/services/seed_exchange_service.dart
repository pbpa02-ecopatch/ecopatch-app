import 'dart:typed_data';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';

/// Pemanggil endpoint Seed Exchange di `/api/seeds/`.
class SeedExchangeService {
  SeedExchangeService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static const String _path = '/seeds/';

  /// Listing yang dibooking lewat aplikasi ini selama sesi berjalan.
  ///
  /// Serializer web belum mengirim `is_requester`, jadi peta ini menjaga tombol
  /// "Batalkan booking saya" dan tab Booking Saya tetap terisi setelah
  /// pengguna memesan.
  final Map<int, SeedExchange> _bookedListings = <int, SeedExchange>{};

  /// Apakah listing [id] ada dalam catatan booking sesi ini.
  bool hasBooked(int id) => _bookedListings.containsKey(id);

  /// Snapshot listing yang sedang dibooking pengguna, terbaru lebih dulu.
  List<SeedExchange> get bookedListings =>
      _bookedListings.values.toList(growable: false).reversed.toList();

  /// Simpan snapshot listing setelah booking atau saat detail dimuat ulang.
  void rememberBooking(SeedExchange listing) {
    _bookedListings[listing.id] = listing;
  }

  /// Buang snapshot saat booking dibatalkan atau listing dibuka kembali.
  void forgetBooking(int id) {
    _bookedListings.remove(id);
  }

  /// Kosongkan semua snapshot booking, misalnya saat akun berganti atau logout.
  ///
  /// Snapshot hanya berlaku untuk sesi akun yang sedang aktif, jadi jangan
  /// dibawa ke akun berikutnya di perangkat yang sama.
  void clearBookings() {
    _bookedListings.clear();
  }

  /// Token pemilik akun. Null berarti hanya bisa membaca listing publik.
  String? get token => _client.token;
  set token(String? value) => _client.token = value;

  /// Ambil satu halaman listing sesuai [filter]; [page] dimulai dari 1.
  Future<SeedExchangePageResult> fetchListings({
    SeedExchangeFilter filter = const SeedExchangeFilter(),
    int page = 1,
  }) async {
    final json = await _client.getJson(
      _path,
      query: filter.toQuery(page: page),
    );
    return SeedExchangePageResult.fromJson(json);
  }

  /// Ambil satu listing berdasarkan [id].
  Future<SeedExchange> fetchListing(int id) async {
    final json = await _client.getJson('$_path$id/');
    return SeedExchange.fromJson(json);
  }

  /// Buat listing baru; foto dikirim sebagai multipart bila [image] ada.
  Future<SeedExchange> createListing({
    required String title,
    required String itemType,
    required String city,
    required String transactionType,
    String plantName = '',
    String description = '',
    Uint8List? image,
    String? imageName,
  }) async {
    final json = await _client.sendMultipart(
      _path,
      fields: _fields(
        title: title,
        itemType: itemType,
        city: city,
        transactionType: transactionType,
        plantName: plantName,
        description: description,
      ),
      image: image,
      imageName: imageName,
    );
    return SeedExchange.fromJson(json);
  }

  /// Ubah listing [id] dengan PATCH; [image] diisi hanya bila foto diganti.
  Future<SeedExchange> updateListing(
    int id, {
    required String title,
    required String itemType,
    required String city,
    required String transactionType,
    String plantName = '',
    String description = '',
    Uint8List? image,
    String? imageName,
  }) async {
    final json = await _client.sendMultipart(
      '$_path$id/',
      method: 'PATCH',
      fields: _fields(
        title: title,
        itemType: itemType,
        city: city,
        transactionType: transactionType,
        plantName: plantName,
        description: description,
      ),
      image: image,
      imageName: imageName,
    );
    return SeedExchange.fromJson(json);
  }

  /// Hapus listing [id]; hanya pemilik yang diizinkan server.
  Future<void> deleteListing(int id) => _client.delete('$_path$id/');

  /// Booking oleh pengguna lain: `available` menjadi menunggu konfirmasi.
  Future<SeedExchange> book(int id) async {
    final listing = await _action(id, 'book');
    rememberBooking(listing);
    return listing;
  }

  /// Pemilik menerima booking: menunggu konfirmasi menjadi `reserved`.
  Future<SeedExchange> accept(int id) => _action(id, 'accept');

  /// Pemilik menandai listing selesai.
  Future<SeedExchange> complete(int id) => _action(id, 'complete');

  /// Pemilik menolak booking atau membuka listing kembali.
  Future<SeedExchange> reopen(int id) async {
    final listing = await _action(id, 'reopen');
    forgetBooking(id);
    return listing;
  }

  /// Pemesan membatalkan booking selama masih menunggu konfirmasi.
  Future<SeedExchange> cancel(int id) async {
    final listing = await _action(id, 'cancel');
    forgetBooking(id);
    return listing;
  }

  /// POST ke aksi status (`book`, `accept`, `complete`, `reopen`, `cancel`).
  Future<SeedExchange> _action(int id, String action) async {
    final json = await _client.postJson('$_path$id/$action/', const {});
    return SeedExchange.fromJson(json);
  }

  /// Field teks untuk create dan update, bernama sesuai API.
  Map<String, String> _fields({
    required String title,
    required String itemType,
    required String city,
    required String transactionType,
    required String plantName,
    required String description,
  }) =>
      {
        'title': title,
        'item_type': itemType,
        'plant_name': plantName,
        'city': city,
        'transaction_type': transactionType,
        'description': description,
      };
}
