import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_form_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/utils/seed_exchange_format.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_pill.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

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

class _SeedExchangeDetailPageState extends State<SeedExchangeDetailPage> {
  late final SeedExchangeService _service;
  late SeedExchange _listing;
  bool _isRefreshing = false;
  bool _isDeleting = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _listing = widget.listing;
    _service = widget.service ?? SeedExchangeService();
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _error = null;
    });

    try {
      final latest = await _service.fetchListing(_listing.id);
      if (!mounted) return;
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

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus listing ini?'),
        content: Text(
          '"${_listing.title}" (${_listing.city}) akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) await _delete();
  }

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

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface100,
        appBar: AppBar(
          title: const Text('Detail Listing'),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _isRefreshing ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: AppColors.brand600,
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
                    color: AppColors.brand600,
                    backgroundColor: AppColors.surface300,
                  ),
                ),
              if (_error != null) ...[
                _ErrorBanner(message: _error!, onRetry: _refresh),
                const SizedBox(height: 12),
              ],
              _Hero(image: _listing.image),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SeedExchangePill.status(_listing),
                  SeedExchangePill.itemType(_listing),
                  SeedExchangePill.transaction(_listing),
                ],
              ),
              const SizedBox(height: 12),
              Text(_listing.title, style: AppTheme.heading(fontSize: 28)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      _listing.plantName.isEmpty
                          ? _listing.city
                          : '${_listing.city} · ${_listing.plantName}',
                      style: AppTheme.body(
                        fontSize: 13,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _OwnerCard(listing: _listing),
              const SizedBox(height: 12),
              _StatusBanner(listing: _listing),
              if (_listing.isOwner) ...[
                const SizedBox(height: 12),
                _OwnerActions(
                  isDeleting: _isDeleting,
                  onEdit: _edit,
                  onDelete: _confirmDelete,
                ),
              ],
              const SizedBox(height: 16),
              _Section(
                title: 'Catatan',
                child: Text(
                  _listing.description.isEmpty
                      ? 'Pemilik belum menulis catatan. Tanya lewat booking, ya.'
                      : _listing.description,
                  style: AppTheme.body(
                    fontSize: 14,
                    color: _listing.description.isEmpty
                        ? AppColors.inkMuted
                        : AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Kontak pemilik',
                child: _Contact(listing: _listing),
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Informasi listing',
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Tanaman',
                      value:
                          _listing.plantName.isEmpty ? '-' : _listing.plantName,
                    ),
                    _InfoRow(label: 'Kota', value: _listing.city),
                    _InfoRow(
                      label: 'Diperbarui',
                      value: formatSeedExchangeDate(_listing.updatedAt),
                    ),
                    _InfoRow(
                      label: 'Ditambahkan',
                      value: formatSeedExchangeDate(_listing.createdAt),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerActions extends StatelessWidget {
  const _OwnerActions({
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isDeleting ? null : onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Ubah'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isDeleting ? null : onDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            icon: isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.danger,
                    ),
                  )
                : const Icon(Icons.delete_outline, size: 18),
            label: Text(isDeleting ? 'Menghapus...' : 'Hapus'),
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.image});

  final String? image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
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

class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface300,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ModuleIcon(EcoModule.seedExchange, size: 64),
          const SizedBox(height: 8),
          Text(
            'Belum ada foto',
            style: AppTheme.body(fontSize: 12.5, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.listing});

  final SeedExchange listing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.brand300,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initial(listing.owner),
              style: AppTheme.body(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.brand600,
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
                    color: AppColors.inkMuted,
                  ),
                ),
                Text(
                  '@${listing.owner}',
                  style: AppTheme.body(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      size: 13,
                      color: AppColors.inkMuted,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      listing.city,
                      style: AppTheme.body(
                        fontSize: 12,
                        color: AppColors.inkMuted,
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
              background: AppColors.brand300,
              foreground: AppColors.brand600,
            ),
        ],
      ),
    );
  }

  static String _initial(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.listing});

  final SeedExchange listing;

  @override
  Widget build(BuildContext context) {
    final background = SeedExchangePill.statusBackground(listing.status);
    final foreground = SeedExchangePill.statusForeground(listing.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon(listing.status), size: 20, color: foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.statusDisplay,
                  style: AppTheme.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _description(listing),
                  style: AppTheme.body(fontSize: 12, color: foreground),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _icon(String status) {
    switch (status) {
      case 'available':
        return Icons.check_circle_outline;
      case 'requested':
        return Icons.hourglass_empty;
      case 'reserved':
        return Icons.event_available_outlined;
      case 'completed':
        return Icons.task_alt;
      default:
        return Icons.info_outline;
    }
  }

  static String _description(SeedExchange listing) {
    if (listing.isOwner) {
      switch (listing.status) {
        case 'available':
          return 'Ini listing punyamu dan masih tersedia.';
        case 'requested':
          return 'Ada yang memesan listingmu dan menunggu konfirmasimu.';
        case 'reserved':
          return 'Listingmu sudah diterima pemesan.';
        case 'completed':
          return 'Listingmu sudah selesai.';
      }
    }

    switch (listing.status) {
      case 'available':
        return 'Listing ini masih tersedia.';
      case 'requested':
        return 'Listing ini sedang dipesan orang lain dan menunggu konfirmasi pemilik.';
      case 'reserved':
        return 'Listing ini sudah diterima orang lain.';
      case 'completed':
        return 'Listing ini sudah selesai.';
      default:
        return listing.statusDisplay;
    }
  }
}

class _Contact extends StatelessWidget {
  const _Contact({required this.listing});

  final SeedExchange listing;

  @override
  Widget build(BuildContext context) {
    if (listing.ownerContact.isNotEmpty) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.chat_bubble_outline,
            size: 20,
            color: AppColors.brand600,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              listing.ownerContact,
              style: AppTheme.body(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.lock_outline,
          size: 20,
          color: AppColors.inkMuted,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Kontak hanya terlihat setelah masuk. Hubungi pemilik lewat akun EcoPatch-nya.',
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.heading(fontSize: 18)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTheme.body(
                fontSize: 12.5,
                color: AppColors.inkMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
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
