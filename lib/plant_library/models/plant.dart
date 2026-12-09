import 'package:ecopatch_app/plant_library/models/plant_options.dart';

/// Model satu tanaman dari `/api/plants/`.
class Plant {
  const Plant({
    required this.id,
    required this.name,
    this.scientificName = '',
    required this.category,
    this.categoryDisplay = '',
    required this.sunlight,
    this.sunlightDisplay = '',
    required this.difficulty,
    this.difficultyDisplay = '',
    required this.indoorOutdoor,
    this.indoorOutdoorDisplay = '',
    required this.spaceRequirement,
    this.spaceRequirementDisplay = '',
    this.watering = 'moderate',
    this.wateringDisplay = '',
    this.wateringIntervalDays,
    this.description = '',
    this.imageUrl,
    this.recommendationReason = '',
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String scientificName;
  final String category;
  final String categoryDisplay;
  final String sunlight;
  final String sunlightDisplay;
  final String difficulty;
  final String difficultyDisplay;
  final String indoorOutdoor;
  final String indoorOutdoorDisplay;
  final String spaceRequirement;
  final String spaceRequirementDisplay;
  final String watering;
  final String wateringDisplay;
  final int? wateringIntervalDays;
  final String description;
  final String? imageUrl;

  /// Alasan rekomendasi bila berasal dari `/api/plants/recommendations/`.
  final String recommendationReason;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get categoryLabel => categoryDisplay.isNotEmpty
      ? categoryDisplay
      : PlantOptions.labelOf(PlantOptions.categories, category);

  String get sunlightLabel => sunlightDisplay.isNotEmpty
      ? sunlightDisplay
      : PlantOptions.labelOf(PlantOptions.sunlights, sunlight);

  String get difficultyLabel => difficultyDisplay.isNotEmpty
      ? difficultyDisplay
      : PlantOptions.labelOf(PlantOptions.difficulties, difficulty);

  String get indoorOutdoorLabel => indoorOutdoorDisplay.isNotEmpty
      ? indoorOutdoorDisplay
      : PlantOptions.labelOf(PlantOptions.indoorOutdoors, indoorOutdoor);

  String get spaceLabel => spaceRequirementDisplay.isNotEmpty
      ? spaceRequirementDisplay
      : PlantOptions.labelOf(PlantOptions.spaces, spaceRequirement);

  String get wateringLabel => wateringDisplay.isNotEmpty
      ? wateringDisplay
      : PlantOptions.labelOf(PlantOptions.waterings, watering);

  factory Plant.fromJson(Map<String, dynamic> json) {
    final rawPlant = json['plant'];
    if (rawPlant is Map<String, dynamic>) {
      final parsed = Plant.fromJson(rawPlant);
      final reason = _asString(json['reason']);
      return parsed.copyWith(
        recommendationReason:
            reason.isNotEmpty ? reason : parsed.recommendationReason,
      );
    }

    final category = _asString(json['category']);
    final sunlight = _asString(json['sunlight']);
    final difficulty = _asString(json['difficulty']);
    final indoorOutdoor = _asString(json['indoor_outdoor']);
    final spaceRequirement =
        _asString(json['space_requirement'] ?? json['space']);
    final watering = _asString(json['watering'], 'moderate');

    return Plant(
      id: _asInt(json['id']) ?? 0,
      name: _asString(json['name']),
      scientificName: _asString(json['scientific_name']),
      category: category,
      categoryDisplay: _asString(json['category_display']),
      sunlight: sunlight,
      sunlightDisplay: _asString(json['sunlight_display']),
      difficulty: difficulty,
      difficultyDisplay: _asString(json['difficulty_display']),
      indoorOutdoor: indoorOutdoor,
      indoorOutdoorDisplay: _asString(json['indoor_outdoor_display']),
      spaceRequirement: spaceRequirement,
      spaceRequirementDisplay: _asString(
        json['space_requirement_display'] ?? json['space_display'],
      ),
      watering: watering,
      wateringDisplay: _asString(json['watering_display']),
      wateringIntervalDays: _asInt(json['watering_interval_days']),
      description: _asString(json['description']),
      imageUrl: _imageUrl(json['image_url'] ?? json['image']),
      recommendationReason: _asString(json['reason']),
      createdAt: _date(json['created_at']),
      updatedAt: _date(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'scientific_name': scientificName,
        'category': category,
        'sunlight': sunlight,
        'difficulty': difficulty,
        'indoor_outdoor': indoorOutdoor,
        'space_requirement': spaceRequirement,
        'watering': watering,
        'description': description,
        if (imageUrl != null && imageUrl!.isNotEmpty) 'image_url': imageUrl,
      };

  Plant copyWith({
    int? id,
    String? name,
    String? scientificName,
    String? category,
    String? categoryDisplay,
    String? sunlight,
    String? sunlightDisplay,
    String? difficulty,
    String? difficultyDisplay,
    String? indoorOutdoor,
    String? indoorOutdoorDisplay,
    String? spaceRequirement,
    String? spaceRequirementDisplay,
    String? watering,
    String? wateringDisplay,
    int? wateringIntervalDays,
    String? description,
    String? imageUrl,
    String? recommendationReason,
  }) {
    return Plant(
      id: id ?? this.id,
      name: name ?? this.name,
      scientificName: scientificName ?? this.scientificName,
      category: category ?? this.category,
      categoryDisplay: categoryDisplay ?? this.categoryDisplay,
      sunlight: sunlight ?? this.sunlight,
      sunlightDisplay: sunlightDisplay ?? this.sunlightDisplay,
      difficulty: difficulty ?? this.difficulty,
      difficultyDisplay: difficultyDisplay ?? this.difficultyDisplay,
      indoorOutdoor: indoorOutdoor ?? this.indoorOutdoor,
      indoorOutdoorDisplay: indoorOutdoorDisplay ?? this.indoorOutdoorDisplay,
      spaceRequirement: spaceRequirement ?? this.spaceRequirement,
      spaceRequirementDisplay:
          spaceRequirementDisplay ?? this.spaceRequirementDisplay,
      watering: watering ?? this.watering,
      wateringDisplay: wateringDisplay ?? this.wateringDisplay,
      wateringIntervalDays: wateringIntervalDays ?? this.wateringIntervalDays,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      recommendationReason: recommendationReason ?? this.recommendationReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static String _asString(dynamic value, [String fallback = '']) {
    if (value is String) return value;
    return fallback;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static String? _imageUrl(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static DateTime? _date(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}

/// Filter pencarian dan atribut untuk `GET /api/plants/`.
class PlantFilter {
  const PlantFilter({
    this.search = '',
    this.category = '',
    this.sunlight = '',
    this.difficulty = '',
    this.indoorOutdoor = '',
    this.space = '',
  });

  final String search;
  final String category;
  final String sunlight;
  final String difficulty;
  final String indoorOutdoor;
  final String space;

  bool get isEmpty =>
      search.trim().isEmpty &&
      category.isEmpty &&
      sunlight.isEmpty &&
      difficulty.isEmpty &&
      indoorOutdoor.isEmpty &&
      space.isEmpty;

  int get activeFilterCount => [
        category,
        sunlight,
        difficulty,
        indoorOutdoor,
        space,
      ].where((value) => value.isNotEmpty).length;

  PlantFilter copyWith({
    String? search,
    String? category,
    String? sunlight,
    String? difficulty,
    String? indoorOutdoor,
    String? space,
  }) {
    return PlantFilter(
      search: search ?? this.search,
      category: category ?? this.category,
      sunlight: sunlight ?? this.sunlight,
      difficulty: difficulty ?? this.difficulty,
      indoorOutdoor: indoorOutdoor ?? this.indoorOutdoor,
      space: space ?? this.space,
    );
  }

  Map<String, String> toQuery({int? page}) {
    final query = <String, String>{};
    final q = search.trim();
    if (q.isNotEmpty) query['search'] = q;
    if (category.isNotEmpty) query['category'] = category;
    if (sunlight.isNotEmpty) query['sunlight'] = sunlight;
    if (difficulty.isNotEmpty) query['difficulty'] = difficulty;
    if (indoorOutdoor.isNotEmpty) query['indoor_outdoor'] = indoorOutdoor;
    if (space.isNotEmpty) query['space_requirement'] = space;
    if (page != null && page > 1) query['page'] = '$page';
    return query;
  }
}

/// Hasil satu halaman list tanaman dari DRF (`count`, `next`, `previous`, `results`).
class PlantPageResult {
  const PlantPageResult({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<Plant> results;

  bool get hasNext => next != null && next!.isNotEmpty;

  factory PlantPageResult.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'];
    if (rawResults is! List) {
      throw const FormatException('Daftar tanaman tidak valid.');
    }
    final items = <Plant>[];
    for (final item in rawResults.whereType<Map<String, dynamic>>()) {
      final plant = Plant.fromJson(item);
      if (plant.id > 0 && plant.name.isNotEmpty) items.add(plant);
    }
    return PlantPageResult(
      count: Plant._asInt(json['count']) ?? items.length,
      next: json['next'] is String ? json['next'] as String : null,
      previous: json['previous'] is String ? json['previous'] as String : null,
      results: items,
    );
  }
}

/// Ringkasan EcoPatch milik pengguna dari `/api/ecopatches/` untuk fitur
/// rekomendasi dan tombol "Tambah ke EcoPatch".
class EcoPatchSummary {
  const EcoPatchSummary({
    required this.id,
    required this.name,
    this.city = '',
    this.space = '',
    this.sunlight = '',
    this.indoorOutdoor = '',
  });

  final int id;
  final String name;
  final String city;
  final String space;
  final String sunlight;
  final String indoorOutdoor;

  factory EcoPatchSummary.fromJson(Map<String, dynamic> json) {
    final id = Plant._asInt(json['id']) ?? 0;
    final name = Plant._asString(json['name']);
    return EcoPatchSummary(
      id: id,
      name: name.isNotEmpty ? name : 'EcoPatch #$id',
      city: Plant._asString(json['city']),
      space: Plant._asString(json['space_type'] ?? json['space']),
      sunlight: Plant._asString(json['sunlight']),
      indoorOutdoor: Plant._asString(json['indoor_outdoor']),
    );
  }
}
