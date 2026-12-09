// Ringkasan isi file:
// - Sinkronkan sesi saat halaman jurnal dibuka.
// - Tampilkan tamu, status muat, error, atau rak sesuai keadaan akun.
// - Cari dan filter buku, lalu buka buku atau mulai menulis dari rak.

import 'package:flutter/material.dart';
import 'package:ecopatch_app/widgets/module_create_action.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_form_page.dart';
import 'package:ecopatch_app/garden_journal/screens/plant_book_screen.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_tile.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_hero_banner.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman utama modul Garden Journal pada navigasi aplikasi (matching web `list.html`).
class GardenJournalPage extends StatefulWidget {
  const GardenJournalPage({super.key});

  @override
  State<GardenJournalPage> createState() => _GardenJournalPageState();
}

class _GardenJournalPageState extends State<GardenJournalPage> {
  late JournalProvider _journalProvider;
  final TextEditingController _searchController = TextEditingController();
  String? _lastToken;
  bool _first = true;
  bool _wasTickerEnabled = true;

  @override
  void initState() {
    super.initState();
    _journalProvider = JournalProvider();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider?>(context);
    final token = auth?.token;
    final tickerEnabled = TickerMode.valuesOf(context).enabled;

    if (_first) {
      _first = false;
      _lastToken = token;
      _wasTickerEnabled = tickerEnabled;
      _journalProvider.service.token = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _journalProvider.loadData();
      });
      return;
    }

    if (token != _lastToken) {
      _lastToken = token;
      _wasTickerEnabled = tickerEnabled;
      _journalProvider.service.token = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _journalProvider.loadData();
      });
      return;
    }

    if (tickerEnabled && !_wasTickerEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _journalProvider.loadData(silent: true);
      });
    }
    _wasTickerEnabled = tickerEnabled;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Pakai sesi aktif untuk memuat rak akun yang sedang membuka jurnal.
  void _syncAuthAndLoad() {
    final auth = context.read<AuthProvider?>();
    _journalProvider.service.token = auth?.token;
    _journalProvider.loadData();
  }

  // Arahkan pengguna ke My EcoPatch untuk menyiapkan kebun dan tanaman.
  Future<void> _openMyEcoPatch() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('My EcoPatch')),
          body: const MyEcoPatchPage(),
        ),
      ),
    );
    if (mounted) {
      _syncAuthAndLoad();
    }
  }

  Future<void> _openCreateJournal(JournalProvider provider) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JournalFormPage(provider: provider),
      ),
    );
    if (created == true && mounted) {
      _syncAuthAndLoad();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<JournalProvider>.value(
      value: _journalProvider,
      child: Consumer<JournalProvider>(
        builder: (context, provider, _) {
          final showFilters =
              provider.totalBooks > 0 || provider.totalEntries > 0;

          final showCreateAction = !provider.needsLogin;

          return Scaffold(
            backgroundColor: AppColors.surface100,
            body: Stack(
              children: [
                RefreshIndicator(
                  color: AppColors.brand600,
                  backgroundColor: AppColors.surface200,
                  onRefresh: () async {
                    _syncAuthAndLoad();
                  },
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // 1. Botanical Hero Banner (Full-Width Scenic Header)
                      JournalHeroBanner(provider: provider),

                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            showCreateAction
                                ? ModuleCreateAction.scrollClearance
                                : 32),
                        child: Column(
                          children: [
                            // 2. Search & Filter Bar (hanya tampil jika sudah ada buku/jurnal)
                            if (showFilters) ...[
                              _buildSearchAndFilters(provider),
                              const SizedBox(height: 14),
                            ],

                            // 3. Rak Buku (Book Shelf) Content
                            if (provider.isLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.brand600,
                                  ),
                                ),
                              )
                            else if (provider.needsLogin)
                              _buildGuestState(context)
                            else if (provider.errorMessage != null)
                              _buildErrorState(provider)
                            else if (provider.totalEntries == 0)
                              _buildOnboardingCard(provider)
                            else
                              _buildBookGrid(provider),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (showCreateAction)
                  ModuleCreateAction(
                    heroTag: 'garden-journal-create',
                    tooltip: provider.canWriteJournal
                        ? 'Tulis Jurnal Baru'
                        : 'Tambah Tanaman di My EcoPatch',
                    onPressed: provider.canWriteJournal
                        ? () => _openCreateJournal(provider)
                        : _openMyEcoPatch,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Persempit rak dengan pencarian dan filter sebelum memilih buku.
  Widget _buildSearchAndFilters(JournalProvider provider) {
    return Column(
      children: [
        // Search input
        TextField(
          controller: _searchController,
          onChanged: (val) => provider.setSearchQuery(val),
          decoration: InputDecoration(
            hintText: 'Cari tanaman di jurnalmu...',
            hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
            prefixIcon: const Icon(
              Icons.search,
              size: 20,
              color: AppColors.brand600,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      provider.setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: AppColors.surface200,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.brand600, width: 1.6),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Filter pills: EcoPatch, Kondisi, Catatan (Foto), Urutkan
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildFilterPillMenu(
                label: provider.selectedEcopatch ?? 'Semua EcoPatch',
                isActive: provider.selectedEcopatch != null,
                selectedValue: provider.selectedEcopatch ?? '__all__',
                options: [
                  const MapEntry('__all__', 'Semua EcoPatch'),
                  ...provider.availableEcopatches.map((e) => MapEntry(e, e)),
                ],
                onSelected: (val) =>
                    provider.setEcopatch(val == '__all__' ? null : val),
              ),
              _buildFilterPillMenu(
                label: provider.selectedCondition == null
                    ? 'Semua Kondisi'
                    : (PlantConditionOption.all
                            .where((o) => o.value == provider.selectedCondition)
                            .firstOrNull
                            ?.label ??
                        provider.selectedCondition!),
                isActive: provider.selectedCondition != null,
                selectedValue: provider.selectedCondition ?? '__all__',
                options: [
                  const MapEntry('__all__', 'Semua Kondisi'),
                  ...PlantConditionOption.all
                      .map((opt) => MapEntry(opt.value, opt.label)),
                ],
                onSelected: (val) =>
                    provider.setCondition(val == '__all__' ? null : val),
              ),
              _buildFilterPillMenu(
                label: switch (provider.selectedPhotoFilter) {
                  'with_photo' => 'Ada Foto',
                  'without_photo' => 'Tanpa Foto',
                  _ => 'Semua Catatan',
                },
                isActive: provider.selectedPhotoFilter != null,
                selectedValue: provider.selectedPhotoFilter ?? '__all__',
                options: const [
                  MapEntry('__all__', 'Semua Catatan'),
                  MapEntry('with_photo', 'Ada Foto'),
                  MapEntry('without_photo', 'Tanpa Foto'),
                ],
                onSelected: (val) =>
                    provider.setPhotoFilter(val == '__all__' ? null : val),
              ),
              _buildFilterPillMenu(
                label: switch (provider.selectedSort) {
                  'oldest' => 'Terlama',
                  'a_z' => 'A → Z',
                  'z_a' => 'Z → A',
                  _ => 'Urutkan',
                },
                isActive: provider.selectedSort != 'newest',
                selectedValue: provider.selectedSort,
                options: const [
                  MapEntry('newest', 'Terbaru'),
                  MapEntry('oldest', 'Terlama'),
                  MapEntry('a_z', 'A → Z'),
                  MapEntry('z_a', 'Z → A'),
                ],
                onSelected: (val) => provider.setSort(val),
              ),
              if (provider.hasActiveFilters)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    _searchController.clear();
                    provider.resetFilters();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brand300.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.brand600.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.refresh,
                          size: 14,
                          color: AppColors.brand600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Reset',
                          style: AppTheme.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brand600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterPillMenu({
    required String label,
    required bool isActive,
    required String selectedValue,
    required List<MapEntry<String, String>> options,
    required ValueChanged<String> onSelected,
  }) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      color: AppColors.surface200,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      itemBuilder: (context) => options.map((entry) {
        final isSelected = entry.key == selectedValue;
        return PopupMenuItem<String>(
          value: entry.key,
          height: 40,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.brand600.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              entry.value,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.brand600 : AppColors.ink,
              ),
            ),
          ),
        );
      }).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.brand300.withValues(alpha: 0.35)
              : const Color(0xFFFAF8F3),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isActive ? AppColors.brand600 : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: AppTheme.body(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? AppColors.brand600 : AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: isActive ? AppColors.brand600 : AppColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }

  // Pilih sampul di rak untuk membuka riwayat jurnal tanaman.
  Widget _buildBookGrid(JournalProvider provider) {
    final books = provider.filteredBooks;

    if (books.isEmpty && provider.totalBooks > 0) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: AppTheme.card(),
        alignment: Alignment.center,
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 48, color: AppColors.inkMuted),
            const SizedBox(height: 10),
            Text(
              'Tidak Ada Buku yang Cocok',
              style: AppTheme.heading(fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Coba sesuaikan kata kunci atau atur ulang filter.',
              style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                _searchController.clear();
                provider.resetFilters();
              },
              child: const Text('Atur Ulang Filter'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 18.0;
        final double cardWidth;
        if (constraints.maxWidth >= 360) {
          cardWidth = 168.0;
        } else if (constraints.maxWidth >= 250) {
          cardWidth = (constraints.maxWidth - spacing) / 2;
        } else {
          cardWidth = constraints.maxWidth.clamp(0.0, 168.0).toDouble();
        }
        final cardHeight = cardWidth / 0.64;

        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: spacing,
            runSpacing: spacing,
            children: [
              ...books.map(
                (book) => SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: BookCoverTile(
                    book: book,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlantBookScreen(
                            plantName: book.plantName,
                            ecopatchName: book.ecopatchName,
                            provider: provider,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(
                width: cardWidth,
                height: cardHeight,
                child: AddBookCoverTile(
                  onTap: () {
                    if (provider.canWriteJournal) {
                      _openCreateJournal(provider);
                    } else {
                      _openMyEcoPatch();
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Menampilkan syarat yang perlu dipenuhi sebelum pengguna bisa menulis.
  Widget _buildOnboardingCard(JournalProvider provider) {
    final canWrite = provider.canWriteJournal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Text(
            'Bikin buku jurnal dalam 3 langkah',
            style: AppTheme.heading(fontSize: 22, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Dari memilih tanaman sampai buku jurnalmu siap dibuka. Cuma sekitar 1 menit.',
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),

          // Step 1: Siapkan tanamanmu
          _onboardingStepCard(
            stepNumber: '1',
            completed: canWrite,
            active: !canWrite,
            icon: Icons.yard_outlined,
            title: 'Siapkan tanamanmu',
            desc:
                'Daftarkan tanaman di My EcoPatch. Nama bukunya mengikuti nama tanamanmu.',
            footer: canWrite
                ? Column(
                    children: [
                      _statusPill(
                        label: '✓ ${provider.userPlants.length} tanaman siap',
                        bg: const Color(0xFFE2F4E5),
                        fg: const Color(0xFF15652F),
                      ),
                      if (provider.userPlants.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: provider.userPlants.take(6).map((p) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface200,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                p.plantName,
                                style: AppTheme.body(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  )
                : Column(
                    children: [
                      _statusPill(
                        label: 'Belum ada tanaman',
                        bg: const Color(0xFFFDE9C9),
                        fg: const Color(0xFF96540C),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _openMyEcoPatch,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          textStyle: AppTheme.body(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Buka My EcoPatch →'),
                      ),
                    ],
                  ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: AppColors.inkMuted,
            ),
          ),

          // Step 2: Tulis catatan harian
          _onboardingStepCard(
            stepNumber: '2',
            completed: false,
            active: canWrite,
            icon: Icons.description_outlined,
            title: 'Tulis catatan harian',
            desc: 'Pilih kondisi, catat tinggi, dan tambah foto hari ini.',
            footer: canWrite
                ? FilledButton(
                    onPressed: () => _openCreateJournal(provider),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      textStyle: AppTheme.body(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    child: const Text('Giliranmu sekarang'),
                  )
                : _statusPill(
                    label: 'Setelah tanaman siap',
                    bg: const Color(0xFFFDE9C9),
                    fg: const Color(0xFF96540C),
                  ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: AppColors.inkMuted,
            ),
          ),

          // Step 3: Buku jurnal siap dibuka
          _onboardingStepCard(
            stepNumber: '3',
            completed: false,
            active: false,
            icon: Icons.menu_book_outlined,
            title: 'Buku jurnal siap dibuka',
            desc:
                'Semua catatan dan foto perkembangan tanamanmu tersimpan rapi.',
            footer: _statusPill(
              label: 'Otomatis',
              bg: const Color(0xFFFDE9C9),
              fg: const Color(0xFF96540C),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill({
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
          height: 1.3,
        ),
      ),
    );
  }

  Widget _onboardingStepCard({
    required String stepNumber,
    required bool completed,
    required bool active,
    required IconData icon,
    required String title,
    required String desc,
    required Widget footer,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? AppColors.brand600 : AppColors.border,
          width: active ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: completed ? AppColors.brand600 : const Color(0xFFE2F4E5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: completed
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : Text(
                      stepNumber,
                      style: AppTheme.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF15652F),
                        height: 1.1,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F6EC),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: AppColors.brand600),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: AppTheme.heading(fontSize: 16, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: AppTheme.body(fontSize: 12.5, color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          footer,
        ],
      ),
    );
  }

  Widget _buildGuestState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: AppTheme.card(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.brand600.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              size: 40,
              color: AppColors.brand600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Masuk Dulu, Yuk!',
            textAlign: TextAlign.center,
            style: AppTheme.heading(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Jurnal kebun tersimpan rapi dan aman di akun pribadimu. '
            'Gunakan tombol Masuk di pojok kanan atas untuk mulai mencatat perkembangan kebunmu.',
            textAlign: TextAlign.center,
            style: AppTheme.body(
              fontSize: 13,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(JournalProvider provider) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.card(),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            'Gagal Memuat Jurnal',
            style: AppTheme.heading(fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            provider.errorMessage ?? 'Terjadi kesalahan jaringan.',
            style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Coba Lagi'),
            onPressed: () => _syncAuthAndLoad(),
          ),
        ],
      ),
    );
  }
}
