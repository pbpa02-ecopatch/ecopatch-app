import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_detail_page.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_form_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/state/seed_exchange_controller.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_error_banner.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_card.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_hero.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_menu.dart';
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
        child: const _AuthReload(child: _SeedExchangeView()),
      );
    }

    // Memakai klien bersama milik AuthProvider supaya token ikut terkirim.
    final auth = context.read<AuthProvider?>();
    return ChangeNotifierProvider(
      create: (_) => SeedExchangeController(
        service: SeedExchangeService(client: auth?.client),
      )..load(),
      child: const _AuthReload(child: _SeedExchangeView()),
    );
  }
}

/// Memuat ulang listing saat akun berganti (login atau logout).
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
    // Setelah frame ini selesai, supaya notifyListeners tidak terjadi saat build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<SeedExchangeController>();
      // Booking hanya milik sesi akun aktif; jangan dibawa ke akun berikutnya.
      controller.service.clearBookings();
      controller.load(refresh: true);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Isi layar: hero, pencarian, filter, tab, lalu daftar listing.
///
/// Membaca [SeedExchangeController] dari Provider; widget ini hanya memegang
/// state lokal untuk kolom pencarian.
class _SeedExchangeView extends StatefulWidget {
  const _SeedExchangeView();

  @override
  State<_SeedExchangeView> createState() => _SeedExchangeViewState();
}

class _SeedExchangeViewState extends State<_SeedExchangeView> {
  /// Kota untuk menu filter, dibentuk sekali dari [SeedExchangeOptions.cities].
  static final List<SeedExchangeOption> _cityOptions = [
    for (final city in SeedExchangeOptions.cities)
      SeedExchangeOption(city, city),
  ];

  final TextEditingController _searchController = TextEditingController();

