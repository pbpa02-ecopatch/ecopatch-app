import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_suggestions.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/patch_plants_panel.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_place_art.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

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
              style: ModuleFormStyle.dialogCancel,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
            style: ModuleFormStyle.dialogDelete,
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
      child: FutureBuilder<EcoPatch>(
        future: _patch,
        builder: (context, snapshot) {
          final patch = snapshot.data;
          return Scaffold(
            appBar: AppBar(
              title: Text(_deleting ? 'Menghapus kebun…' : 'Detail kebun'),
              actions: [
                if (patch != null)
                  PopupMenuButton<_PatchAction>(
                    enabled: !_deleting,
                    tooltip: 'Kelola kebun',
                    onSelected: (action) {
                      switch (action) {
                        case _PatchAction.edit:
                          _edit(patch);
                        case _PatchAction.delete:
                          _delete(patch);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: _PatchAction.edit,
                        child: Row(children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Flexible(child: Text('Edit kebun')),
                        ]),
                      ),
                      const PopupMenuItem(
                        value: _PatchAction.delete,
                        child: Row(children: [
                          Icon(Icons.delete_outline,
                              size: 18, color: AppColors.danger),
                          SizedBox(width: 10),
                          Flexible(
                            child: Text('Hapus kebun',
                                style: TextStyle(color: AppColors.danger)),
                          ),
                        ]),
                      ),
                    ],
                  ),
              ],
            ),
            body: SafeArea(
              child: patch != null
                  ? _buildContent(patch)
                  : snapshot.connectionState != ConnectionState.done
                      ? const Center(child: CircularProgressIndicator())
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Detail kebun gagal dimuat.',
                                    textAlign: TextAlign.center,
                                    style: AppTheme.body()),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: _refreshPatch,
                                  child: const Text('Coba muat detail lagi'),
                                ),
                              ],
                            ),
                          ),
                        ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent(EcoPatch patch) => LayoutBuilder(
        builder: (context, constraints) {
          const maxWidth = 1120.0;
          final gutter = constraints.maxWidth < 400 ? 16.0 : 24.0;
          final inset = ((constraints.maxWidth - maxWidth) / 2)
              .clamp(gutter, double.infinity)
              .toDouble();
          final width = constraints.maxWidth - 2 * inset;
          final columns =
              width >= 960 && MediaQuery.textScalerOf(context).scale(16) <= 20;
          final sideWidth = width * .4;
          return ListView(
            padding: EdgeInsets.fromLTRB(inset, 20, inset, 24),
            children: [
              _PatchHero(patch: patch),
              const SizedBox(height: 16),
              _PatchSummary(patch: patch),
              const SizedBox(height: 24),
              Wrap(
                spacing: 24,
                children: [
                  SizedBox(
                    width: columns ? width - sideWidth - 24 : width,
                    child: PatchPlantsPanel(
                      key: ValueKey(_plantPanelVersion),
                      onPlantsChanged: _refreshPatch,
                      patchId: patch.id,
                      service: widget.service,
                      disabled: _deleting,
                      onOpenSmartCare: widget.canOpenSmartCare
                          ? () => Navigator.pop(context, true)
                          : null,
                    ),
                  ),
                  if (!_deleting)
                    SizedBox(
                      width: columns ? sideWidth : width,
                      child: EcoPatchSuggestions(
                        library: widget.service.library,
                        patch: (
                          id: patch.id,
                          space: patch.spaceType,
                          sunlight: patch.sunlight
                        ),
                        onReturn: () => _refreshPatch(reloadPlantPanel: true),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      );
}

enum _PatchAction { edit, delete }

class _PatchHero extends StatelessWidget {
  const _PatchHero({required this.patch});

  final EcoPatch patch;

  @override
  Widget build(BuildContext context) {
    final size = patch.sizeM2;
    final space = patch.spaceType == 'indoor'
        ? 'Indoor'
        : PlantOptions.labelOf(PlantOptions.spaces, patch.spaceType);
    final art = EcoPatchPlaceArt(
      space: patch.spaceType,
      width: 120,
      statusCounts: patch.statusCounts,
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(patch.name,
              style:
                  AppTheme.heading(fontSize: 32, fontWeight: FontWeight.w800)),
        ),
        if (space.isNotEmpty || patch.city.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
              [
                if (space.isNotEmpty) space,
                if (patch.city.isNotEmpty) patch.city
              ].join(' · '),
              style: AppTheme.body(color: AppColors.inkMuted)),
        ],
        if (size != null || patch.sunlight.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (size != null)
                _Metadata(
                    label: 'Luas',
                    value: '${size % 1 == 0 ? size.toInt() : size} m²'),
              if (patch.sunlight.isNotEmpty)
                _Metadata(
                  label: 'Cahaya',
                  value: PlantOptions.labelOf(
                      PlantOptions.sunlights, patch.sunlight),
                ),
            ],
          ),
        ],
      ],
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration:
          AppTheme.card(color: AppColors.brand300.withValues(alpha: .5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >=
                120 + 16 + MediaQuery.textScalerOf(context).scale(160);
            return sideBySide
                ? Row(children: [
                    Expanded(child: identity),
                    const SizedBox(width: 16),
                    art
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        identity,
                        const SizedBox(height: 12),
                        art,
                      ]);
          }),
          if (patch.goal.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Text('Tujuan berkebun', style: AppTheme.heading(fontSize: 17)),
            Text(patch.goal, style: AppTheme.body()),
          ],
        ],
      ),
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: const ShapeDecoration(
          color: AppColors.surface200,
          shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
        ),
        child: Text('$label · $value', style: AppTheme.body(fontSize: 13)),
      );
}

class _PatchSummary extends StatelessWidget {
  const _PatchSummary({required this.patch});

  final EcoPatch patch;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('Ringkasan kebun',
                  style: AppTheme.heading(fontSize: 20)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _stat(patch.plantCount, 'Total tanaman'),
                _stat(patch.growingCount, 'Sedang tumbuh'),
              ],
            ),
            if (patch.statusCounts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Entri menurut status', style: AppTheme.body(fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final status in PatchPlant.statuses.entries)
                    if (patch.statusCounts[status.key] case final count?)
                      _Metadata(label: status.value, value: '$count'),
                ],
              ),
            ],
          ],
        ),
      );

  Widget _stat(int count, String label) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count',
              style:
                  AppTheme.heading(fontSize: 28, color: AppColors.sideActive)),
          Text(label,
              style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted)),
        ],
      );
}
