// Ringkasan isi file:
// - Tampilkan sampul dan identitas buku di rak jurnal.
// - Teruskan ketukan pada buku untuk membuka riwayat tanaman.
// - Tampilkan kartu untuk membuat buku baru dari rak.

import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_artwork.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kartu sampul buku jurnal per tanaman dengan efek jilid spiral (matching web).
class BookCoverTile extends StatelessWidget {
  final GardenJournalBook book;
  final VoidCallback onTap;

  const BookCoverTile({
    super.key,
    required this.book,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final condOption = PlantConditionOption.fromValue(book.latestCondition);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Badan buku bersampul
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                  topLeft: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x2822301F),
                    offset: Offset(3, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: BookCoverArtwork(
                pattern: book.coverPattern,
                coverColor: book.coverColor,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompact = constraints.maxWidth < 155;
                    final spineWidth = isCompact ? 18.0 : 22.0;
                    final contentLeft = isCompact ? 20.0 : 26.0;
                    final contentPadding = isCompact
                        ? const EdgeInsets.fromLTRB(8, 10, 8, 10)
                        : const EdgeInsets.fromLTRB(10, 14, 12, 12);

                    return Stack(
                      children: [
                        // Punggung spiral di sisi kiri
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: spineWidth,
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Color(0x26000000),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomLeft: Radius.circular(4),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(
                                10,
                                (index) => Container(
                                  width: 7,
                                  height: 5.5,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2B3527),
                                    borderRadius: BorderRadius.circular(3),
                                    border: Border.all(
                                      color: const Color(0x55FFFFFF),
                                      width: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Konten isi sampul buku
                        Positioned.fill(
                          left: contentLeft,
                          child: Padding(
                            padding: contentPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Plat judul buku putih
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isCompact ? 6 : 8,
                                    vertical: isCompact ? 5 : 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDFAF3),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0x33000000),
                                      width: 0.8,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x18000000),
                                        blurRadius: 3,
                                        offset: Offset(0, 1.5),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        book.plantName,
                                        style: AppTheme.heading(
                                          fontSize: isCompact ? 12.5 : 14,
                                          color: AppColors.ink,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: condOption.badgeBg,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          book.latestConditionDisplay,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: isCompact ? 9.5 : 10,
                                            fontWeight: FontWeight.w600,
                                            color: condOption.badgeTextColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const Spacer(),

                                // Jumlah catatan di bagian bawah buku
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isCompact ? 6 : 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDFAF3),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0x26000000),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.menu_book,
                                          size: isCompact ? 12 : 13,
                                          color: AppColors.ink,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${book.totalEntries} catatan',
                                          style: TextStyle(
                                            fontFamily: 'PlusJakartaSans',
                                            fontSize: isCompact ? 10 : 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Label dan metadata di bawah buku
          Text(
            book.plantName,
            textAlign: TextAlign.center,
            style: AppTheme.heading(
              fontSize: 13.5,
              color: AppColors.ink,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (book.ecopatchName.isNotEmpty)
            Text(
              book.ecopatchName,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                fontSize: 11,
                color: AppColors.inkMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (book.latestDate != null)
            Text(
              'Terakhir: ${book.latestDate}',
              textAlign: TextAlign.center,
              style: AppTheme.body(
                fontSize: 10.5,
                color: AppColors.inkMuted,
              ),
            ),
        ],
      ),
    );
  }
}

// Kartu tambah buku jadi pintasan untuk mulai mencatat dari rak.
/// Kartu putus-putus untuk aksi "Buku Baru" di rak buku.
class AddBookCoverTile extends StatelessWidget {
  final VoidCallback onTap;

  const AddBookCoverTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6EE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.brand500.withValues(alpha: 0.6),
                  width: 1.8,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.brand300,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 26,
                        color: AppColors.brand600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Buku Baru',
                      style: AppTheme.heading(
                        fontSize: 13,
                        color: AppColors.brand600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
