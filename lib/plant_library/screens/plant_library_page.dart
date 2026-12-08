import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/state/plant_library_controller.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_card.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_menu.dart';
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

  Future<void> _openDetail(
    PlantLibraryController controller,
    Plant plant,
  ) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PlantDetailPage(
          plant: plant,
          service: controller.service,
        ),
      ),
    );

    if (!mounted || changed != true) return;
    await controller.load(refresh: true);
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
    await controller.load(refresh: true);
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
        ),
        const SizedBox(height: 12),
      ],
      if (controller.hasNext)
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

    if (controller.recommendationError != null) {
      return [
        PlantStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat rekomendasi',
          message: controller.recommendationError!,
          actionLabel: 'Coba lagi',
          onAction: () => controller.loadRecommendations(),
        ),
      ];
    }

    if (controller.patches.isEmpty) {
      return [
        const PlantStateView(
          icon: Icons.yard_outlined,
          title: 'Belum ada EcoPatch',
          message:
              'Buat EcoPatch terlebih dahulu di tab Patch untuk melihat rekomendasi tanaman yang paling cocok.',
        ),
      ];
    }

    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(),
        child: DropdownButtonFormField<int>(
          initialValue: controller.selectedPatchId,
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
                child: Text(patch.name),
              ),
          ],
          onChanged: (value) {
            if (value != null) controller.selectPatch(value);
          },
        ),
      ),
      const SizedBox(height: 12),
      if (controller.recommendations.isEmpty)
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
            onTap: () => _openDetail(controller, plant),
          ),
          const SizedBox(height: 12),
        ],
    ];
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Row(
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
                Text('Plant Library', style: AppTheme.heading(fontSize: 22)),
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
          if (isAdmin) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onCreatePressed,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ],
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
        color: PlantColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PlantColors.lineSoft, width: 1.5),
      ),
      child: Row(
        children: [
          for (final tab in PlantLibraryTab.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _PlantTabButton(
                  label: tab.label,
                  active: tab == current,
                  onTap: () => onSelect(tab),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlantTabButton extends StatelessWidget {
  const _PlantTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? Colors.white : PlantColors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          decoration: BoxDecoration(
            color: active ? PlantColors.brandStrong : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: PlantColors.brandStrong.withValues(alpha: 0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTheme.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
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
    required this.onResetAll,
  });

  final PlantLibraryController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final filter = controller.filter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          textInputAction: TextInputAction.search,
          style: AppTheme.body(fontSize: 14, color: PlantColors.ink),
          decoration: InputDecoration(
            hintText: 'Cari nama tanaman atau nama ilmiah...',
            hintStyle: AppTheme.body(fontSize: 13, color: PlantColors.muted),
            prefixIcon: const Icon(
              Icons.search,
              color: PlantColors.muted,
              size: 20,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: onClearSearch,
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: PlantColors.muted,
                    ),
                  ),
            filled: true,
            fillColor: PlantColors.cream,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: PlantColors.line,
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: PlantColors.line,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: PlantColors.brandStrong,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PlantFilterMenu(
                      label: filter.category.isEmpty
                          ? 'Semua kategori'
                          : PlantOptions.labelOf(
                              PlantOptions.categories,
                              filter.category,
                            ),
                      active: filter.category.isNotEmpty,
                      allLabel: 'Semua kategori',
                      options: PlantOptions.categories,
                      value: filter.category,
                      onChanged: (value) => controller.setFilter(
                        controller.filter.copyWith(category: value),
                      ),
                    ),
                    _PlantFilterMenu(
                      label: filter.sunlight.isEmpty
                          ? 'Semua cahaya'
                          : PlantOptions.labelOf(
                              PlantOptions.sunlights,
                              filter.sunlight,
                            ),
                      active: filter.sunlight.isNotEmpty,
                      allLabel: 'Semua cahaya',
                      options: PlantOptions.sunlights,
                      value: filter.sunlight,
                      onChanged: (value) => controller.setFilter(
                        controller.filter.copyWith(sunlight: value),
                      ),
                    ),
                    _PlantFilterMenu(
                      label: filter.difficulty.isEmpty
                          ? 'Semua tingkat'
                          : PlantOptions.labelOf(
                              PlantOptions.difficulties,
                              filter.difficulty,
                            ),
                      active: filter.difficulty.isNotEmpty,
                      allLabel: 'Semua tingkat',
                      options: PlantOptions.difficulties,
                      value: filter.difficulty,
                      onChanged: (value) => controller.setFilter(
                        controller.filter.copyWith(difficulty: value),
                      ),
                    ),
                    _PlantFilterMenu(
                      label: filter.indoorOutdoor.isEmpty
                          ? 'Semua penempatan'
                          : PlantOptions.labelOf(
                              PlantOptions.indoorOutdoors,
                              filter.indoorOutdoor,
                            ),
                      active: filter.indoorOutdoor.isNotEmpty,
                      allLabel: 'Semua penempatan',
                      options: PlantOptions.indoorOutdoors,
                      value: filter.indoorOutdoor,
                      onChanged: (value) => controller.setFilter(
                        controller.filter.copyWith(indoorOutdoor: value),
                      ),
                    ),
                    _PlantFilterMenu(
                      label: filter.space.isEmpty
                          ? 'Semua ruang'
                          : PlantOptions.labelOf(
                              PlantOptions.spaces,
                              filter.space,
                            ),
                      active: filter.space.isNotEmpty,
                      allLabel: 'Semua ruang',
                      options: PlantOptions.spaces,
                      value: filter.space,
                      onChanged: (value) => controller.setFilter(
                        controller.filter.copyWith(space: value),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 2),
            TextButton.icon(
              onPressed: onResetAll,
              style: TextButton.styleFrom(
                foregroundColor: PlantColors.muted,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
                side: const BorderSide(
                  color: PlantColors.lineSoft,
                  width: 1.5,
                ),
              ),
              icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
              label: const Text('Reset'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlantFilterMenu extends StatelessWidget {
  const _PlantFilterMenu({
    required this.label,
    required this.active,
    required this.allLabel,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool active;
  final String allLabel;
  final List<PlantOption> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = active ? PlantColors.brandStrong : PlantColors.muted;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PlantMenu(
        items: [
          PlantMenuItem(label: allLabel, selected: value.isEmpty),
          for (final option in options)
            PlantMenuItem(
              label: option.label,
              value: option.value,
              selected: value == option.value,
            ),
        ],
        onSelected: (selected) => onChanged(selected ?? ''),
        builder: (context, isOpen, toggle) => Material(
          color: active ? PlantColors.brandSoft : PlantColors.cream,
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? PlantColors.brandStrong : PlantColors.lineSoft,
              width: 1.5,
            ),
          ),
          child: InkWell(
            onTap: toggle,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (active) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: PlantColors.brandStrong,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppTheme.body(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    isOpen
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 15,
                    color: color,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
