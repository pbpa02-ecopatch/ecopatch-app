class PatchPlant {
  const PatchPlant({
    required this.id,
    required this.name,
    required this.quantity,
    required this.status,
    this.plantedAt,
  });

  final int id;
  final String name;
  final int quantity;
  final String status;
  final String? plantedAt;

  static const statuses = {
    'planned': 'Rencana',
    'planted': 'Sudah ditanam',
    'growing': 'Sedang tumbuh',
    'harvested': 'Sudah panen',
    'removed': 'Sudah dicabut',
  };

  factory PatchPlant.fromJson(Map<String, dynamic> json) => PatchPlant(
        id: json['id'] as int,
        name: json['plant_name'] as String? ?? '',
        quantity: json['quantity'] as int,
        status: json['status'] as String,
        plantedAt: json['planted_at'] as String?,
      );
}
