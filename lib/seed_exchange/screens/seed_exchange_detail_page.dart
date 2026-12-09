import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_form_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/utils/seed_exchange_format.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_error_banner.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_pill.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

/// Aksi pemilik listing di menu titik tiga.
enum _ListingMenuAction { edit, delete }

/// Halaman detail satu listing Seed Exchange.
class SeedExchangeDetailPage extends StatefulWidget {
  const SeedExchangeDetailPage({
    super.key,
    required this.listing,
    this.service,
  });

  final SeedExchange listing;

  /// Dipakai test atau pemanggil yang ingin berbagi token dengan layar list.
  final SeedExchangeService? service;

  @override
  State<SeedExchangeDetailPage> createState() => _SeedExchangeDetailPageState();
}

/// State detail: salinan listing terbaru plus penanda proses yang sedang jalan.
///
/// Halaman ditutup dengan `pop(true)` bila ada yang berubah, supaya layar list
/// memuat ulang.
class _SeedExchangeDetailPageState extends State<SeedExchangeDetailPage> {
  late final SeedExchangeService _service;
  late SeedExchange _listing;
  bool _isRefreshing = false;
  bool _isDeleting = false;

  /// True selama aksi booking (pesan, terima, selesai, buka lagi, batal).
  bool _isActing = false;

  /// True bila listing berubah sehingga layar list perlu dimuat ulang.
  bool _changed = false;
  String? _error;

  /// Pengguna ini pemesan listing, menurut server atau catatan booking sesi.
  bool get _isRequester =>
      _listing.isRequester || _service.hasBooked(_listing.id);

  bool get _isAcceptedRequester => _isRequester && _listing.isReserved;

  bool get _isCompletedRequester => _isRequester && _listing.isCompleted;

  /// Kontak pemilik hanya terbuka untuk pemilik dan pemesan yang diterima.
  bool get _canSeeContact =>
      _listing.isOwner || _isAcceptedRequester || _isCompletedRequester;

  @override
  void initState() {
    super.initState();
    _listing = widget.listing;
    _service = widget.service ??
        SeedExchangeService(client: context.read<AuthProvider?>()?.client);
  }

