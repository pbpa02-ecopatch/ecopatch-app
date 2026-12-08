/// Bagian list Seed Exchange, mengikuti tiga tab di web.
enum SeedExchangeTab {
  mine('Listing Saya', 'bibit, stek & biji'),
  bookings('Booking Saya', 'status tukarmu'),
  browse('Jelajahi', 'kebun tetangga');

  const SeedExchangeTab(this.label, this.subtitle);

  final String label;
  final String subtitle;
}

/// Satu listing Seed Exchange dari `/api/seeds/`.
class SeedExchange {
  const SeedExchange({
    required this.id,
    required this.title,
    required this.itemType,
    required this.itemTypeDisplay,
    required this.plantName,
    required this.city,
    required this.transactionType,
    required this.transactionTypeDisplay,
    required this.status,
    required this.statusDisplay,
    required this.description,
    required this.owner,
    required this.ownerContact,
    required this.isOwner,
    this.isRequester = false,
    this.image,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String itemType;
  final String itemTypeDisplay;
  final String plantName;
  final String city;
  final String transactionType;
  final String transactionTypeDisplay;
  final String status;
  final String statusDisplay;
  final String description;
  final String? image;
  final String owner;

  /// Kontak pemilik; kosong untuk guest.
  final String ownerContact;
  final bool isOwner;

  /// Pemesan listing ini. API belum mengirim `is_requester`, jadi nilainya
  /// hanya terisi bila serializer web menambahkannya nanti.
  final bool isRequester;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAvailable => status == 'available';
  bool get isRequested => status == 'requested';
  bool get isReserved => status == 'reserved';
  bool get isCompleted => status == 'completed';

  /// Listing sendiri tidak bisa dipesan.
  bool get canBook => isAvailable && !isOwner;

  /// Pemesan masih boleh membatalkan selama menunggu konfirmasi.
  bool get canCancelBooking => isRequester && isRequested;

  factory SeedExchange.fromJson(Map<String, dynamic> json) {
    return SeedExchange(
      // `id` yang hilang atau bertipe lain jangan sampai menjatuhkan seluruh
      // halaman; pakai 0 sebagai penanda data rusak.
      id: json['id'] is int ? json['id'] as int : 0,
      title: json['title'] as String? ?? '',
      itemType: json['item_type'] as String? ?? '',
      itemTypeDisplay: json['item_type_display'] as String? ?? '',
      plantName: json['plant_name'] as String? ?? '',
      city: json['city'] as String? ?? '',
      transactionType: json['transaction_type'] as String? ?? '',
      transactionTypeDisplay: json['transaction_type_display'] as String? ?? '',
      status: json['status'] as String? ?? 'available',
      statusDisplay: json['status_display'] as String? ?? '',
      description: json['description'] as String? ?? '',
      image: _imageUrl(json['image']),
      owner: json['owner'] as String? ?? '',
      ownerContact: json['owner_contact'] as String? ?? '',
      isOwner: json['is_owner'] as bool? ?? false,
      isRequester: json['is_requester'] as bool? ?? false,
      createdAt: _date(json['created_at']),
      updatedAt: _date(json['updated_at']),
    );
  }

  /// Field yang boleh dikirim saat membuat atau mengubah listing.
  ///
  /// `image` dikirim terpisah sebagai multipart, sedangkan status dan kontak
  /// diisi server.
  Map<String, dynamic> toJson() => {
        'title': title,
        'item_type': itemType,
        'plant_name': plantName,
        'city': city,
        'transaction_type': transactionType,
        'description': description,
      };

  static String? _imageUrl(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return value;
  }

  static DateTime? _date(dynamic value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }
}

/// Hasil satu halaman list dari DRF (`count`, `next`, `previous`, `results`).
class SeedExchangePageResult {
  const SeedExchangePageResult({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<SeedExchange> results;

  bool get hasNext => next != null;

  factory SeedExchangePageResult.fromJson(Map<String, dynamic> json) {
    final items = json['results'] as List<dynamic>? ?? const [];
    final results = items
        .map((item) => SeedExchange.fromJson(item as Map<String, dynamic>))
        .toList();

    return SeedExchangePageResult(
      count: json['count'] as int? ?? results.length,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: results,
    );
  }
}

/// Query filter untuk `GET /api/seeds/`.
class SeedExchangeFilter {
  const SeedExchangeFilter({
    this.itemType,
    this.plant,
    this.city,
    this.transactionType,
    this.status,
    this.search,
    this.mine = false,
  });

  final String? itemType;
  final String? plant;
  final String? city;
  final String? transactionType;
  final String? status;
  final String? search;
  final bool mine;

  bool get hasActiveFilters =>
      _filled(itemType) ||
      _filled(plant) ||
      _filled(city) ||
      _filled(transactionType) ||
      _filled(status) ||
      _filled(search);

  SeedExchangeFilter copyWith({
    String? itemType,
    String? plant,
    String? city,
    String? transactionType,
    String? status,
    String? search,
    bool? mine,
    bool clearItemType = false,
    bool clearPlant = false,
    bool clearCity = false,
    bool clearTransactionType = false,
    bool clearStatus = false,
    bool clearSearch = false,
  }) {
    return SeedExchangeFilter(
      itemType: clearItemType ? null : itemType ?? this.itemType,
      plant: clearPlant ? null : plant ?? this.plant,
      city: clearCity ? null : city ?? this.city,
      transactionType:
          clearTransactionType ? null : transactionType ?? this.transactionType,
      status: clearStatus ? null : status ?? this.status,
      search: clearSearch ? null : search ?? this.search,
      mine: mine ?? this.mine,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SeedExchangeFilter &&
      other.itemType == itemType &&
      other.plant == plant &&
      other.city == city &&
      other.transactionType == transactionType &&
      other.status == status &&
      other.search == search &&
      other.mine == mine;

  @override
  int get hashCode => Object.hash(
        itemType,
        plant,
        city,
        transactionType,
        status,
        search,
        mine,
      );

  Map<String, String> toQuery({int page = 1}) => {
        if (_filled(itemType)) 'item_type': itemType!,
        if (_filled(plant)) 'plant': plant!,
        if (_filled(city)) 'city': city!,
        if (_filled(transactionType)) 'transaction_type': transactionType!,
        if (_filled(status)) 'status': status!,
        if (_filled(search)) 'search': search!,
        if (mine) 'mine': 'true',
        if (page > 1) 'page': '$page',
      };

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;

  /// Cocokkan listing dengan filter tanpa memanggil API.
  ///
  /// Dipakai tab Booking Saya, yang datanya disimpan lokal selama sesi.
  bool matches(SeedExchange listing) {
    if (_filled(itemType) && listing.itemType != itemType) return false;
    if (_filled(plant) &&
        !listing.plantName.toLowerCase().contains(plant!.toLowerCase())) {
      return false;
    }
    if (_filled(city) && listing.city != city) return false;
    if (_filled(transactionType) &&
        listing.transactionType != transactionType) {
      return false;
    }
    if (_filled(status) && listing.status != status) return false;
    if (_filled(search)) {
      final query = search!.trim().toLowerCase();
      final haystack =
          '${listing.title} ${listing.plantName} ${listing.description}'
              .toLowerCase();
      if (!haystack.contains(query)) return false;
    }
    return true;
  }
}
