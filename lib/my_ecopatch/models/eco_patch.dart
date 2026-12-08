/// Ringkasan kebun yang ditampilkan di daftar My EcoPatch.
class EcoPatch {
  const EcoPatch({
    required this.id,
    required this.name,
    required this.spaceType,
    required this.sunlight,
    required this.city,
    required this.goal,
    this.sizeM2,
    this.plantCount = 0,
    this.growingCount = 0,
    this.stage = 'bare',
  });

  final int id;
  final String name;
  final String spaceType;
  final String sunlight;
  final String city;
  final String goal;
  final double? sizeM2;
  final int plantCount;
  final int growingCount;
  final String stage;

  factory EcoPatch.fromJson(Map<String, dynamic> json) {
    return EcoPatch(
      id: json['id'] as int,
      name: json['name'] as String,
      spaceType: json['space_type'] as String? ?? '',
      sunlight: json['sunlight'] as String? ?? '',
      city: json['city'] as String? ?? '',
      goal: json['goal'] as String? ?? '',
      plantCount: json['plant_count'] as int? ?? 0,
      growingCount: json['growing_count'] as int? ?? 0,
      stage: json['stage'] as String? ?? 'bare',
      sizeM2: double.tryParse('${json['size_m2'] ?? ''}'),
    );
  }
}
