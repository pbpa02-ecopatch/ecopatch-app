import 'package:flutter/material.dart';
import 'package:ecopatch_app/widgets/module_create_action.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_detail_page.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_suggestions.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_menu.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_place_art.dart';
import 'package:ecopatch_app/widgets/locked_page.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_hero.dart';

class MyEcoPatchPage extends StatelessWidget {
  const MyEcoPatchPage({super.key, this.service, this.onOpenSmartCare});

  final VoidCallback? onOpenSmartCare;

  final EcoPatchService? service;

  @override
  Widget build(BuildContext context) {
    final injected = service;
    if (injected != null) {
      return _PatchList(service: injected, onOpenSmartCare: onOpenSmartCare);
    }

    final auth = context.watch<AuthProvider?>();
    if (auth == null || auth.status == AuthStatus.guest) {
      return const LockedPage(module: EcoModule.myEcoPatch);
    }
    if (auth.status == AuthStatus.unknown) {
      return const Center(child: CircularProgressIndicator());
    }

    return _PatchList(
      key: ValueKey(auth.token),
      onOpenSmartCare: onOpenSmartCare,
      service: EcoPatchService(client: auth.client),
    );
  }
}

class _PatchList extends StatefulWidget {
  const _PatchList({super.key, required this.service, this.onOpenSmartCare});

  final VoidCallback? onOpenSmartCare;

  final EcoPatchService service;

  @override
  State<_PatchList> createState() => _PatchListState();
}

class _PatchListState extends State<_PatchList> {
  late Future<List<EcoPatch>> _patches;
  final _search = TextEditingController();
  String _space = '';

  @override
  void dispose() {
    widget.service.revision.removeListener(_reload);
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
        _search.clear();
        _space = '';
      });

  Widget _filters() {
    final active = _space.isNotEmpty;
    final color = active ? PlantColors.brandStrong : PlantColors.muted;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: PlantColors.line, width: 1.5),
    );
    String placeLabel(PlantOption option) =>
        option.value == 'indoor' ? 'Indoor' : option.label;
    final spaces = PlantOptions.spaces.where((option) => option.value != 'any');
    final selected =
        spaces.where((option) => option.value == _space).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          style: AppTheme.body(fontSize: 14, color: PlantColors.ink),
          decoration: InputDecoration(
            hintText: 'Cari nama atau kota',
            hintStyle: AppTheme.body(fontSize: 13, color: PlantColors.muted),
            prefixIcon:
                const Icon(Icons.search, color: PlantColors.muted, size: 20),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close,
                        color: PlantColors.muted, size: 18),
                  ),
            filled: true,
            fillColor: PlantColors.cream,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide:
                  const BorderSide(color: PlantColors.brandStrong, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        PlantMenu(
          items: [
            PlantMenuItem(label: 'Semua tempat', selected: !active),
            for (final option in spaces)
              PlantMenuItem(
                label: placeLabel(option),
                value: option.value,
                selected: option.value == _space,
              ),
          ],
          onSelected: (value) => setState(() => _space = value ?? ''),
          builder: (context, isOpen, toggle) => Semantics(
            button: true,
            expanded: isOpen,
            child: Material(
              color: active ? PlantColors.brandSoft : PlantColors.cream,
              shape: StadiumBorder(
                  side: BorderSide(
                color: active ? PlantColors.brandStrong : PlantColors.lineSoft,
                width: 1.5,
              )),
              child: InkWell(
                onTap: toggle,
                customBorder: const StadiumBorder(),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (active) ...[
                        const Icon(Icons.circle,
                            size: 7, color: PlantColors.brandStrong),
                        const SizedBox(width: 6),
                      ],
                      Text(
                          selected == null
                              ? 'Semua tempat'
                              : placeLabel(selected),
                          style: AppTheme.body(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: color)),
                      const SizedBox(width: 3),
                      Icon(
                          isOpen
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 15,
                          color: color),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _patches = widget.service.fetchPatches();
    widget.service.revision.addListener(_reload);
  }

  @override
  void didUpdateWidget(covariant _PatchList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.service.revision;
    final current = widget.service.revision;
    if (previous != current) {
      previous.removeListener(_reload);
      current.addListener(_reload);
      _reload();
    }
  }

  Future<void> _create() async {
    final patch = await Navigator.of(context).push<EcoPatch>(
      MaterialPageRoute(
          builder: (_) => EcoPatchFormPage(service: widget.service)),
    );
    if (mounted && patch != null) await _reload();
  }

  Future<void> _open(EcoPatch patch) async {
    final openCare = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => EcoPatchDetailPage(
                patchId: patch.id,
                canOpenSmartCare: widget.onOpenSmartCare != null,
                service: widget.service,
              )),
    );
    if (!mounted) return;
    if (openCare == true) widget.onOpenSmartCare?.call();
    await _reload();
  }

  Future<void> _reload() async {
    final request = widget.service.fetchPatches();
    setState(() {
      _patches = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder menampilkan keadaan gagal dan aksi coba lagi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EcoPatch>>(
      future: _patches,
      builder: (context, snapshot) {
        final patches = snapshot.data ?? const <EcoPatch>[];
        final query = _search.text.trim().toLowerCase();
        final visible = patches.where((patch) =>
            (_space.isEmpty || patch.spaceType == _space) &&
            (patch.name.toLowerCase().contains(query) ||
                patch.city.toLowerCase().contains(query)));
        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(
                    bottom: ModuleCreateAction.scrollClearance),
                children: [
                  EcoPatchHero(
                      patches: snapshot.hasError ? null : snapshot.data),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (patches.isNotEmpty && !snapshot.hasError)
                          _filters(),
                        if (snapshot.connectionState != ConnectionState.done &&
                            patches.isEmpty)
                          const Center(
                            child: CircularProgressIndicator(
                              semanticsLabel: 'Memuat daftar kebun',
                            ),
                          )
                        else if (snapshot.hasError)
                          _ListMessage(
                            message: 'Daftar kebun belum bisa dimuat.',
                            action: OutlinedButton(
                              onPressed: _reload,
                              child: const Text('Coba lagi'),
                            ),
                          )
                        else if (patches.isEmpty)
                          const _ListMessage(message: 'Kamu belum punya kebun.')
                        else if (visible.isEmpty)
                          _ListMessage(
                            message: 'Tidak ada kebun yang cocok.',
                            action: OutlinedButton(
                                onPressed: _clearFilters,
                                child: const Text('Reset filter')),
                          )
                        else
                          for (final patch in visible)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Semantics(
                                button: true,
                                child: InkWell(
                                  onTap: () => _open(patch),
                                  borderRadius: BorderRadius.circular(28),
                                  child: _PatchCard(patch: patch),
                                ),
                              ),
                            ),
                        if (snapshot.hasData && !snapshot.hasError)
                          EcoPatchSuggestions(
                              library: widget.service.library,
                              onReturn: _reload),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ModuleCreateAction(
              heroTag: 'my-ecopatch-create',
              tooltip: 'Tambah kebun',
              onPressed: _create,
            ),
          ],
        );
      },
    );
  }
}

class _ListMessage extends StatelessWidget {
  const _ListMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Text(message,
              textAlign: TextAlign.center,
              style: AppTheme.body(color: AppColors.inkMuted)),
          if (action case final button?) ...[
            const SizedBox(height: 12),
            button,
          ],
        ],
      ),
    );
  }
}

