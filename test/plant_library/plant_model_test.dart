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
        'category': 'vegetables',
        'category_display': 'Sayuran',
        'sunlight': 'full',
        'sunlight_display': 'Cahaya penuh',
        'difficulty': 'easy',
        'difficulty_display': 'Mudah',
        'indoor_outdoor': 'outdoor',
        'indoor_outdoor_display': 'Outdoor',
        'space_requirement': 'balcony',
        'space_requirement_display': 'Balkon',
        'watering': 'high',
        'watering_display': 'Sering',
        'watering_interval_days': 1,
        'description': 'Cepat dipanen 3-4 minggu.',
        'image_url': 'https://example.test/bayam.jpg',
      });

      expect(plant.id, 1);
      expect(plant.name, 'Bayam Hijau');
      expect(plant.scientificName, 'Amaranthus tricolor');
      expect(plant.categoryLabel, 'Sayuran');
      expect(plant.sunlightLabel, 'Cahaya penuh');
      expect(plant.difficultyLabel, 'Mudah');
      expect(plant.indoorOutdoorLabel, 'Outdoor');
      expect(plant.spaceLabel, 'Balkon');
      expect(plant.wateringLabel, 'Sering');
      expect(plant.wateringIntervalDays, 1);
      expect(plant.imageUrl, 'https://example.test/bayam.jpg');
    });

    test('fromJson mendukung format rekomendasi nested plant + reason', () {
      final plant = Plant.fromJson({
        'reason': 'Cocok untuk balkon dengan cahaya penuh',
        'plant': {
          'id': 7,
          'name': 'Kemangi',
          'category': 'herbs',
          'sunlight': 'full',
          'difficulty': 'easy',
          'indoor_outdoor': 'both',
          'space_requirement': 'balcony',
        },
      });

      expect(plant.id, 7);
      expect(plant.name, 'Kemangi');
      expect(plant.categoryLabel, 'Herbal');
      expect(plant.spaceLabel, 'Balkon');
      expect(plant.recommendationReason, 'Cocok untuk balkon dengan cahaya penuh');
    });

    test('fromJson aman bila watering_interval_days null atau hilang', () {
      final missing = Plant.fromJson({
        'id': 8,
        'name': 'Lidah Mertua',
        'category': 'indoor_low_light',
        'sunlight': 'shade',
        'difficulty': 'easy',
        'indoor_outdoor': 'indoor',
        'space_requirement': 'indoor',
      });
      final nulled = Plant.fromJson({
        'id': 9,
        'name': 'Sirih Gading',
        'category': 'indoor_low_light',
        'sunlight': 'partial',
        'difficulty': 'easy',
        'indoor_outdoor': 'indoor',
        'space_requirement': 'indoor',
        'watering_interval_days': null,
      });

      expect(missing.wateringIntervalDays, isNull);
      expect(nulled.wateringIntervalDays, isNull);
    });

    test('fromJson aman bila tipe field JSON tidak terduga', () {
      final plant = Plant.fromJson({
        'id': '10',
        'name': 12345,
        'scientific_name': ['Amaranthus'],
        'category': {'value': 'vegetables'},
        'sunlight': true,
        'difficulty': 1,
        'indoor_outdoor': null,
        'space_requirement': 99,
        'watering': false,
        'description': 42,
      });

      expect(plant.id, 10);
      expect(plant.name, isA<String>());
      expect(plant.scientificName, isA<String>());
    });

    test('toJson menghasilkan payload snake_case sesuai API', () {
      const plant = Plant(
        id: 2,
        name: 'Tomat Ceri',
        scientificName: 'Solanum lycopersicum',
        category: 'vegetables',
        sunlight: 'full',
        difficulty: 'medium',
        indoorOutdoor: 'outdoor',
        spaceRequirement: 'terrace',
        watering: 'high',
        description: 'Cocok di pot 30cm.',
      );

      final json = plant.toJson();
      expect(json['name'], 'Tomat Ceri');
      expect(json['scientific_name'], 'Solanum lycopersicum');
      expect(json['indoor_outdoor'], 'outdoor');
      expect(json['space_requirement'], 'terrace');
    });
  });

  group('PlantFilter', () {
    test('toQuery hanya menyertakan filter yang aktif', () {
      const filter = PlantFilter(
        search: ' bayam ',
        sunlight: 'full',
        difficulty: 'easy',
        space: 'balcony',
      );

      expect(filter.isEmpty, isFalse);
      expect(filter.activeFilterCount, 3);
      expect(filter.toQuery(page: 2), {
        'search': 'bayam',
        'sunlight': 'full',
        'difficulty': 'easy',
        'space_requirement': 'balcony',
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
