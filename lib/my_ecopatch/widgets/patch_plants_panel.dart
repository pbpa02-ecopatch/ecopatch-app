import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/my_ecopatch/screens/patch_plant_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

class PatchPlantsPanel extends StatefulWidget {
  const PatchPlantsPanel(
      {super.key,
      required this.patchId,
      required this.service,
      this.disabled = false,
      this.onOpenSmartCare,
      this.onPlantsChanged});

  final VoidCallback? onOpenSmartCare;
  final VoidCallback? onPlantsChanged;

  final int patchId;
  final EcoPatchService service;
  final bool disabled;

  @override
  State<PatchPlantsPanel> createState() => _PatchPlantsPanelState();
}

class _PatchPlantsPanelState extends State<PatchPlantsPanel> {
  late Future<List<PatchPlant>> _plants =
      widget.service.fetchPlants(widget.patchId);
  bool _busy = false;

  void _reload() => setState(() {
        _plants = widget.service.fetchPlants(widget.patchId);
      });

  void _refreshAfterChange() {
    _reload();
    widget.onPlantsChanged?.call();
  }

  Future<void> _add() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => PatchPlantFormPage(
                patchId: widget.patchId,
                service: widget.service,
              )),
    );
    if (mounted && added == true) _refreshAfterChange();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || widget.disabled) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _refreshAfterChange();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
        error is ApiException
            ? error.message
            : 'Perubahan tanaman gagal. Coba lagi.',
      )));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(PatchPlant plant) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tanaman?'),
        content: Text(
            '${plant.name} akan dihapus dari kebun ini. Tugas Smart Care yang terkait dengan tanaman ini juga ikut terhapus.'),
        actions: [
          TextButton(
              style: ModuleFormStyle.dialogCancel,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
            style: ModuleFormStyle.dialogDelete,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus tanaman'),
          ),
        ],
      ),
    );
    if (mounted && approved == true) {
      await _run(() => widget.service.deletePlant(plant.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_busy && !widget.disabled;
    final addButton = FilledButton.icon(
      onPressed: enabled ? _add : null,
      icon: const Icon(Icons.add),
      label: const Text('Tambah tanaman'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text('Tanaman di kebun',
                  style: AppTheme.heading(fontSize: 22)),
            ),
            addButton,
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<PatchPlant>>(
          future: _plants,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Daftar tanaman gagal dimuat.', style: AppTheme.body()),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Coba muat tanaman lagi'),
                  ),
                ],
              );
            }
            final plants = snapshot.data ?? [];
            if (plants.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.card(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Belum ada tanaman di kebun ini.',
                        style: AppTheme.heading(fontSize: 18)),
                    Text(
                        'Tambahkan tanaman untuk mulai mencatat tahap tumbuhnya.',
                        style: AppTheme.body(color: AppColors.inkMuted)),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final plant in plants)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.card(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                    plant.name.isEmpty ? 'Tanaman' : plant.name,
                                    style: AppTheme.heading(fontSize: 20)),
                              ),
                              PopupMenuButton<bool>(
                                enabled: enabled,
                                tooltip: 'Kelola tanaman',
                                onSelected: (_) => _delete(plant),
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: true,
                                    child: Row(children: [
                                      Icon(Icons.delete_outline,
                                          size: 18, color: AppColors.danger),
                                      SizedBox(width: 10),
                                      Flexible(
                                        child: Text('Hapus tanaman',
                                            style: TextStyle(
                                                color: AppColors.danger)),
                                      ),
                                    ]),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              Text('Jumlah ${plant.quantity}',
                                  style:
                                      AppTheme.body(color: AppColors.inkMuted)),
                              if (DateTime.tryParse(plant.plantedAt ?? '')
                                  case final date?)
                                Text(
                                    'Mulai tanam ${MaterialLocalizations.of(context).formatMediumDate(date)}',
                                    style: AppTheme.body(
                                        color: AppColors.inkMuted)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          PopupMenuButton<String>(
                            enabled: enabled,
                            tooltip: 'Ubah status tanaman',
                            initialValue: plant.status,
                            onSelected: (status) {
                              if (status != plant.status) {
                                _run(() => widget.service
                                    .updatePlantStatus(plant.id, status));
                              }
                            },
                            itemBuilder: (_) => [
                              for (final entry in PatchPlant.statuses.entries)
                                PopupMenuItem(
                                    value: entry.key, child: Text(entry.value)),
                            ],
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: ShapeDecoration(
                                color: enabled && plant.status != 'removed'
                                    ? AppColors.brand300.withValues(alpha: .55)
                                    : AppColors.surface100,
                                shape: const StadiumBorder(),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                        PatchPlant.statuses[plant.status] ??
                                            plant.status,
                                        style: AppTheme.body(
                                            fontWeight: FontWeight.w700)),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.expand_more, size: 20),
                                ],
                              ),
                            ),
                          ),
                          if (plant.status != 'removed') ...[
                            const SizedBox(height: 10),
                            _GrowthProgress(status: plant.status),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.card(color: AppColors.sideBackground),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Smart Care', style: AppTheme.heading(fontSize: 18)),
              Text(
                'Tanaman berstatus Sudah ditanam atau Sedang tumbuh dapat dipilih saat membuat tugas.',
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
              if (widget.onOpenSmartCare != null)
                TextButton.icon(
                  onPressed: enabled ? widget.onOpenSmartCare : null,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Buka Smart Care'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GrowthProgress extends StatelessWidget {
  const _GrowthProgress({required this.status});

  final String status;
  static const _stages = ['planned', 'planted', 'growing', 'harvested'];
  static const _labels = ['Rencana', 'Tanam', 'Tumbuh', 'Panen'];

  @override
  Widget build(BuildContext context) {
    final current = _stages.indexOf(status);
    if (current < 0) return const SizedBox.shrink();
    return Semantics(
      label:
          'Tahap tumbuh ${current + 1} dari 4: ${PatchPlant.statuses[status]}',
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, constraints) {
        final showLabels =
            constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(192);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var step = 0; step < _stages.length; step++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: step == current
                                  ? AppColors.brand600
                                  : step < current
                                      ? AppColors.brand300
                                      : AppColors.surface300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          if (showLabels) const SizedBox(height: 4),
                          if (showLabels)
                            Text(
                              _labels[step],
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                fontSize: 11,
                                fontWeight: step == current
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: step == current
                                    ? AppColors.ink
                                    : AppColors.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (!showLabels) ...[
              const SizedBox(height: 4),
              Text('Tahap ${current + 1} dari 4',
                  style:
                      AppTheme.body(fontSize: 12, color: AppColors.inkMuted)),
            ],
          ],
        );
      }),
    );
  }
}
