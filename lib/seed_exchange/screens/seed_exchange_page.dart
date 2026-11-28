import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_detail_page.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_form_page.dart';
import 'package:ecopatch_app/seed_exchange/state/seed_exchange_controller.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_card.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Halaman list Seed Exchange dengan pencarian dan filter.
class SeedExchangePage extends StatelessWidget {
  const SeedExchangePage({super.key, this.controller});

  /// Dipakai test untuk menyuntikkan controller dengan klien palsu.
  final SeedExchangeController? controller;

  @override
  Widget build(BuildContext context) {
    final injected = controller;
    if (injected != null) {
      return ChangeNotifierProvider.value(
        value: injected,
        child: const _SeedExchangeView(),
      );
    }

    return ChangeNotifierProvider(
      create: (_) => SeedExchangeController()..load(),
      child: const _SeedExchangeView(),
    );
  }
}

class _SeedExchangeView extends StatefulWidget {
  const _SeedExchangeView();

  @override
  State<_SeedExchangeView> createState() => _SeedExchangeViewState();
}

class _SeedExchangeViewState extends State<_SeedExchangeView> {
  static final List<SeedExchangeOption> _cityOptions = [
    for (final city in SeedExchangeOptions.cities)
      SeedExchangeOption(city, city),
  ];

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
      context.read<SeedExchangeController>().setSearch(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<SeedExchangeController>().setSearch('');
  }

  void _resetAll(SeedExchangeController controller) {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    controller.resetFilters();
  }

