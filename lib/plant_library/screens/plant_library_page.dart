import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_relogin.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/state/plant_library_controller.dart';
import 'package:ecopatch_app/plant_library/widgets/add_to_patch_sheet.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_card.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_state_view.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Halaman utama Plant Library: katalog, pencarian, filter, rekomendasi,
/// dan CRUD master data khusus admin (`is_staff`).
class PlantLibraryPage extends StatelessWidget {
  const PlantLibraryPage({super.key, this.controller});

  /// Dipakai test untuk menyuntikkan controller dengan klien palsu.
  final PlantLibraryController? controller;

  @override
  Widget build(BuildContext context) {
    final injected = controller;
    if (injected != null) {
      return ChangeNotifierProvider.value(
        value: injected,
        child: const _AuthReload(child: _PlantLibraryView()),
      );
    }

    final auth = context.read<AuthProvider?>();
    return ChangeNotifierProvider(
      create: (_) => PlantLibraryController(
        service: PlantService(client: auth?.client),
      )..load(),
      child: const _AuthReload(child: _PlantLibraryView()),
    );
  }
}

/// Memuat ulang state rekomendasi saat akun login atau logout.
class _AuthReload extends StatefulWidget {
  const _AuthReload({required this.child});

  final Widget child;

  @override
  State<_AuthReload> createState() => _AuthReloadState();
}

class _AuthReloadState extends State<_AuthReload> {
  String? _lastToken;
  bool _first = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = Provider.of<AuthProvider?>(context)?.token;
    if (_first) {
      _first = false;
      _lastToken = token;
      return;
    }
    if (token == _lastToken) return;
    _lastToken = token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PlantLibraryController>().onAuthChanged();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PlantLibraryView extends StatefulWidget {
  const _PlantLibraryView();

  @override
  State<_PlantLibraryView> createState() => _PlantLibraryViewState();
}

class _PlantLibraryViewState extends State<_PlantLibraryView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _relogging = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<PlantLibraryController>().setSearch(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<PlantLibraryController>().setSearch('');
  }

  void _resetAll(PlantLibraryController controller) {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    controller.resetFilters();
  }

  Future<void> _relogin(PlantLibraryController controller) async {
    if (_relogging) return;
    _relogging = true;
    try {
      final signedIn = await reloginForPlantLibrary(context);
      if (mounted && signedIn && controller.recommendationAuthExpired) {
        await controller.loadRecommendations();
      }
    } finally {
      _relogging = false;
    }
  }