class _PatchCard extends StatelessWidget {
  const _PatchCard({required this.patch});

  final EcoPatch patch;

  @override
  Widget build(BuildContext context) {
    final space = patch.spaceType == 'indoor'
        ? 'Indoor'
        : PlantOptions.labelOf(PlantOptions.spaces, patch.spaceType);
    final sunlight =
        PlantOptions.labelOf(PlantOptions.sunlights, patch.sunlight);
    final meta =
        [space, patch.city, sunlight].where((value) => value.isNotEmpty);
    final size = patch.sizeM2;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Row(children: [
        EcoPatchPlaceArt(
            space: patch.spaceType,
            width: 64,
            statusCounts: patch.statusCounts),
        const SizedBox(width: 14),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(patch.name, style: AppTheme.heading(fontSize: 20)),
            if (meta.isNotEmpty || size != null) ...[
              const SizedBox(height: 4),
              Text(
                [
                  ...meta,
                  if (size != null) '${size % 1 == 0 ? size.toInt() : size} m²'
                ].join(' · '),
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
            ],
            if (patch.statusCounts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (final status in PatchPlant.statuses.entries)
                    if (patch.statusCounts[status.key] case final count?)
                      Chip(
                        label: Text('$count ${status.value.toLowerCase()}'),
                        visualDensity: VisualDensity.compact,
                        labelStyle: AppTheme.body(
                            fontSize: 11, color: PlantColors.brandStrong),
                        backgroundColor: PlantColors.brandSoft,
                        side: const BorderSide(color: PlantColors.lineSoft),
                      ),
                ],
              ),
            ],
            if (patch.goal.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(patch.goal,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body()),
            ],
          ],
        )),
      ]),
    );
  }
}