  Future<void> _openDetail(
    SeedExchangeController controller,
    SeedExchange listing,
  ) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SeedExchangeDetailPage(
          listing: listing,
          service: controller.service,
        ),
      ),
    );

    if (!mounted || changed != true) return;
    await controller.load(refresh: true);
  }

  Future<void> _openCreate(SeedExchangeController controller) async {
    if (controller.service.token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamu perlu masuk dulu untuk membuat listing.'),
        ),
      );
      return;
    }

    final created = await Navigator.of(context).push<SeedExchange>(
      MaterialPageRoute<SeedExchange>(
        builder: (_) => SeedExchangeFormPage(service: controller.service),
      ),
    );

    if (!mounted || created == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Listing berhasil dibuat.')),
    );
    // Web mengarahkan pembuat listing ke tab Listing Saya.
    await controller.setTab(SeedExchangeTab.mine, force: true);
  }

  Future<void> _pickOption({
    required String title,
    required String allLabel,
    required List<SeedExchangeOption> options,
    required String? selected,
    required ValueChanged<String?> onChanged,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _OptionSheet(
        title: title,
        allLabel: allLabel,
        options: options,
        selected: selected,
      ),
    );

    if (result == null) return;
    onChanged(result.isEmpty ? null : result);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SeedExchangeController>();
    final filter = controller.filter;

    return RefreshIndicator(
      color: AppColors.brand600,
      onRefresh: () => controller.load(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          _Header(
            total: controller.totalFor(SeedExchangeTab.browse) ?? 0,
            onCreate: () => _openCreate(controller),
          ),
          const SizedBox(height: 14),
          _SearchField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterButton(
                        label: filter.itemType == null
                            ? 'Semua jenis'
                            : SeedExchangeOptions.labelOf(
                                SeedExchangeOptions.itemTypes,
                                filter.itemType!,
                              ),
                        active: filter.itemType != null,
                        onTap: () => _pickOption(
                          title: 'Jenis listing',
                          allLabel: 'Semua jenis',
                          options: SeedExchangeOptions.itemTypes,
                          selected: filter.itemType,
                          onChanged: controller.setItemType,
                        ),
                      ),
                      _FilterButton(
                        label: filter.city ?? 'Semua kota',
                        active: filter.city != null,
                        onTap: () => _pickOption(
                          title: 'Kota',
                          allLabel: 'Semua kota',
                          options: _cityOptions,
                          selected: filter.city,
                          onChanged: controller.setCity,
                        ),
                      ),
                      _FilterButton(
                        label: filter.transactionType == null
                            ? 'Semua transaksi'
                            : SeedExchangeOptions.labelOf(
                                SeedExchangeOptions.transactionTypes,
                                filter.transactionType!,
                              ),
                        active: filter.transactionType != null,
                        onTap: () => _pickOption(
                          title: 'Jenis transaksi',
                          allLabel: 'Semua transaksi',
                          options: SeedExchangeOptions.transactionTypes,
                          selected: filter.transactionType,
                          onChanged: controller.setTransactionType,
                        ),
                      ),
                      _FilterButton(
                        label: filter.status == null
                            ? 'Semua status'
                            : SeedExchangeOptions.labelOf(
                                SeedExchangeOptions.statuses,
                                filter.status!,
                              ),
                        active: filter.status != null,
                        onTap: () => _pickOption(
                          title: 'Status listing',
                          allLabel: 'Semua status',
                          options: SeedExchangeOptions.statuses,
                          selected: filter.status,
                          onChanged: controller.setStatus,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 2),
              TextButton.icon(
                onPressed: () => _resetAll(controller),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _TabBar(
            active: controller.tab,
            counts: {
              SeedExchangeTab.mine: controller.totalFor(SeedExchangeTab.mine),
              SeedExchangeTab.bookings: controller.bookedCount,
              SeedExchangeTab.browse:
                  controller.totalFor(SeedExchangeTab.browse),
            },
            onSelected: (tab) => controller.setTab(tab),
          ),
          const SizedBox(height: 16),
          if (controller.error != null && controller.listings.isNotEmpty) ...[
            _ErrorBanner(
              message: controller.error!,
              onRetry: controller.retry,
            ),
            const SizedBox(height: 12),
          ],
          if (controller.isLoading)
            const _LoadingCard()
          else if (controller.error != null && controller.listings.isEmpty)
            _ErrorCard(message: controller.error!, onRetry: controller.retry)
          else if (controller.listings.isEmpty)
            _EmptyState(
              tab: controller.tab,
              filtered: filter.hasActiveFilters,
              needsLogin: controller.service.token == null,
              onCreate: () => _openCreate(controller),
              onReset: () => _resetAll(controller),
              onBrowse: () => controller.setTab(SeedExchangeTab.browse),
            )
          else ...[
            _SectionHeader(tab: controller.tab, total: controller.total),
            const SizedBox(height: 12),
            for (final listing in controller.listings) ...[
              SeedExchangeCard(
                listing: listing,
                onTap: () => _openDetail(controller, listing),
              ),
              const SizedBox(height: 12),
            ],
            if (controller.isLoadingMore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.brand600,
                    ),
                  ),
                ),
              )
            else if (controller.hasNext)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: controller.loadMore,
                  icon: const Icon(Icons.expand_more, size: 18),
                  label: const Text('Muat lebih banyak'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.total, required this.onCreate});

  final int total;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF35C368), Color(0xFF157A3C)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -36,
              top: -54,
              child: _HeroBubble(size: 148, opacity: 0.14),
            ),
            const Positioned(
              right: 96,
              bottom: -64,
              child: _HeroBubble(size: 118, opacity: 0.08),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const ModuleIcon(
                          EcoModule.seedExchange,
                          size: 26,
                          onBrand: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Seed Exchange',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.heading(
                                fontSize: 24,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Bibit, stek & biji dari tetangga',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFD166),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  total > 0
                                      ? '$total listing tersedia'
                                      : 'Belum ada listing',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: onCreate,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.brand600,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          minimumSize: const Size(0, 38),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: AppTheme.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Buat Listing'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBubble extends StatelessWidget {
  const _HeroBubble({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTheme.body(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Cari tanaman, judul, atau deskripsi...',
        hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.brand600,
          size: 22,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.inkMuted,
                ),
              ),
        filled: true,
        fillColor: AppColors.surface200,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.brand500, width: 1.5),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.brand600 : AppColors.inkMuted;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: active ? AppColors.brand300 : AppColors.surface200,
        shape: StadiumBorder(
          side: BorderSide(
            color: active ? AppColors.brand500 : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (active) ...[
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppColors.brand600,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: AppTheme.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(Icons.keyboard_arrow_down, size: 15, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.active,
    required this.counts,
    required this.onSelected,
  });

  final SeedExchangeTab active;
  final Map<SeedExchangeTab, int?> counts;
  final ValueChanged<SeedExchangeTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (final tab in SeedExchangeTab.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _TabButton(
                  label: tab.label,
                  count: counts[tab],
                  active: tab == active,
                  onTap: () => onSelected(tab),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? Colors.white : AppColors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          decoration: BoxDecoration(
            color: active ? AppColors.brand600 : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.brand600.withValues(alpha: 0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white.withValues(alpha: 0.22)
                        : AppColors.surface300,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: AppTheme.body(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.inkMuted,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionSheet extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.allLabel,
    required this.options,
    required this.selected,
  });

  final String title;
  final String allLabel;
  final List<SeedExchangeOption> options;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(title, style: AppTheme.heading(fontSize: 20)),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  _OptionTile(
                    label: allLabel,
                    selected: selected == null,
                    onTap: () => Navigator.pop(context, ''),
                  ),
                  for (final option in options)
                    _OptionTile(
                      label: option.label,
                      selected: selected == option.value,
                      onTap: () => Navigator.pop(context, option.value),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        label,
        style: AppTheme.body(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check, color: AppColors.brand600, size: 20)
          : null,
      onTap: onTap,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.tab, required this.total});

  final SeedExchangeTab tab;
  final int total;

  @override
  Widget build(BuildContext context) {
    final (title, countLabel) = switch (tab) {
      SeedExchangeTab.browse => (
          'Jelajahi Listing',
          '$total listing ditemukan'
        ),
      SeedExchangeTab.mine => ('Listing Saya', '$total listing'),
      SeedExchangeTab.bookings => ('Booking Saya', '$total booking'),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.heading(fontSize: 20),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surface200,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            countLabel,
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: AppColors.brand600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Memuat listing...',
            style: AppTheme.body(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 34, color: AppColors.inkMuted),
          const SizedBox(height: 12),
          Text('Gagal memuat listing', style: AppTheme.heading(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.tab,
    required this.filtered,
    required this.needsLogin,
    required this.onCreate,
    required this.onReset,
    required this.onBrowse,
  });

  final SeedExchangeTab tab;
  final bool filtered;
  final bool needsLogin;
  final VoidCallback onCreate;
  final VoidCallback onReset;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (tab) {
      SeedExchangeTab.browse => (
          'Belum ada listing yang cocok.',
          filtered
              ? 'Coba ubah filter di atas, atau jadilah yang pertama berbagi bibit.'
              : 'Belum ada listing dari tetangga. Yuk, jadi yang pertama berbagi bibit.',
        ),
      SeedExchangeTab.mine => (
          'Belum ada listing yang cocok.',
          needsLogin
              ? 'Masuk dulu untuk melihat listing yang kamu buat, atau ubah filter di atas.'
              : 'Bagikan bibit atau tanaman berlebihmu, atau ubah filter di atas.',
        ),
      SeedExchangeTab.bookings => (
          'Belum ada booking yang cocok.',
          'Jelajahi listing orang lain dan booking yang menarik, atau ubah filter di atas.',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.brand300,
              shape: BoxShape.circle,
            ),
            child: const ModuleIcon(EcoModule.seedExchange, size: 32),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.heading(fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 16),
          if (tab == SeedExchangeTab.bookings)
            FilledButton.icon(
              onPressed: onBrowse,
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text('Jelajahi Listing'),
            )
          else if (tab == SeedExchangeTab.browse && filtered)
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Hapus filter'),
            )
          else
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Buat Listing'),
            ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE5CB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            size: 18,
            color: Color(0xFF9A4A12),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(
                fontSize: 12.5,
                color: const Color(0xFF9A4A12),
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
