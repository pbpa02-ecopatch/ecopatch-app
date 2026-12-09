import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/widgets/add_to_patch_sheet.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_state_view.dart';
import 'package:ecopatch_app/plant_library/screens/plant_relogin.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

/// Halaman detail tanaman + aksi "Tambah ke EcoPatch" & CRUD admin.
class PlantDetailPage extends StatefulWidget {
  const PlantDetailPage({
    super.key,
    required this.plant,
    required this.service,
    this.initialPatchId,
    this.onUnavailable,
  });

  final Plant plant;
  final PlantService service;
  final int? initialPatchId;
  final VoidCallback? onUnavailable;

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  late Plant _plant;
  bool _changed = false;
  bool _deleting = false;
  bool _unavailable = false;
  bool _loadingDetail = false;
  int _detailGeneration = 0;

  @override
  void initState() {
    super.initState();
    _plant = widget.plant;
    _refreshDetail(silent: true);
  }

  Future<void> _refreshDetail({bool silent = false}) async {
    final generation = ++_detailGeneration;
    setState(() => _loadingDetail = true);
    try {
      final fresh = await widget.service.fetchPlant(_plant.id);
      if (!mounted || generation != _detailGeneration) return;
      setState(() {
        _changed |= fresh.updatedAt != _plant.updatedAt;
        _plant =
            fresh.copyWith(recommendationReason: _plant.recommendationReason);
      });
    } on ApiException catch (error) {
      if (!mounted || generation != _detailGeneration) return;
      if (error.statusCode == 404) {
        _markUnavailable();
      } else if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (_) {
      if (!mounted || generation != _detailGeneration || silent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal memperbarui detail tanaman. Periksa koneksimu lalu coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted && generation == _detailGeneration) {
        setState(() => _loadingDetail = false);
      }
    }
  }

  void _markUnavailable() {
    if (_unavailable) return;
    setState(() {
      ++_detailGeneration;
      _unavailable = true;
      _loadingDetail = false;
      _changed = true;
    });
    widget.onUnavailable?.call();
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<Plant>(
      MaterialPageRoute<Plant>(
        builder: (_) => PlantFormPage(
          service: widget.service,
          initial: _plant,
          onUnavailable: _markUnavailable,
        ),
      ),
    );
    if (!mounted || _unavailable || updated == null) return;
    setState(() {
      ++_detailGeneration;
      _loadingDetail = false;
      _plant =
          updated.copyWith(recommendationReason: _plant.recommendationReason);
      _changed = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data tanaman berhasil diperbarui.')),
    );
  }

  Future<void> _confirmDelete() async {
    if (_deleting || _unavailable) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tanaman?'),
        content: Text(
          'Tanaman "${_plant.name}" akan dihapus permanen dari Plant Library.',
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

    if (!mounted || _unavailable || confirmed != true) return;

    setState(() => _deleting = true);
    try {
      await widget.service.deletePlant(_plant.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_plant.name} dihapus.')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final String message;
      SnackBarAction? action;
      if (error.statusCode == 401) {
        message = 'Sesi kamu sudah berakhir. Silakan masuk ulang.';
        action = SnackBarAction(
          label: 'Masuk ulang',
          onPressed: () => reloginForPlantLibrary(context),
        );
      } else if (error.statusCode == 403) {
        message = 'Akses ditolak: akun ini bukan admin.';
      } else if (error.statusCode == 404) {
        _markUnavailable();
        return;
      } else {
        message = error.message;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), action: action),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Gagal menghapus tanaman. Periksa koneksi lalu coba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider?>()?.user?.isStaff ?? false;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_deleting) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface100,
        appBar: AppBar(
          title: const Text('Detail Tanaman'),
          actions: [
            if (isAdmin && !_unavailable) ...[
              IconButton(
                tooltip: 'Ubah tanaman',
                onPressed: _deleting ? null : _openEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Hapus tanaman',
                onPressed: _deleting ? null : _confirmDelete,
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              ),
            ],
          ],
        ),
        body: _unavailable
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: PlantStateView(
                  icon: Icons.search_off_outlined,
                  title: 'Tanaman tidak tersedia',
                  message: 'Tanaman tidak ditemukan atau sudah dihapus.',
                ),
              )
            : RefreshIndicator(
                color: AppColors.brand600,
                onRefresh: () => _refreshDetail(silent: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    Container(
                      decoration: AppTheme.card(),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _plant.name,
                                        style: AppTheme.heading(fontSize: 26),
                                      ),
                                    ),
                                    if (_plant.difficultyLabel.isNotEmpty) ...[
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: const ShapeDecoration(
                                          color: AppColors.brand300,
                                          shape: StadiumBorder(),
                                        ),
                                        child: Text(
                                          _plant.difficultyLabel,
                                          style: AppTheme.body(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.sideActive,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (_plant.scientificName.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    _plant.scientificName,
                                    style: AppTheme.body(
                                      fontSize: 14,
                                      color: AppColors.inkMuted,
                                    ).copyWith(fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          _HeroImage(imageUrl: _plant.imageUrl),
                          if (_loadingDetail)
                            const LinearProgressIndicator(
                              minHeight: 2,
                              color: AppColors.brand600,
                              backgroundColor: AppColors.brand300,
                            ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_plant.categoryLabel.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: const ShapeDecoration(
                                      color: AppColors.surface300,
                                      shape: StadiumBorder(),
                                    ),
                                    child: Text(
                                      _plant.categoryLabel,
                                      style: AppTheme.body(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                const SizedBox(height: 16),
                                Text(
                                  _plant.description.isNotEmpty
                                      ? _plant.description
                                      : 'Belum ada deskripsi untuk tanaman ini.',
                                  style: AppTheme.body(color: AppColors.ink),
                                ),
                                const SizedBox(height: 18),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    _MetaTile(
                                      icon: Icons.wb_sunny_outlined,
                                      label: 'Cahaya',
                                      value: _plant.sunlightLabel,
                                    ),
                                    _MetaTile(
                                      icon: Icons.water_drop_outlined,
                                      label: 'Penyiraman',
                                      value: _plant.wateringIntervalDays != null
                                          ? '${_plant.wateringLabel} (tiap ${_plant.wateringIntervalDays} hari)'
                                          : _plant.wateringLabel,
                                    ),
                                    _MetaTile(
                                      icon: Icons.home_outlined,
                                      label: 'Penempatan',
                                      value: _plant.indoorOutdoorLabel,
                                    ),
                                    _MetaTile(
                                      icon: Icons.crop_square_outlined,
                                      label: 'Ruang',
                                      value: _plant.spaceLabel,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: PlantColors.brandStrong,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _deleting
                            ? null
                            : () => showAddToPatch(
                                  context,
                                  _plant,
                                  widget.service,
                                  initialPatchId: widget.initialPatchId,
                                ),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Tambah ke EcoPatch'),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 220,
      color: AppColors.surface100,
      child: imageUrl != null
          ? Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              cacheWidth: 960,
              headers: const {
                'User-Agent': PlantOptions.imageUserAgent,
              },
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : const _HeroPlaceholder(),
              errorBuilder: (_, __, ___) => const _HeroPlaceholder(),
            )
          : const _HeroPlaceholder(),
    );
  }
}

class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.local_florist,
        size: 72,
        color: AppColors.brand600,
      ),
    );
  }
}

class _MetaTile extends StatelessWidget {
  const _MetaTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 152,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.sideBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.brand600),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value.isNotEmpty ? value : '-',
            style: AppTheme.body(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
