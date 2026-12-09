// Ringkasan isi file:
// - Baca ringkasan buku dan identitas tanaman dari API.
// - Bawa data sampul dan jumlah catatan ke rak.
// - Bawa daftar tanaman dan status EcoPatch untuk alur mulai menulis.

/// Model representasi satu buku jurnal per tanaman dari `GET /journal/api/books/`.
class GardenJournalBook {
  final String plantName;
  final int totalEntries;
  final String latestCondition;
  final String latestConditionDisplay;
  final String? latestDate;
  final double? latestHeight;
  final String ecopatchName;
  final String coverPattern;
  final String coverColor;
  final String? imageUrl;

  const GardenJournalBook({
    required this.plantName,
    required this.totalEntries,
    required this.latestCondition,
    required this.latestConditionDisplay,
    this.latestDate,
    this.latestHeight,
    required this.ecopatchName,
    required this.coverPattern,
    required this.coverColor,
    this.imageUrl,
  });

  factory GardenJournalBook.fromJson(Map<String, dynamic> json) {
    return GardenJournalBook(
      plantName: json['plant_name'] as String? ?? '',
      totalEntries: json['total_entries'] as int? ?? 0,
      latestCondition: json['latest_condition'] as String? ?? 'healthy',
      latestConditionDisplay: json['latest_condition_display'] as String? ?? 'Healthy',
      latestDate: json['latest_date'] as String?,
      latestHeight: json['latest_height'] != null
          ? (json['latest_height'] as num).toDouble()
          : null,
      ecopatchName: json['ecopatch_name'] as String? ?? '',
      coverPattern: json['cover_pattern'] as String? ?? 'flowers',
      coverColor: json['cover_color'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plant_name': plantName,
      'total_entries': totalEntries,
      'latest_condition': latestCondition,
      'latest_condition_display': latestConditionDisplay,
      'latest_date': latestDate,
      'latest_height': latestHeight,
      'ecopatch_name': ecopatchName,
      'cover_pattern': coverPattern,
      'cover_color': coverColor,
      'image_url': imageUrl,
    };
  }
}

/// Tanaman terdaftar di My EcoPatch milik user untuk integrasi Garden Journal.
class UserPatchPlant {
  final String plantName;
  final int? ecopatchId;
  final String ecopatchName;
  final String status;

  const UserPatchPlant({
    required this.plantName,
    this.ecopatchId,
    required this.ecopatchName,
    required this.status,
  });

  factory UserPatchPlant.fromJson(Map<String, dynamic> json) {
    return UserPatchPlant(
      plantName: json['plant_name'] as String? ?? '',
      ecopatchId: json['ecopatch_id'] as int?,
      ecopatchName: json['ecopatch_name'] as String? ?? '',
      status: json['status'] as String? ?? 'planned',
    );
  }
}

// Data rak dan kesiapan menulis tersedia dalam hasil ringkasan yang sama.
/// Respons lengkap dari `GET /api/journals/books/`.
class JournalBooksResponse {
  final List<GardenJournalBook> books;
  final bool hasEcoPatch;
  final bool hasUserPlants;
  final bool hasPlannedPlants;
  final List<UserPatchPlant> userPlants;
  final List<String> ecopatchNames;

  const JournalBooksResponse({
    required this.books,
    required this.hasEcoPatch,
    required this.hasUserPlants,
    required this.hasPlannedPlants,
    required this.userPlants,
    this.ecopatchNames = const [],
  });
}