  Future<void> _openDetail(
    PlantLibraryController controller,
    Plant plant, {
    int? initialPatchId,
  }) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PlantDetailPage(
          plant: plant,
          service: controller.service,
          onUnavailable: () => controller.removeUnavailablePlant(plant.id),
          initialPatchId: initialPatchId,
        ),
      ),
    );

    if (!mounted || changed != true) return;
    await controller.refreshAfterMutation();
  }

  Future<void> _openCreate(PlantLibraryController controller) async {
    final created = await Navigator.of(context).push<Plant>(
      MaterialPageRoute<Plant>(
        builder: (_) => PlantFormPage(service: controller.service),
      ),
    );
    if (!mounted || created == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${created.name} ditambahkan ke Plant Library.')),
    );
    await controller.refreshAfterMutation();
  }

  Future<void> _openFilterSheet(PlantLibraryController controller) async {
    final updated = await showModalBottomSheet<PlantFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _FilterSheet(initial: controller.filter),
    );
    if (!mounted || updated == null) return;
    _debounce?.cancel();
    await controller
        .setFilter(updated.copyWith(search: _searchController.text));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlantLibraryController>();
    final auth = context.watch<AuthProvider?>();
    final isAdmin = auth?.user?.isStaff ?? false;

    return RefreshIndicator(
      color: AppColors.brand600,
      onRefresh: () async {
        if (controller.tab == PlantLibraryTab.catalog) {
          await controller.load(refresh: true);
        } else {
          await controller.loadRecommendations();
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _HeaderCard(
            isAdmin: isAdmin,
            onCreatePressed: () => _openCreate(controller),
          ),
          const SizedBox(height: 12),
          _TabSwitcher(
            current: controller.tab,
            onSelect: controller.setTab,
          ),
          const SizedBox(height: 12),
          if (controller.tab == PlantLibraryTab.catalog) ...[
            _SearchAndFilters(
              controller: controller,
              searchController: _searchController,
              onSearchChanged: _onSearchChanged,
              onClearSearch: _clearSearch,
              onOpenFilterSheet: () => _openFilterSheet(controller),
              onResetAll: () => _resetAll(controller),
            ),
            const SizedBox(height: 14),
            ..._buildCatalogBody(controller),
          ] else
            ..._buildRecommendationBody(controller, auth),
        ],
      ),
    );
  }

  List<Widget> _buildCatalogBody(PlantLibraryController controller) {
    if (controller.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.brand600),
          ),
        ),
      ];
    }

    if (controller.error != null && controller.plants.isEmpty) {
      return [
        PlantStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat tanaman',
          message: controller.error!,
          actionLabel: 'Coba lagi',
          onAction: () => controller.load(),
        ),
      ];
    }

    if (controller.plants.isEmpty) {
      return [
        PlantStateView(
          icon: Icons.search_off_outlined,
          title: 'Tanaman tidak ditemukan',
          message: controller.filter.isEmpty
              ? 'Belum ada data tanaman di katalog.'
              : 'Tidak ada tanaman yang cocok dengan pencarian atau filter.',
          actionLabel:
              controller.filter.isEmpty ? 'Muat ulang' : 'Reset filter',
          onAction: controller.filter.isEmpty
              ? () => controller.load()
              : () => _resetAll(controller),
        ),
      ];
    }

    return [
      if (controller.error != null && !controller.isLoadMoreError) ...[
        _InlineErrorBanner(
          message: controller.error!,
          onRetry: () => controller.load(refresh: true),
        ),
        const SizedBox(height: 12),
      ],
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          '${controller.total} tanaman tersedia',
          style: AppTheme.body(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
      ),
      for (final plant in controller.plants) ...[
        PlantCard(
          plant: plant,
          onTap: () => _openDetail(controller, plant),
          onAddToPatch: () =>
              showAddToPatch(context, plant, controller.service),
        ),
        const SizedBox(height: 12),
      ],
      if (controller.error != null && controller.isLoadMoreError) ...[
        _InlineErrorBanner(
          message: controller.error!,
          onRetry: controller.loadMore,
        ),
        const SizedBox(height: 12),
      ],
      if (controller.hasNext &&
          !(controller.error != null && controller.isLoadMoreError))
        Center(
          child: controller.isLoadingMore
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(color: AppColors.brand600),
                )
              : OutlinedButton(
                  onPressed: controller.loadMore,
                  child: const Text('Muat lebih banyak'),
                ),
        ),
    ];
  }

  List<Widget> _buildRecommendationBody(
    PlantLibraryController controller,
    AuthProvider? auth,
  ) {
    final isLoggedIn = auth?.isLoggedIn ??
        (controller.service.token != null &&
            controller.service.token!.isNotEmpty);

    if (!isLoggedIn) {
      return [
        PlantStateView(
          icon: Icons.lock_outline,
          title: 'Masuk untuk rekomendasi personal',
          message:
              'Rekomendasi tanaman disesuaikan dengan kondisi ruang dan cahaya EcoPatch milikmu.',
          actionLabel: 'Masuk',
          onAction: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            );
          },
        ),
      ];
    }

    if (controller.isLoadingRecommendations) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.brand600),
          ),
        ),
      ];
    }

    if (controller.recommendationAuthExpired) {
      return [
        PlantStateView(
          icon: Icons.lock_outline,
          title: 'Sesi telah berakhir',
          message: (controller.patchError ?? controller.recommendationError)!,
          actionLabel: 'Masuk ulang',
          onAction: () => _relogin(controller),
        ),
      ];
    }

    if (controller.patchError != null) {
      return [
        PlantStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat daftar EcoPatch',
          message: controller.patchError!,
          actionLabel: 'Coba lagi',
          onAction: controller.loadRecommendations,
        ),
      ];
    }

    if (controller.patches.isEmpty) {
      return [
        const PlantStateView(
          icon: Icons.yard_outlined,
          title: 'Belum ada EcoPatch',
          message:
              'Buat EcoPatch dulu di tab Patch untuk melihat rekomendasi tanaman yang paling cocok.',
        ),
      ];
    }

    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(),
        child: DropdownButtonFormField<int>(
          key: ValueKey(controller.selectedPatchId),
          initialValue: controller.selectedPatchId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Rekomendasi untuk EcoPatch',
            filled: true,
            fillColor: AppColors.sideBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          items: [
            for (final patch in controller.patches)
              DropdownMenuItem<int>(
                value: patch.id,
                child: Text(patch.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) controller.selectPatch(value);
          },
        ),
      ),
      const SizedBox(height: 12),
      if (controller.recommendationError != null)
        PlantStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat rekomendasi',
          message: controller.recommendationError!,
          actionLabel: 'Coba lagi',
          onAction: controller.loadRecommendations,
        )
      else if (controller.recommendations.isEmpty)
        const PlantStateView(
          icon: Icons.eco_outlined,
          title: 'Belum ada rekomendasi cocok',
          message:
              'Coba ubah kondisi ruang EcoPatch atau jelajahi semua tanaman.',
        )
      else
        for (final plant in controller.recommendations) ...[
          PlantCard(
            plant: plant,
            onTap: () => _openDetail(
              controller,
              plant,
              initialPatchId: controller.selectedPatchId,
            ),
            onAddToPatch: () => showAddToPatch(
              context,
              plant,
              controller.service,
              initialPatchId: controller.selectedPatchId,
            ),
          ),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.isAdmin,
    required this.onCreatePressed,
  });

  final bool isAdmin;
  final VoidCallback onCreatePressed;

  @override
  Widget build(BuildContext context) {
    final addButton = FilledButton.icon(
      onPressed: onCreatePressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
      ),
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Tambah'),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = isAdmin && constraints.maxWidth < 300;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brand300,
                      shape: BoxShape.circle,
                    ),
                    child: const ModuleIcon(EcoModule.plantLibrary, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Plant Library',
                            style: AppTheme.heading(fontSize: 22)),
                        const SizedBox(height: 2),
                        Text(
                          'Cari tanaman yang pas untuk ruang dan cahaya kebunmu.',
                          style: AppTheme.body(
                            fontSize: 12.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isAdmin && !compact) ...[
                    const SizedBox(width: 8),
                    addButton,
                  ],
                ],
              ),
              if (compact) ...[
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: addButton),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  const _TabSwitcher({required this.current, required this.onSelect});

  final PlantLibraryTab current;
  final ValueChanged<PlantLibraryTab> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (final tab in PlantLibraryTab.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: current == tab,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: current == tab
                        ? AppColors.brand600
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: ValueKey(tab),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => onSelect(tab),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: current == tab
                                ? Colors.white
                                : AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchAndFilters extends StatelessWidget {
  const _SearchAndFilters({
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onOpenFilterSheet,
    required this.onResetAll,
  });

  final PlantLibraryController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onOpenFilterSheet;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final filter = controller.filter;
    final activeCount = filter.activeFilterCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Cari nama tanaman atau nama ilmiah...',
            prefixIcon: const Icon(Icons.search, color: AppColors.inkMuted),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: onClearSearch,
                    icon: const Icon(Icons.close),
                  )
                : null,
            filled: true,
            fillColor: AppColors.surface200,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide:
                  const BorderSide(color: AppColors.brand600, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.tune, size: 17),
                label: Text(
                  activeCount > 0 ? 'Filter ($activeCount)' : 'Filter',
                ),
                backgroundColor:
                    activeCount > 0 ? AppColors.brand300 : AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onPressed: onOpenFilterSheet,
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Cahaya penuh'),
                selected: filter.sunlight == 'full',
                selectedColor: AppColors.brand300,
                backgroundColor: AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onSelected: (_) => controller.toggleSunlight('full'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Teduh'),
                selected: filter.sunlight == 'shade',
                selectedColor: AppColors.brand300,
                backgroundColor: AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onSelected: (_) => controller.toggleSunlight('shade'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Mudah dirawat'),
                selected: filter.difficulty == 'easy',
                selectedColor: AppColors.brand300,
                backgroundColor: AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onSelected: (_) => controller.toggleDifficulty('easy'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Indoor'),
                selected: filter.indoorOutdoor == 'indoor',
                selectedColor: AppColors.brand300,
                backgroundColor: AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onSelected: (_) => controller.toggleIndoorOutdoor('indoor'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Outdoor'),
                selected: filter.indoorOutdoor == 'outdoor',
                selectedColor: AppColors.brand300,
                backgroundColor: AppColors.surface200,
                side: const BorderSide(color: AppColors.border),
                onSelected: (_) => controller.toggleIndoorOutdoor('outdoor'),
              ),
              if (!filter.isEmpty) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onResetAll,
                  child: const Text('Reset'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final PlantFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PlantFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Filter Tanaman',
                      style: AppTheme.heading(fontSize: 22)),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _draft = PlantFilter(search: _draft.search);
                    });
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _FilterGroup(
              title: 'Kategori',
              options: PlantOptions.categories,
              selected: _draft.category,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(category: v)),
            ),
            _FilterGroup(
              title: 'Sinar Matahari',
              options: PlantOptions.sunlights,
              selected: _draft.sunlight,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(sunlight: v)),
            ),
            _FilterGroup(
              title: 'Tingkat Kesulitan',
              options: PlantOptions.difficulties,
              selected: _draft.difficulty,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(difficulty: v)),
            ),
            _FilterGroup(
              title: 'Penempatan',
              options: PlantOptions.indoorOutdoors,
              selected: _draft.indoorOutdoor,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(indoorOutdoor: v)),
            ),
            _FilterGroup(
              title: 'Kebutuhan Ruang',
              options: PlantOptions.spaces,
              selected: _draft.space,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(space: v)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_draft),
                child: const Text('Terapkan Filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterGroup extends StatelessWidget {
  const _FilterGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<PlantOption> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.body(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option.label),
                  selected: selected == option.value,
                  selectedColor: AppColors.brand300,
                  backgroundColor: AppColors.sideBackground,
                  side: const BorderSide(color: AppColors.border),
                  onSelected: (isSelected) {
                    onChanged(isSelected ? option.value : '');
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
