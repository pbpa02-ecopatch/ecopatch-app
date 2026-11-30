import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Plant model', () {
    test('fromJson membaca seluruh field snake_case dengan benar', () {
      final plant = Plant.fromJson({
        'id': 1,
        'name': 'Bayam Hijau',
        'scientific_name': 'Amaranthus tricolor',
        'category': 'vegetable',
        'category_display': 'Sayuran',
        'sunlight': 'full',
        'sunlight_display': 'Cahaya penuh',
        'difficulty': 'easy',
        'difficulty_display': 'Mudah dirawat',
        'indoor_outdoor': 'outdoor',
        'indoor_outdoor_display': 'Outdoor',
        'space': 'small',
        'space_display': 'Ruang sempit',
        'watering': 'frequent',
        'watering_display': 'Sering',
        'description': 'Cepat dipanen 3-4 minggu.',
        'care_tips': 'Siram setiap pagi.',
        'harvest_days': 25,
        'image_url': 'https://example.test/bayam.jpg',
      });

      expect(plant.id, 1);
      expect(plant.name, 'Bayam Hijau');
      expect(plant.scientificName, 'Amaranthus tricolor');
      expect(plant.categoryLabel, 'Sayuran');
      expect(plant.sunlightLabel, 'Cahaya penuh');
      expect(plant.difficultyLabel, 'Mudah dirawat');
      expect(plant.indoorOutdoorLabel, 'Outdoor');
      expect(plant.spaceLabel, 'Ruang sempit');
      expect(plant.wateringLabel, 'Sering');
      expect(plant.harvestDays, 25);
      expect(plant.imageUrl, 'https://example.test/bayam.jpg');
    });

    test('fromJson mendukung format rekomendasi nested plant + reason', () {
      final plant = Plant.fromJson({
        'reason': 'Cocok untuk balkon dengan cahaya penuh',
        'plant': {
          'id': 7,
          'name': 'Kemangi',
          'category': 'herb',
          'sunlight': 'full',
          'difficulty': 'easy',
          'indoor_outdoor': 'both',
          'space': 'small',
        },
      });

      expect(plant.id, 7);
      expect(plant.name, 'Kemangi');
      expect(plant.categoryLabel, 'Herba');
      expect(plant.recommendationReason, 'Cocok untuk balkon dengan cahaya penuh');
    });

    test('toJson menghasilkan payload snake_case sesuai API', () {
      const plant = Plant(
        id: 2,
        name: 'Tomat Ceri',
        scientificName: 'Solanum lycopersicum',
        category: 'vegetable',
        sunlight: 'full',
        difficulty: 'medium',
        indoorOutdoor: 'outdoor',
        space: 'medium',
        watering: 'frequent',
        description: 'Cocok di pot 30cm.',
        harvestDays: 60,
      );

      final json = plant.toJson();
      expect(json['name'], 'Tomat Ceri');
      expect(json['scientific_name'], 'Solanum lycopersicum');
      expect(json['indoor_outdoor'], 'outdoor');
      expect(json['harvest_days'], 60);
    });
  });

  group('PlantFilter', () {
    test('toQuery hanya menyertakan filter yang aktif', () {
      const filter = PlantFilter(
        search: ' bayam ',
        sunlight: 'full',
        difficulty: 'easy',
        space: 'small',
      );

      expect(filter.isEmpty, isFalse);
      expect(filter.activeFilterCount, 3);
      expect(filter.toQuery(page: 2), {
        'search': 'bayam',
        'sunlight': 'full',
        'difficulty': 'easy',
        'space': 'small',
        'page': '2',
      });
    });
  });

  group('PlantOptions', () {
    test('labelOf mengembalikan label atau fallback nilai asli', () {
      expect(PlantOptions.labelOf(PlantOptions.sunlights, 'shade'), 'Teduh');
      expect(PlantOptions.labelOf(PlantOptions.sunlights, 'unknown'), 'unknown');
    });
  });
}