  /// Penunda pencarian agar API tidak dipanggil di setiap ketukan huruf.
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Perbarui ikon hapus lalu kirim pencarian ke controller setelah jeda 400 ms.
  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<SeedExchangeController>().setSearch(value);
    });
  }

  /// Kosongkan kolom pencarian dan muat ulang tanpa kata kunci.
  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<SeedExchangeController>().setSearch('');
  }

  /// Hapus pencarian dan semua filter sekaligus.
  void _resetAll(SeedExchangeController controller) {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    controller.resetFilters();
  }

  /// Buka detail listing; bila ada perubahan (booking, edit, hapus), muat ulang list.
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

  /// Tamu diarahkan ke layar masuk; tanpa [AuthProvider] (misalnya di test)
  /// cukup tampilkan pesan seperti sebelumnya.
  Future<bool> _promptLogin(String message) async {
    final auth = context.read<AuthProvider?>();
    if (auth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return false;
    }
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    return result == true;
  }

  /// Buka form listing baru. Tamu diminta masuk dulu; setelah berhasil dibuat
  /// pengguna dipindah ke tab Listing Saya.
  Future<void> _openCreate(SeedExchangeController controller) async {
    if (controller.service.token == null) {
      final loggedIn = await _promptLogin(
        'Kamu perlu masuk dulu untuk membuat listing.',
      );
      if (!mounted || !loggedIn) return;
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

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SeedExchangeController>();
    final filter = controller.filter;

    return Container(
      decoration: const BoxDecoration(gradient: SeedColors.sheetGradient),
      child: Stack(
        children: [
          RefreshIndicator(
            color: SeedColors.brandStrong,
            onRefresh: () => controller.load(refresh: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang ekstra di bawah agar kartu terakhir tidak tertutup tombol.
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                SeedExchangeHero(
                  onCreate: () => _openCreate(controller),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                                    items: [
                                      SeedMenuItem(
                                        label: 'Semua jenis',
                                        selected: filter.itemType == null,
                                      ),
                                      for (final option
                                          in SeedExchangeOptions.itemTypes)
                                        SeedMenuItem(
                                          label: option.label,
                                          value: option.value,
                                          selected:
                                              filter.itemType == option.value,
                                        ),
                                    ],
                                    onSelected: controller.setItemType,
                                  ),
                                  _FilterButton(
                                    label: filter.city ?? 'Semua kota',
                                    active: filter.city != null,
                                    items: [
                                      SeedMenuItem(
                                        label: 'Semua kota',
                                        selected: filter.city == null,
                                      ),
                                      for (final option in _cityOptions)
                                        SeedMenuItem(
                                          label: option.label,
                                          value: option.value,
                                          selected: filter.city == option.value,
                                        ),
                                    ],
                                    onSelected: controller.setCity,
                                  ),
                                  _FilterButton(
                                    label: filter.transactionType == null
                                        ? 'Semua transaksi'
                                        : SeedExchangeOptions.labelOf(
                                            SeedExchangeOptions
                                                .transactionTypes,
                                            filter.transactionType!,
                                          ),
                                    active: filter.transactionType != null,
                                    items: [
                                      SeedMenuItem(
                                        label: 'Semua transaksi',
                                        selected:
                                            filter.transactionType == null,
                                      ),
                                      for (final option in SeedExchangeOptions
                                          .transactionTypes)
                                        SeedMenuItem(
                                          label: option.label,
                                          value: option.value,
                                          selected: filter.transactionType ==
                                              option.value,
                                        ),
                                    ],
                                    onSelected: controller.setTransactionType,
                                  ),
                                  _FilterButton(
                                    label: filter.status == null
                                        ? 'Semua status'
                                        : SeedExchangeOptions.labelOf(
                                            SeedExchangeOptions.statuses,
                                            filter.status!,
                                          ),
                                    active: filter.status != null,
                                    items: [
                                      SeedMenuItem(
                                        label: 'Semua status',
                                        selected: filter.status == null,
                                      ),
                                      for (final option
                                          in SeedExchangeOptions.statuses)
                                        SeedMenuItem(
                                          label: option.label,
                                          value: option.value,
                                          selected:
                                              filter.status == option.value,
                                        ),
                                    ],
                                    onSelected: controller.setStatus,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          TextButton.icon(
                            onPressed: () => _resetAll(controller),
                            style: TextButton.styleFrom(
                              foregroundColor: SeedColors.muted,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              minimumSize: const Size(0, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: const StadiumBorder(),
                              side: const BorderSide(
                                color: SeedColors.lineSoft,
                                width: 1.5,
                              ),
                            ),
                            icon: const Icon(Icons.filter_alt_off_outlined,
                                size: 16),
                            label: const Text('Reset'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _TabBar(
                        active: controller.tab,
                        counts: {
                          SeedExchangeTab.mine:
                              controller.totalFor(SeedExchangeTab.mine),
                          SeedExchangeTab.bookings: controller.bookedCount,
                          SeedExchangeTab.browse:
                              controller.totalFor(SeedExchangeTab.browse),
                        },
                        onSelected: (tab) => controller.setTab(tab),
                      ),
                      const SizedBox(height: 16),
                      if (controller.error != null &&
                          controller.listings.isNotEmpty) ...[
                        SeedErrorBanner(
                          message: controller.error!,
                          onRetry: controller.retry,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (controller.isLoading)
                        const _LoadingCard()
                      else if (controller.error != null &&
                          controller.listings.isEmpty)
                        _ErrorCard(
                            message: controller.error!,
                            onRetry: controller.retry)
                      else if (controller.listings.isEmpty)
                        _EmptyState(
                          tab: controller.tab,
                          filtered: filter.hasActiveFilters,
                          needsLogin: controller.service.token == null,
                          onCreate: () => _openCreate(controller),
                          onLogin: () => _promptLogin(
                            'Masuk dulu untuk melihat listing dan booking kamu.',
                          ),
                          onReset: () => _resetAll(controller),
                          onBrowse: () =>
                              controller.setTab(SeedExchangeTab.browse),
                        )
                      else ...[
                        _SectionHeader(
                            tab: controller.tab, total: controller.total),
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
                                  color: SeedColors.brandStrong,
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
                ),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 20,
            child: FloatingActionButton(
              heroTag: 'seed-exchange-create',
              tooltip: 'Buat Listing',
              onPressed: () => _openCreate(controller),
              backgroundColor: SeedColors.brandStrong,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kolom pencarian dengan tombol hapus yang muncul saat ada teks.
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
      borderSide: const BorderSide(color: SeedColors.line, width: 1.5),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTheme.body(fontSize: 14, color: SeedColors.ink),
      decoration: InputDecoration(
        hintText: 'Cari tanaman, judul, atau deskripsi...',
        hintStyle: AppTheme.body(fontSize: 13, color: SeedColors.muted),
        prefixIcon: const Icon(
          Icons.search,
          color: SeedColors.muted,
          size: 20,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: SeedColors.muted,
                ),
              ),
        filled: true,
        fillColor: SeedColors.cream,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: SeedColors.brandStrong,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Tombol filter berbentuk pil yang membuka [SeedMenu]; hijau saat filternya aktif.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.active,
    required this.items,
    required this.onSelected,
  });

  final String label;
  final bool active;
  final List<SeedMenuItem> items;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final color = active ? SeedColors.brandStrong : SeedColors.muted;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SeedMenu(
        items: items,
        onSelected: onSelected,
        builder: (context, isOpen, toggle) => Material(
          color: active ? SeedColors.brandSoft : SeedColors.cream,
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? SeedColors.brandStrong : SeedColors.lineSoft,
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
                        color: SeedColors.brandStrong,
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

/// Tiga tab (Listing Saya, Booking Saya, Jelajahi) beserta angka jumlahnya.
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
        color: SeedColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SeedColors.lineSoft, width: 1.5),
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

/// Satu tab; labelnya mengecil bila sempit supaya tidak terpotong.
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
    final foreground = active ? Colors.white : SeedColors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          decoration: BoxDecoration(
            color: active ? SeedColors.brandStrong : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: SeedColors.brandStrong.withValues(alpha: 0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Dikecilkan bila sempit, supaya "Booking Saya" tidak terpotong.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTheme.body(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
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
                        : SeedColors.tintSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: AppTheme.body(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : SeedColors.muted,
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

/// Judul daftar sesuai tab aktif beserta lencana jumlah hasil.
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
            style: AppTheme.heading(fontSize: 20, color: SeedColors.ink),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: SeedColors.tintSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            countLabel,
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: SeedColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu "Memuat listing..." saat halaman pertama dimuat.
class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: SeedColors.card(),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: SeedColors.brandStrong,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Memuat listing...',
            style: AppTheme.body(color: SeedColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Kartu galat layar penuh, dipakai bila belum ada listing untuk ditampilkan.
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: SeedColors.card(),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 34, color: SeedColors.muted),
          const SizedBox(height: 12),
          Text(
            'Gagal memuat listing',
            style: AppTheme.heading(fontSize: 20, color: SeedColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 13, color: SeedColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: SeedColors.brandStrong,
              foregroundColor: Colors.white,
            ),
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

/// Keadaan kosong. Teks dan tombol aksinya berbeda per tab, serta bergantung
/// pada ada-tidaknya filter aktif dan status login.
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.tab,
    required this.filtered,
    required this.needsLogin,
    required this.onCreate,
    required this.onLogin,
    required this.onReset,
    required this.onBrowse,
  });

  final SeedExchangeTab tab;
  final bool filtered;
  final bool needsLogin;
  final VoidCallback onCreate;
  final VoidCallback onLogin;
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
      decoration: BoxDecoration(
        color: SeedColors.creamGlass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SeedColors.line, width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: SeedColors.brandSoft,
              shape: BoxShape.circle,
            ),
            child: const ModuleIcon(EcoModule.seedExchange, size: 32),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.heading(fontSize: 20, color: SeedColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 13, color: SeedColors.muted),
          ),
          const SizedBox(height: 16),
          if (needsLogin && tab != SeedExchangeTab.browse)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: SeedColors.brandStrong,
                foregroundColor: Colors.white,
              ),
              onPressed: onLogin,
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Masuk'),
            )
          else if (tab == SeedExchangeTab.bookings)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: SeedColors.brandStrong,
                foregroundColor: Colors.white,
              ),
              onPressed: onBrowse,
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text('Jelajahi Listing'),
            )
          else if (tab == SeedExchangeTab.browse && filtered)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: SeedColors.ink,
                side: const BorderSide(color: SeedColors.line, width: 1.5),
              ),
              onPressed: onReset,
              child: const Text('Hapus filter'),
            )
          else
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: SeedColors.brandStrong,
                foregroundColor: Colors.white,
              ),
              onPressed: onCreate,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Buat Listing'),
            ),
        ],
      ),
    );
  }
}
