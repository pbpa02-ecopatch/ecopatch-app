import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_suggestions.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/patch_plants_panel.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_place_art.dart';

class EcoPatchDetailPage extends StatefulWidget {
  const EcoPatchDetailPage(
      {super.key,
      required this.patchId,
      required this.service,
      this.canOpenSmartCare = false});

  final bool canOpenSmartCare;

  final int patchId;
  final EcoPatchService service;

  @override
  State<EcoPatchDetailPage> createState() => _EcoPatchDetailPageState();
}

class _EcoPatchDetailPageState extends State<EcoPatchDetailPage> {
  late Future<EcoPatch> _patch = widget.service.fetchPatch(widget.patchId);
  bool _deleting = false;
  int _plantPanelVersion = 0;

  void _refreshPatch({bool reloadPlantPanel = false}) => setState(() {
        if (reloadPlantPanel) _plantPanelVersion++;
        _patch = widget.service.fetchPatch(widget.patchId);
      });

  Future<void> _edit(EcoPatch patch) async {
    final updated = await Navigator.of(context).push<EcoPatch>(
      MaterialPageRoute(
          builder: (_) =>
              EcoPatchFormPage(service: widget.service, patch: patch)),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _patch = Future.value(updated);
    });
  }

  Future<void> _delete(EcoPatch patch) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kebun?'),
        content: Text(
            'Kebun ${patch.name} akan dihapus beserta tanamannya, catatan Garden Journal yang terkait, dan tugas Smart Care untuk tanaman di kebun ini. Penghapusan ini permanen.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus kebun'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await widget.service.deletePatch(patch.id);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
        error is ApiException ? error.message : 'Kebun belum bisa dihapus.',
      )));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail kebun')),
        body: SafeArea(
            child: FutureBuilder<EcoPatch>(
          future: _patch,
          builder: (context, snapshot) {
            if (!snapshot.hasData &&
                snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final patch = snapshot.data;
            if (patch == null) {
              return Center(
                child: OutlinedButton(
                    onPressed: () => setState(() {
                          _patch = widget.service.fetchPatch(widget.patchId);
                        }),
                    child: const Text('Coba muat detail lagi')),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EcoPatchPlaceArt(
                          space: patch.spaceType,
                          width: 104,
                          statusCounts: patch.statusCounts),
                      const SizedBox(height: 8),
                      Text(patch.name, style: AppTheme.heading(fontSize: 24)),
                      const SizedBox(height: 8),
                      Text(patch.spaceType == 'indoor'
                          ? 'Indoor'
                          : PlantOptions.labelOf(
                              PlantOptions.spaces, patch.spaceType)),
                      if (patch.city.isNotEmpty) Text(patch.city),
                      if (patch.sizeM2 case final size?)
                        Text('${size.toInt()} m²'),
                      if (patch.sunlight.isNotEmpty)
                        Text(PlantOptions.labelOf(
                            PlantOptions.sunlights, patch.sunlight)),
                      if (patch.goal.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text('Tujuan berkebun',
                            style: AppTheme.heading(fontSize: 16)),
                        Text(patch.goal, style: AppTheme.body()),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                              onPressed: _deleting ? null : () => _edit(patch),
                              child: const Text('Edit kebun')),
                          OutlinedButton(
                              onPressed:
                                  _deleting ? null : () => _delete(patch),
                              child: Text(
                                  _deleting ? 'Menghapus…' : 'Hapus kebun')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PatchPlantsPanel(
                  key: ValueKey(_plantPanelVersion),
                  onPlantsChanged: _refreshPatch,
                  patchId: patch.id,
                  service: widget.service,
                  disabled: _deleting,
                  onOpenSmartCare: widget.canOpenSmartCare
                      ? () => Navigator.pop(context, true)
                      : null,
                ),
                if (!_deleting)
                  EcoPatchSuggestions(
                    library: widget.service.library,
                    patch: (
                      id: patch.id,
                      space: patch.spaceType,
                      sunlight: patch.sunlight
                    ),
                    onReturn: () => _refreshPatch(reloadPlantPanel: true),
                  ),
              ],
            );
          },
        )),
      ),
    );
  }
}
