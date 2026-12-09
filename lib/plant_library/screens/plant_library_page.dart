import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ecopatch_app/widgets/module_create_action.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_relogin.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/state/plant_library_controller.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_card.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_menu.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_state_view.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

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
    if (context.read<AuthProvider?>()?.user?.isStaff != true) return;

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

  void _applyFilter(PlantLibraryController controller, PlantFilter filter) {
    _debounce?.cancel();
    controller.setFilter(filter.copyWith(search: _searchController.text));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlantLibraryController>();
    final auth = context.watch<AuthProvider?>();
    final isAdmin = auth?.user?.isStaff ?? false;

    return Stack(
      children: [
        RefreshIndicator(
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
            padding: EdgeInsets.only(
                bottom: isAdmin ? ModuleCreateAction.scrollClearance : 32),
            children: [
              const _PlantHero(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                        onFilterChanged: (filter) =>
                            _applyFilter(controller, filter),
                        onResetAll: () => _resetAll(controller),
                      ),
                      const SizedBox(height: 14),
                      ..._buildCatalogBody(controller),
                    ] else
                      ..._buildRecommendationBody(controller, auth),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (isAdmin)
          ModuleCreateAction(
            heroTag: 'plant-library-create',
            tooltip: 'Tambah tanaman',
            onPressed: () => _openCreate(controller),
          ),
      ],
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

class _PlantHero extends StatelessWidget {
  const _PlantHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('plant-library-hero'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        border: SeedColors.heroBorder,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.52, 1],
          colors: [
            Color(0xFFCDEED6),
            Color(0xFFE3F5DC),
            Color(0xFFF1F0D3),
          ],
        ),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 640;
        final petakSize = wide ? 148.0 : 112.0;
        return Stack(
          children: [
            const Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(painter: _HeroDotsPainter()),
              ),
            ),
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x66FFD67A),
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 78,
              child: ExcludeSemantics(
                child: SvgPicture.asset(
                  'assets/plant_library/sprig.svg',
                  width: 34,
                ),
              ),
            ),
            Positioned(
              right: 10,
              top: 78,
              child: ExcludeSemantics(
                child: Transform.flip(
                  flipX: true,
                  child: SvgPicture.asset(
                    'assets/plant_library/sprig.svg',
                    width: 34,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  wide ? 80 : 35, 24, wide ? 80 : 35, petakSize + 8),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _EyebrowMark(),
                        const SizedBox(width: 8),
                        Flexible(
                            child: Text(
                          'PLANT LIBRARY',
                          style: AppTheme.body(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: PlantColors.brandStrong,
                          ).copyWith(letterSpacing: 1.4),
                        )),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Plant '),
                            TextSpan(
                              text: 'Library',
                              style: AppTheme.heading(
                                fontSize: wide ? 42 : 34,
                                fontWeight: FontWeight.w800,
                                color: PlantColors.ink,
                              ).copyWith(
                                decoration: TextDecoration.underline,
                                decorationColor: const Color(0xFFFFBD6B),
                                decorationThickness: 6,
                              ),
                            ),
                          ],
                        ),
                        style: AppTheme.heading(
                          fontSize: wide ? 42 : 34,
                          fontWeight: FontWeight.w800,
                          color: PlantColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(
                        'Cari tanaman yang pas dengan cahaya dan ruangmu.',
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          fontSize: 13,
                          height: 1.5,
                          color: PlantColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: Center(
                  child: SvgPicture.asset(
                    'assets/plant_library/petak.svg',
                    width: petakSize,
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _EyebrowMark extends StatelessWidget {
  const _EyebrowMark();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      height: 18,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _MarkSquare(Color(0xFF35C065))),
          Positioned(left: 10, top: 0, child: _MarkSquare(Color(0xFF5CCF82))),
          Positioned(left: 0, top: 10, child: _MarkSquare(Color(0xFF1F9142))),
          Positioned(left: 10, top: 10, child: _MarkSquare(Color(0xFFFF9D2E))),
        ],
      ),
    );
  }
}

class _MarkSquare extends StatelessWidget {
  const _MarkSquare(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2.5),
      ),
    );
  }
}

class _HeroDotsPainter extends CustomPainter {
  const _HeroDotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x332FBF5C);
    const spacing = 22.0;
    for (double x = 0; x <= size.width; x += spacing) {
      for (double y = 0; y <= size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    required this.onResetAll,
    required this.onFilterChanged,
  });

  final PlantLibraryController controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onResetAll;
  final ValueChanged<PlantFilter> onFilterChanged;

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
                      onChanged: (value) => onFilterChanged(
                        controller.filter.copyWith(category: value),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      onChanged: (value) => onFilterChanged(
                        controller.filter.copyWith(sunlight: value),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      onChanged: (value) => onFilterChanged(
                        controller.filter.copyWith(difficulty: value),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      onChanged: (value) => onFilterChanged(
                        controller.filter.copyWith(indoorOutdoor: value),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                      onChanged: (value) => onFilterChanged(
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

    return PlantMenu(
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
      builder: (context, isOpen, toggle) => Semantics(
        button: true,
        expanded: isOpen,
        child: Material(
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
