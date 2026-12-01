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
