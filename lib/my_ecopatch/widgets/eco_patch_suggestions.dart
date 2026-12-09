import 'package:flutter/material.dart';

import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_card.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

class EcoPatchSuggestions extends StatefulWidget {
  const EcoPatchSuggestions({
    super.key,
    required this.library,
    this.patch,
    this.onReturn,
  });

  final PlantService library;
  final ({int id, String space, String sunlight})? patch;
  final VoidCallback? onReturn;

  @override
  State<EcoPatchSuggestions> createState() => _EcoPatchSuggestionsState();
}

class _EcoPatchSuggestionsState extends State<EcoPatchSuggestions> {
  late Future<List<Plant>> _plants = _load();

  Future<List<Plant>> _load() async {
    final patch = widget.patch;
    final library = widget.library;
    if (patch != null) return library.fetchRecommendations(patch.id);
    final easy = (await library.fetchPlants(
      filter: const PlantFilter(difficulty: 'easy'),
    ))
        .results;
    if (easy.length >= 3) return easy;
    final catalog = (await library.fetchPlants()).results;
    final ids = easy.map((plant) => plant.id).toSet();
    return [...easy, ...catalog.where((plant) => !ids.contains(plant.id))];
  }

  @override
  void didUpdateWidget(covariant EcoPatchSuggestions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patch != widget.patch) _plants = _load();
  }

  Future<void> _open(Plant plant) async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => PlantDetailPage(plant: plant, service: widget.library),
    ));
    if (mounted) widget.onReturn?.call();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                widget.patch == null
                    ? 'Selanjutnya, mau menanam apa?'
                    : 'Tanaman yang cocok untuk kebun ini',
                style: AppTheme.heading(fontSize: 20)),
            const SizedBox(height: 8),
            FutureBuilder<List<Plant>>(
              future: _plants,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return OutlinedButton(
                    onPressed: () => setState(() {
                      _plants = _load();
                    }),
                    child: const Text('Coba muat saran lagi'),
                  );
                }
                final plants = snapshot.data ?? const <Plant>[];
                if (plants.isEmpty) {
                  return const Text('Belum ada saran tanaman.');
                }
                return Column(children: [
                  for (final plant in plants.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PlantCard(plant: plant, onTap: () => _open(plant)),
                    ),
                ]);
              },
            ),
          ],
        ),
      );
}
