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
    final created = await Navigator.of(context).push<SeedExchange>(
      MaterialPageRoute<SeedExchange>(
        builder: (_) => SeedExchangeFormPage(service: controller.service),
      ),
    );

    if (!mounted || created == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Listing berhasil dibuat.')),
    );
    await controller.load(refresh: true);
  }

  Future<void> _pickOption({
    required String title,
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
          const _Header(),
          if (controller.service.token != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openCreate(controller),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat listing'),
              ),
            ),
          ],
          const SizedBox(height: 16),
          _SearchField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterButton(
                  label: filter.itemType == null
                      ? 'Jenis'
                      : SeedExchangeOptions.labelOf(
                          SeedExchangeOptions.itemTypes,
                          filter.itemType!,
                        ),
                  active: filter.itemType != null,
                  onTap: () => _pickOption(
                    title: 'Jenis listing',
                    options: SeedExchangeOptions.itemTypes,
                    selected: filter.itemType,
                    onChanged: controller.setItemType,
                  ),
                ),
                _FilterButton(
                  label: filter.city ?? 'Kota',
                  active: filter.city != null,
                  onTap: () => _pickOption(
                    title: 'Kota',
                    options: _cityOptions,
                    selected: filter.city,
                    onChanged: controller.setCity,
                  ),
                ),
                _FilterButton(
                  label: filter.transactionType == null
                      ? 'Transaksi'
                      : SeedExchangeOptions.labelOf(
                          SeedExchangeOptions.transactionTypes,
                          filter.transactionType!,
                        ),
                  active: filter.transactionType != null,
                  onTap: () => _pickOption(
                    title: 'Jenis transaksi',
                    options: SeedExchangeOptions.transactionTypes,
                    selected: filter.transactionType,
                    onChanged: controller.setTransactionType,
                  ),
                ),
                _FilterButton(
                  label: filter.status == null
                      ? 'Status'
                      : SeedExchangeOptions.labelOf(
                          SeedExchangeOptions.statuses,
                          filter.status!,
                        ),
                  active: filter.status != null,
                  onTap: () => _pickOption(
                    title: 'Status listing',
                    options: SeedExchangeOptions.statuses,
                    selected: filter.status,
                    onChanged: controller.setStatus,
                  ),
                ),
                if (filter.hasActiveFilters) ...[
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: () => _resetAll(controller),
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                    label: const Text('Reset'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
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
            _EmptyCard(
              filtered: filter.hasActiveFilters,
              onReset: () => _resetAll(controller),
            )
          else ...[
            _ResultHeader(total: controller.total),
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
              OutlinedButton(
                onPressed: controller.loadMore,
                child: const Text('Muat lebih banyak'),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.brand300,
                  shape: BoxShape.circle,
                ),
                child: const ModuleIcon(EcoModule.seedExchange, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Seed Exchange',
                        style: AppTheme.heading(fontSize: 22)),
                    Text(
                      'EcoPatch',
                      style: AppTheme.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brand600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Tukar bibit dengan tetangga',
            style: AppTheme.heading(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            'Temukan bibit, stek, dan biji untuk ditukar atau dibagikan bersama tetangga.',
            style: AppTheme.body(color: AppColors.inkMuted),
          ),
        ],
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (active) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.brand600,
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
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down, size: 16, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionSheet extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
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
                    label: 'Semua',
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

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$total listing',
          style: AppTheme.body(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        Text(
          'Terbaru',
          style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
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

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.filtered, required this.onReset});

  final bool filtered;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          const ModuleIcon(EcoModule.seedExchange, size: 44),
          const SizedBox(height: 12),
          Text('Belum ada listing', style: AppTheme.heading(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Coba kata kunci atau filter lain.'
                : 'Belum ada yang berbagi bibit di sini. Cek lagi nanti.',
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
          ),
          if (filtered) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Hapus filter'),
            ),
          ],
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