  /// Ambil ulang listing dari server dan selaraskan catatan booking sesi.
  Future<void> _refresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _error = null;
    });

    try {
      final latest = await _service.fetchListing(_listing.id);
      if (!mounted) return;
      if (latest.isRequester) {
        _service.rememberBooking(latest);
      } else if (latest.isAvailable && _service.hasBooked(latest.id)) {
        // Server tidak mengirim `is_requester`, jadi status `available` adalah
        // tanda paling aman bahwa booking pengguna sudah tidak berlaku.
        _service.forgetBooking(latest.id);
      }
      setState(() => _listing = latest);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Tidak bisa memperbarui listing. Periksa koneksi lalu coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  /// Buka form ubah; hasil simpan langsung menggantikan listing yang tampil.
  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<SeedExchange>(
      MaterialPageRoute<SeedExchange>(
        builder: (_) => SeedExchangeFormPage(
          listing: _listing,
          service: _service,
        ),
      ),
    );

    if (!mounted || updated == null) return;
    setState(() {
      _listing = updated;
      _changed = true;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perubahan disimpan.')),
    );
  }

  /// Tampilkan dialog konfirmasi; hapus hanya bila pengguna menekan "Hapus".
  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yakin mau hapus?'),
        content: const Text(
          'Listing ini akan hilang dari kebunmu dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            style: ModuleFormStyle.dialogCancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: ModuleFormStyle.dialogDelete,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) await _delete();
  }

  /// Hapus listing, lalu kembali ke layar list dengan hasil `true`.
  Future<void> _delete() async {
    setState(() {
      _isDeleting = true;
      _error = null;
    });

    try {
      await _service.deleteListing(_listing.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing dihapus.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
        _error = error is ApiException
            ? error.message
            : 'Tidak bisa menghapus listing. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  /// Pesan listing. Tamu diarahkan masuk dulu, lalu data disegarkan sebelum
  /// booking dikirim agar tidak memakai status lama.
  Future<void> _book() async {
    if (_service.token == null) {
      final auth = context.read<AuthProvider?>();
      // Tanpa AuthProvider (test) cukup beri pesan seperti sebelumnya.
      if (auth == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kamu perlu masuk dulu untuk booking listing ini.'),
          ),
        );
        return;
      }
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || loggedIn != true) return;
      // Token kini ikut lewat klien bersama AuthProvider; segarkan dulu
      // supaya status pemilik/booking paling baru.
      await _refresh();
      if (!mounted) return;
      // Jangan lanjut booking memakai data lama kalau refresh gagal.
      if (_error != null) return;
      if (!_listing.canBook) return;
    }
    await _runAction(
      () => _service.book(_listing.id),
      'Booking dikirim. Tunggu konfirmasi pemilik.',
    );
  }

  Future<void> _accept() => _runAction(
        () => _service.accept(_listing.id),
        'Booking diterima.',
      );

  Future<void> _complete() => _runAction(
        () => _service.complete(_listing.id),
        'Listing ditandai selesai.',
      );

  Future<void> _reopen() => _runAction(
        () => _service.reopen(_listing.id),
        'Listing dibuka kembali.',
      );

  Future<void> _cancelBooking() => _runAction(
        () => _service.cancel(_listing.id),
        'Booking dibatalkan.',
      );

  /// Jalankan satu aksi booking dengan penjagaan klik ganda, lalu tampilkan
  /// snackbar sukses atau pesan galat.
  Future<void> _runAction(
    Future<SeedExchange> Function() action,
    String successMessage,
  ) async {
    if (_isActing) return;

    setState(() {
      _isActing = true;
      _error = null;
    });

    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        _listing = updated;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  /// Ubah galat jadi pesan ramah; galat login diberi arahan masuk.
  String _messageFor(Object error) {
    if (error is ApiException) {
      if (error.isAuthError) {
        return 'Kamu perlu masuk dulu untuk melakukan aksi ini.';
      }
      return error.message;
    }
    return 'Aksi gagal. Periksa koneksi lalu coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: SeedColors.sheetTop,
        appBar: AppBar(
          title: const Text('Seed Exchange'),
          backgroundColor: SeedColors.cream,
          foregroundColor: SeedColors.ink,
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _isRefreshing ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
            if (_listing.isOwner)
              if (_isDeleting)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SeedColors.brandStrong,
                      ),
                    ),
                  ),
                )
              else
                PopupMenuButton<_ListingMenuAction>(
                  tooltip: 'Aksi listing',
                  icon: const Icon(Icons.more_vert),
                  onSelected: (action) {
                    switch (action) {
                      case _ListingMenuAction.edit:
                        _edit();
                      case _ListingMenuAction.delete:
                        _confirmDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: _ListingMenuAction.edit,
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Ubah listing'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _ListingMenuAction.delete,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: SeedColors.late,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Hapus listing',
                            style: TextStyle(color: SeedColors.late),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: SeedColors.sheetGradient),
          child: RefreshIndicator(
            color: SeedColors.brandStrong,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (_isRefreshing)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: SeedColors.brandStrong,
                      backgroundColor: SeedColors.brandSoft,
                    ),
                  ),
                if (_error != null) ...[
                  SeedErrorBanner(message: _error!, onRetry: _refresh),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: SeedColors.detailCard(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OwnerCard(
                        listing: _listing,
                        showContact: _canSeeContact,
                        flat: true,
                      ),
                      const Divider(
                        color: SeedColors.lineSoft,
                        height: 28,
                        thickness: 1,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              _listing.title,
                              style: AppTheme.heading(
                                fontSize: 26,
                                color: SeedColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SeedExchangePill.status(_listing),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: SeedColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _listing.plantName.isEmpty
                                  ? _listing.city
                                  : '${_listing.city} · ${_listing.plantName}',
                              style: AppTheme.body(
                                fontSize: 13,
                                color: SeedColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SeedExchangePill.itemType(_listing),
                          SeedExchangePill.transaction(_listing),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _Hero(image: _listing.image),
                      const SizedBox(height: 14),
                      Text(
                        'Catatan',
                        style: AppTheme.heading(
                          fontSize: 16,
                          color: SeedColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _listing.description.isEmpty
                            ? 'Pemilik belum menulis catatan. Tanya lewat booking, ya.'
                            : _listing.description,
                        style: AppTheme.body(
                          fontSize: 14,
                          color: _listing.description.isEmpty
                              ? SeedColors.muted
                              : SeedColors.ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Diperbarui '
                        '${formatSeedExchangeDate(_listing.updatedAt)}',
                        style: AppTheme.body(
                          fontSize: 11.5,
                          color: SeedColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_isActing) ...[
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: SeedColors.brandStrong,
                    backgroundColor: SeedColors.brandSoft,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_listing.isOwner) ...[
                  if (!_listing.isAvailable)
                    _OwnerBookingActions(
                      listing: _listing,
                      busy: _isActing,
                      onAccept: _accept,
                      onReject: _reopen,
                      onComplete: _complete,
                      onReopen: _reopen,
                    )
                  else
                    Text(
                      'Ini listing punyamu. Pastikan kontakmu benar agar '
                      'peminat bisa menghubungimu.',
                      style: AppTheme.body(
                        fontSize: 12.5,
                        color: SeedColors.muted,
                      ),
                    ),
                ] else if (_isRequester && _listing.isRequested) ...[
                  _BookingBox(
                    title: 'Booking-mu menunggu konfirmasi',
                    message: 'Pemilik akan menerima atau menolak. Selama belum '
                        'diterima, kamu bisa membatalkan booking ini.',
                    action: OutlinedButton.icon(
                      onPressed: _isActing ? null : _cancelBooking,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SeedColors.late,
                        side: const BorderSide(color: SeedColors.late),
                      ),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Batalkan booking saya'),
                    ),
                  ),
                ] else if (_isAcceptedRequester) ...[
                  const _BookingBox(
                    title: 'Diterima! 🎉',
                    message:
                        'Pemilik sudah menerima booking-mu. Kontaknya ada di '
                        'kartu pemilik, ya. Pembatalan sekarang lewat pemilik '
                        'langsung.',
                  ),
                ] else if (_isCompletedRequester) ...[
                  const _BookingBox(
                    title: 'Selesai 🎉',
                    message:
                        'Booking ini sudah ditandai selesai. Kontak pemilik '
                        'tetap tersimpan di kartu pemilik kalau kamu perlu '
                        'menghubunginya lagi.',
                  ),
                ] else if (_listing.canBook) ...[
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: SeedColors.brandStrong,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _isActing ? null : _book,
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Booking listing ini'),
                    ),
                  ),
                ] else if (_listing.isRequested) ...[
                  const _HintText(
                    'Listing ini sedang dipesan orang lain dan menunggu '
                    'konfirmasi pemilik.',
                  ),
                ] else if (_listing.isReserved) ...[
                  const _HintText('Listing ini sudah diterima orang lain.'),
                ] else if (_listing.isCompleted) ...[
                  const _HintText('Listing ini sudah selesai.'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto utama listing (rasio 16:10) dengan placeholder bila kosong atau gagal.
class _Hero extends StatelessWidget {
  const _Hero({required this.image});

  final String? image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: image == null
            ? const _HeroPlaceholder()
            : Image.network(
                image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _HeroPlaceholder(),
              ),
      ),
    );
  }
}

/// Pengganti foto: ikon Seed Exchange dan teks "Belum ada foto".
class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SeedColors.brandSoft,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ModuleIcon(EcoModule.seedExchange, size: 64),
          const SizedBox(height: 8),
          Text(
            'Belum ada foto',
            style: AppTheme.body(fontSize: 12.5, color: SeedColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Kartu pemilik: avatar, nama, dan kontak bila [showContact] true.
class _OwnerCard extends StatelessWidget {
  const _OwnerCard({
    required this.listing,
    required this.showContact,
    this.flat = false,
  });

  final SeedExchange listing;
  final bool showContact;

  /// Saat true, kartu pemilik menyatu dengan kartu putih induk.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: SeedColors.brandSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initial(listing.owner),
                style: AppTheme.body(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: SeedColors.brandStrong,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pemilik listing',
                    style: AppTheme.body(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: SeedColors.muted,
                    ),
                  ),
                  Text(
                    '@${listing.owner}',
                    style: AppTheme.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: SeedColors.ink,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 13,
                        color: SeedColors.muted,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          listing.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            fontSize: 12,
                            color: SeedColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (listing.isOwner)
              const SeedExchangePill(
                label: 'Milikmu',
                background: SeedColors.brandSoft,
                foreground: SeedColors.brandStrong,
              ),
          ],
        ),
        if (showContact) ...[
          const SizedBox(height: 12),
          const Divider(color: SeedColors.lineSoft, height: 1),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.chat_bubble_outline,
                size: 18,
                color: SeedColors.brandStrong,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  listing.ownerContact.isEmpty ? '-' : listing.ownerContact,
                  style: AppTheme.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SeedColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    if (flat) return content;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SeedColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SeedColors.lineSoft),
      ),
      child: content,
    );
  }

  /// Huruf pertama nama pemilik untuk avatar; "?" bila namanya kosong.
  static String _initial(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }
}

/// Tombol aksi pemilik sesuai status listing: terima atau tolak booking,
/// selesaikan, atau buka kembali.
class _OwnerBookingActions extends StatelessWidget {
  const _OwnerBookingActions({
    required this.listing,
    required this.busy,
    required this.onAccept,
    required this.onReject,
    required this.onComplete,
    required this.onReopen,
  });

  final SeedExchange listing;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onComplete;
  final VoidCallback onReopen;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final String note;

    switch (listing.status) {
      case 'requested':
        note = 'Ada yang memesan listingmu. Tekan Terima kalau setuju (lanjut '
            'atur serah terima via kontakmu), atau Tolak untuk membuka '
            'listing kembali.';
        children.add(
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: SeedColors.brandStrong,
              foregroundColor: Colors.white,
            ),
            onPressed: busy ? null : onAccept,
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Terima'),
          ),
        );
        children.add(
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: SeedColors.ink,
              side: const BorderSide(color: SeedColors.line, width: 1.5),
            ),
            onPressed: busy ? null : onReject,
            icon: const Icon(Icons.close, size: 18),
            label: const Text('Tolak'),
          ),
        );
      case 'reserved':
        note = 'Sudah diterima pemesan. Tandai Selesai setelah serah terima '
            'terjadi.';
        children.add(
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: SeedColors.brandStrong,
              foregroundColor: Colors.white,
            ),
            onPressed: busy ? null : onComplete,
            icon: const Icon(Icons.task_alt, size: 18),
            label: const Text('Tandai selesai'),
          ),
        );
        children.add(
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: SeedColors.ink,
              side: const BorderSide(color: SeedColors.line, width: 1.5),
            ),
            onPressed: busy ? null : onReopen,
            icon: const Icon(Icons.lock_open_outlined, size: 18),
            label: const Text('Buka kembali'),
          ),
        );
      case 'completed':
        note =
            'Selesai. Buka kembali kalau masih ingin menawarkan listing ini.';
        children.add(
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: SeedColors.ink,
              side: const BorderSide(color: SeedColors.line, width: 1.5),
            ),
            onPressed: busy ? null : onReopen,
            icon: const Icon(Icons.lock_open_outlined, size: 18),
            label: const Text('Buka kembali'),
          ),
        );
      default:
        return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: children[index]),
        ],
        const SizedBox(height: 8),
        Text(
          note,
          style: AppTheme.body(fontSize: 12.5, color: SeedColors.muted),
        ),
      ],
    );
  }
}

/// Kotak judul, pesan, dan satu tombol aksi opsional untuk status booking.
class _BookingBox extends StatelessWidget {
  const _BookingBox({
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SeedColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SeedColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.heading(fontSize: 17, color: SeedColors.ink),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: AppTheme.body(fontSize: 12.5, color: SeedColors.muted),
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: action!),
          ],
        ],
      ),
    );
  }
}

/// Catatan singkat bergaris, misalnya petunjuk bagi tamu.
class _HintText extends StatelessWidget {
  const _HintText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SeedColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SeedColors.lineSoft),
      ),
      child: Text(
        message,
        style: AppTheme.body(fontSize: 12.5, color: SeedColors.muted),
      ),
    );
  }
}
