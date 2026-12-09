import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman detail tanaman + aksi "Tambah ke EcoPatch" & CRUD admin.
class PlantDetailPage extends StatefulWidget {
  const PlantDetailPage({
    super.key,
    required this.plant,
    required this.service,
  });

  final Plant plant;
  final PlantService service;

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  late Plant _plant;
  bool _changed = false;
  bool _deleting = false;
  bool _loadingDetail = false;

  @override
  void initState() {
    super.initState();
    _plant = widget.plant;
    _refreshDetail(silent: true);
  }

  Future<void> _refreshDetail({bool silent = false}) async {
    setState(() => _loadingDetail = true);
    try {
      final fresh = await widget.service.fetchPlant(_plant.id);
      if (!mounted) return;
      setState(() => _plant = fresh);
    } on ApiException catch (error) {
      if (!mounted || silent) return;
      final message = error.statusCode == 404
          ? 'Tanaman tidak ditemukan atau sudah dihapus.'
          : error.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted || silent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal memperbarui detail tanaman. Periksa koneksimu lalu coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingDetail = false);
    }
  }

  Future<void> _openAddToPatch() async {
    final auth = context.read<AuthProvider?>();
    final isLoggedIn = auth?.isLoggedIn ??
        (widget.service.token != null && widget.service.token!.isNotEmpty);

    if (!isLoggedIn) {
      final goLogin = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Masuk untuk menanam'),
          content: const Text(
            'Kamu perlu masuk terlebih dahulu agar bisa menambahkan tanaman ini ke EcoPatch milikmu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Nanti saja'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Masuk'),
            ),
          ],
        ),
      );
      if (!mounted || goLogin != true) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      if (!mounted) return;
      final nowLoggedIn = context.read<AuthProvider?>()?.isLoggedIn ??
          (widget.service.token != null && widget.service.token!.isNotEmpty);
      if (!nowLoggedIn) return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _AddToPatchSheet(
        plant: _plant,
        service: widget.service,
      ),
    );
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<Plant>(
      MaterialPageRoute<Plant>(
        builder: (_) => PlantFormPage(
          service: widget.service,
          initial: _plant,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _plant = updated;
      _changed = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data tanaman berhasil diperbarui.')),
    );
  }

  Future<void> _confirmDelete() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tanaman?'),
        content: Text(
          'Tanaman "${_plant.name}" akan dihapus permanen dari Plant Library.',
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

    if (!mounted || confirmed != true) return;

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
          onPressed: () async {
            final navigator = Navigator.of(context);
            await context.read<AuthProvider?>()?.logout();
            if (!mounted) return;
            await navigator.push(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            );
          },
        );
      } else if (error.statusCode == 403) {
        message = 'Akses ditolak: akun ini bukan admin.';
      } else if (error.statusCode == 404) {
        message = 'Tanaman tidak ditemukan atau sudah dihapus.';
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
          content: Text('Gagal menghapus tanaman. Periksa koneksi lalu coba lagi.'),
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
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface100,
        appBar: AppBar(
          title: const Text('Detail Tanaman'),
          actions: [
            if (isAdmin) ...[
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
        body: RefreshIndicator(
          color: AppColors.brand600,
          onRefresh: () => _refreshDetail(silent: false),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Container(
                decoration: AppTheme.card(),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                          if (_plant.categoryLabel.isNotEmpty) ...[
                            const SizedBox(height: 12),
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
                child: FilledButton.icon(
                  onPressed: _openAddToPatch,
                  icon: const Icon(Icons.add_circle_outline),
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

class _AddToPatchSheet extends StatefulWidget {
  const _AddToPatchSheet({
    required this.plant,
    required this.service,
  });

  final Plant plant;
  final PlantService service;

  @override
  State<_AddToPatchSheet> createState() => _AddToPatchSheetState();
}

class _AddToPatchSheetState extends State<_AddToPatchSheet> {
  List<EcoPatchSummary> _patches = const [];
  int? _selectedPatchId;
  int _quantity = 1;
  DateTime _plantedAt = DateTime.now();
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;
  String? _submitError;
  bool _authExpired = false;

  @override
  void initState() {
    super.initState();
    _loadPatches();
  }

  Future<void> _relogin() async {
    final auth = context.read<AuthProvider?>();
    await auth?.logout();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _loadPatches() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _submitError = null;
      _authExpired = false;
    });
    try {
      final patches = await widget.service.fetchUserPatches();
      if (!mounted) return;
      setState(() {
        _patches = patches;
        _selectedPatchId = patches.isNotEmpty ? patches.first.id : null;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _authExpired = err.statusCode == 401;
        _loadError = _authExpired
            ? 'Sesi kamu sudah berakhir. Silakan masuk ulang.'
            : err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadError = 'Gagal memuat daftar EcoPatch.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _plantedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );
    if (!mounted || picked == null) return;
    setState(() => _plantedAt = picked);
  }

  String get _formattedDate {
    final y = _plantedAt.year.toString().padLeft(4, '0');
    final m = _plantedAt.month.toString().padLeft(2, '0');
    final d = _plantedAt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _submit() async {
    final patchId = _selectedPatchId;
    if (patchId == null || _submitting) return;
    setState(() {
      _submitting = true;
      _submitError = null;
      _authExpired = false;
    });
    try {
      await widget.service.addToEcoPatch(
        patchId: patchId,
        plantId: widget.plant.id,
        quantity: _quantity,
        plantedAt: _plantedAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.plant.name} ditambahkan ke EcoPatch!'),
        ),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _authExpired = err.statusCode == 401;
        _submitError = _authExpired
            ? 'Sesi kamu sudah berakhir. Silakan masuk ulang.'
            : err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _submitError = 'Gagal menambahkan tanaman ke EcoPatch.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tambah ke EcoPatch',
            style: AppTheme.heading(fontSize: 22),
          ),
          const SizedBox(height: 4),
          Text(
            widget.plant.name,
            style: AppTheme.body(color: AppColors.inkMuted),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand600),
              ),
            )
          else if (_loadError != null) ...[
            Text(
              _loadError!,
              style: AppTheme.body(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _authExpired ? _relogin : _loadPatches,
              child: Text(_authExpired ? 'Masuk ulang' : 'Coba lagi'),
            ),
          ] else if (_patches.isEmpty)
            Text(
              'Kamu belum punya EcoPatch. Buat EcoPatch dulu di tab Patch untuk menambahkan tanaman ini.',
              style: AppTheme.body(color: AppColors.inkMuted),
            )
          else ...[
            DropdownButtonFormField<int>(
              initialValue: _selectedPatchId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Pilih EcoPatch',
                filled: true,
                fillColor: AppColors.sideBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: [
                for (final patch in _patches)
                  DropdownMenuItem<int>(
                    value: patch.id,
                    child: Text(patch.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _selectedPatchId = value),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jumlah tanaman',
                    style: AppTheme.body(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Kurangi jumlah',
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity -= 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_quantity',
                  style: AppTheme.heading(fontSize: 18),
                ),
                IconButton(
                  tooltip: 'Tambah jumlah',
                  onPressed: () => setState(() => _quantity += 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tanggal tanam',
                    style: AppTheme.body(fontWeight: FontWeight.w600),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(_formattedDate),
                ),
              ],
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _submitError!,
                      style: AppTheme.body(
                        fontSize: 13,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : (_authExpired ? _relogin : _submit),
                      child: Text(_authExpired ? 'Masuk ulang' : 'Coba lagi'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Tanam di EcoPatch'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
