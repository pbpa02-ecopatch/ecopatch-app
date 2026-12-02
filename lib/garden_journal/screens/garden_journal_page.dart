import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_form_page.dart';
import 'package:ecopatch_app/garden_journal/screens/plant_book_screen.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_tile.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_stats_pills.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_week_calendar.dart';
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

    if (_first) {
      _first = false;
      _lastToken = token;
      _journalProvider.service.token = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _journalProvider.loadData();
      });
      return;
    }

    if (token != _lastToken) {
      _lastToken = token;
      _journalProvider.service.token = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _journalProvider.loadData();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncAuthAndLoad() {
    final auth = context.read<AuthProvider?>();
    _journalProvider.service.token = auth?.token;
    _journalProvider.loadData();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<JournalProvider>.value(
      value: _journalProvider,
      child: Consumer<JournalProvider>(
        builder: (context, provider, _) {
          return Scaffold(
            backgroundColor: AppColors.surface100,
            body: RefreshIndicator(
              color: AppColors.brand600,
              backgroundColor: AppColors.surface200,
              onRefresh: () async {
                _syncAuthAndLoad();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  // 1. Botanical Hero Card
                  _buildHeroHeader(provider),

                  const SizedBox(height: 14),

                  // 2. Search & Filter Bar
                  _buildSearchAndFilters(provider),

                  const SizedBox(height: 14),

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
                    _buildOnboardingCard()
                  else
                    _buildBookGrid(provider),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(JournalProvider provider) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.brand300,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.menu_book,
                  color: AppColors.brand600,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Garden Journal',
                      style: AppTheme.heading(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rekam cerita tumbuh kebunmu, satu lembar setiap hari.',
                      style: AppTheme.body(
                        fontSize: 12,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Speech Bubble Mascot Dialog (Matching Web)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6EE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.eco,
                  color: AppColors.brand600,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sudah catat kabar kebunmu hari ini? Rekam pertumbuhan dan cerita kebunmu yuk!',
                    style: AppTheme.body(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 3 Stat Pills Summary
          JournalStatsPills(
            totalBooks: provider.totalBooks,
            totalEntries: provider.totalEntries,
            daysWritten: provider.daysWrittenCount,
          ),

          const SizedBox(height: 14),

          // Kalender 7 Hari Terakhir
          JournalWeekCalendar(days: provider.last7Days),

          const SizedBox(height: 16),

          // Tombol Utama: "+ Tulis Jurnal Baru"
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 1,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                'Tulis Jurnal Baru',
                style: AppTheme.heading(fontSize: 14, color: Colors.white),
              ),
              onPressed: provider.needsLogin
                  ? null
                  : () async {
                      final created = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => JournalFormPage(provider: provider),
                        ),
                      );
                      if (created == true) {
                        _syncAuthAndLoad();
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(JournalProvider provider) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Column(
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
              fillColor: const Color(0xFFFAF8F3),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                borderSide: const BorderSide(color: AppColors.brand600, width: 1.6),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Filter Condition & Sort Row
          Row(
            children: [
              // Filter Kondisi
              Expanded(
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('cond-${provider.selectedCondition}'),
                  initialValue: provider.selectedCondition,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kondisi',
                    labelStyle: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
                    filled: true,
                    fillColor: const Color(0xFFFAF8F3),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  dropdownColor: AppColors.surface200,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(
                        'Semua Kondisi',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    ...PlantConditionOption.all.map((opt) {
                      return DropdownMenuItem(
                        value: opt.value,
                        child: Text(
                          opt.label,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }),
                  ],
                  onChanged: (val) => provider.setCondition(val),
                ),
              ),

              const SizedBox(width: 8),

              // Filter Urutkan
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('sort-${provider.selectedSort}'),
                  initialValue: provider.selectedSort,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Urutan',
                    labelStyle: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
                    filled: true,
                    fillColor: const Color(0xFFFAF8F3),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  dropdownColor: AppColors.surface200,
                  items: const [
                    DropdownMenuItem(
                      value: 'newest',
                      child: Text(
                        'Terbaru',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'oldest',
                      child: Text(
                        'Terlama',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'a_z',
                      child: Text(
                        'A → Z',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'z_a',
                      child: Text(
                        'Z → A',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) provider.setSort(val);
                  },
                ),
              ),

              // Tombol Reset jika filter aktif
              if (provider.searchQuery.isNotEmpty ||
                  provider.selectedCondition != null ||
                  provider.selectedSort != 'newest') ...[
                const SizedBox(width: 4),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.refresh, color: AppColors.brand600, size: 20),
                  tooltip: 'Reset Filter',
                  onPressed: () {
                    _searchController.clear();
                    provider.resetFilters();
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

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

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: books.length + 1, // +1 untuk tile "Buku Baru"
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        if (index < books.length) {
          final book = books[index];
          return BookCoverTile(
            book: book,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlantBookScreen(
                    plantName: book.plantName,
                    provider: provider,
                  ),
                ),
              );
            },
          );
        } else {
          return AddBookCoverTile(
            onTap: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => JournalFormPage(provider: provider),
                ),
              );
              if (created == true) {
                _syncAuthAndLoad();
              }
            },
          );
        }
      },
    );
  }

  Widget _buildOnboardingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Text(
            'Bikin buku jurnal dalam 3 langkah',
            style: AppTheme.heading(fontSize: 17),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Dari memilih tanaman sampai buku jurnalmu siap dibuka.',
            style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _onboardingStep(
            number: '1',
            icon: Icons.yard_outlined,
            title: 'Siapkan tanamanmu',
            desc: 'Pilih nama tanamanmu yang ada di kebun.',
          ),
          const SizedBox(height: 12),
          _onboardingStep(
            number: '2',
            icon: Icons.edit_note,
            title: 'Tulis catatan harian',
            desc: 'Catat kondisi, tinggi cm, dan foto hari ini.',
          ),
          const SizedBox(height: 12),
          _onboardingStep(
            number: '3',
            icon: Icons.menu_book,
            title: 'Buku jurnal siap dibuka',
            desc: 'Perkembangan tanaman tersimpan rapi per buku.',
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => JournalFormPage(provider: _journalProvider),
                ),
              );
              if (created == true) {
                _syncAuthAndLoad();
              }
            },
            child: const Text('Mulai Tulis Sekarang'),
          ),
        ],
      ),
    );
  }

  Widget _onboardingStep({
    required String number,
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.brand300,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.brand600, width: 1.4),
          ),
          child: Center(
            child: Text(
              number,
              style: AppTheme.heading(fontSize: 13, color: AppColors.brand600),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTheme.heading(fontSize: 13.5)),
              Text(
                desc,
                style: AppTheme.body(fontSize: 11.5, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ],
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
