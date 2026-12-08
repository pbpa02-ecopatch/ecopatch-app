import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

class PatchPlantPicker extends StatefulWidget {
  const PatchPlantPicker({super.key, required this.library});

  final PlantService library;

  @override
  State<PatchPlantPicker> createState() => _PatchPlantPickerState();
}

class _PatchPlantPickerState extends State<PatchPlantPicker> {
  Timer? _debounce;
  String _query = '';
  int _page = 1;
  late Future<PlantPageResult> _results = _fetch();

  Future<PlantPageResult> _fetch() => widget.library.fetchPlants(
        filter: PlantFilter(search: _query),
        page: _page,
      );

  void _load(int page) => setState(() {
        _page = page;
        _results = _fetch();
      });

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final query = value.trim();
      if (query == _query) return;
      _query = query;
      _load(1);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Pilih tanaman')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                TextField(
                  onChanged: _search,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama tanaman',
                    prefixIcon: Icon(Icons.search, color: PlantColors.muted),
                    filled: true,
                    fillColor: PlantColors.cream,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<PlantPageResult>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final results = snapshot.data;
                      if (results == null) {
                        return Center(
                            child: OutlinedButton(
                          onPressed: () => _load(_page),
                          child: const Text('Coba muat tanaman lagi'),
                        ));
                      }
                      if (results.results.isEmpty) {
                        return const Center(
                            child: Text('Tidak ada tanaman yang cocok.'));
                      }
                      return Column(
                        children: [
                          Expanded(
                            child: ListView.separated(
                              key: ValueKey((_query, _page)),
                              itemCount: results.results.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final plant = results.results[index];
                                return Material(
                                  color: PlantColors.cream,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusCard),
                                    side: const BorderSide(
                                        color: PlantColors.lineSoft),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: ListTile(
                                    title: Text(plant.name,
                                        style: AppTheme.body(
                                            fontWeight: FontWeight.w700)),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => Navigator.pop(context, plant),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (_page > 1 || results.hasNext)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  tooltip: 'Halaman sebelumnya',
                                  onPressed:
                                      _page > 1 ? () => _load(_page - 1) : null,
                                  icon: const Icon(Icons.chevron_left),
                                ),
                                Text('Halaman $_page'),
                                IconButton(
                                  tooltip: 'Halaman berikutnya',
                                  onPressed: results.hasNext
                                      ? () => _load(_page + 1)
                                      : null,
                                  icon: const Icon(Icons.chevron_right),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
