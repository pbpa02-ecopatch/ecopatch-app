import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/screens/plant_relogin.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

Future<void> showAddToPatch(
  BuildContext context,
  Plant plant,
  PlantService service, {
  int? initialPatchId,
}) async {
  final auth = context.read<AuthProvider?>();
  final isLoggedIn =
      auth?.isLoggedIn ?? (service.token != null && service.token!.isNotEmpty);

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
    if (!context.mounted || goLogin != true) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
    if (!context.mounted) return;
    final nowLoggedIn = context.read<AuthProvider?>()?.isLoggedIn ??
        (service.token != null && service.token!.isNotEmpty);
    if (!nowLoggedIn) return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useSafeArea: true,
    backgroundColor: AppColors.surface200,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _AddToPatchSheet(
      plant: plant,
      service: service,
      initialPatchId: initialPatchId,
    ),
  );
}

class _AddToPatchSheet extends StatefulWidget {
  const _AddToPatchSheet({
    required this.plant,
    required this.service,
    this.initialPatchId,
  });

  final Plant plant;
  final PlantService service;
  final int? initialPatchId;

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
  bool _relogging = false;
  bool _submissionUncertain = false;

  bool get _formLocked => _submitting || _relogging || _submissionUncertain;
  String? _patchToken;

  @override
  void initState() {
    super.initState();
    _loadPatches();
  }

  Future<void> _relogin() async {
    if (_relogging) return;
    setState(() => _relogging = true);
    try {
      final signedIn = await reloginForPlantLibrary(context);
      if (!mounted || !signedIn) return;
      if (_submissionUncertain) {
        await _verifySubmission();
      } else {
        await _loadPatches();
      }
    } finally {
      if (mounted) setState(() => _relogging = false);
    }
  }

  Future<void> _loadPatches({bool afterMissingPatch = false}) async {
    final preferredId = _selectedPatchId ?? widget.initialPatchId;
    setState(() {
      _loading = true;
      _loadError = null;
      _submitError = null;
      _authExpired = false;
    });
    try {
      _patchToken = widget.service.token;
      final patches = await widget.service.fetchUserPatches();
      if (!mounted) return;
      setState(() {
        _patches = patches;
        final patchAvailable = patches.any((patch) => patch.id == preferredId);
        _selectedPatchId =
            patchAvailable ? preferredId : patches.firstOrNull?.id;
        if (afterMissingPatch && patches.isNotEmpty) {
          _submitError = patchAvailable
              ? 'Tanaman tidak dapat ditambahkan. Periksa detail tanaman.'
              : 'EcoPatch sebelumnya tidak tersedia. Periksa pilihan EcoPatch sebelum menyimpan.';
        }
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
    if (patchId == null || _formLocked || _authExpired) return;
    if (_patchToken != widget.service.token) {
      await _loadPatches();
      return;
    }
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
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('${widget.plant.name} ditambahkan ke EcoPatch!'),
        ),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      if (err.statusCode == 404) {
        await _loadPatches(afterMissingPatch: true);
      } else if (err.statusCode == 408 ||
          err.statusCode < 400 ||
          err.statusCode >= 500) {
        await _verifySubmission();
      } else {
        setState(() {
          _authExpired = err.statusCode == 401;
          _submitError = _authExpired
              ? 'Sesi kamu sudah berakhir. Silakan masuk ulang.'
              : err.message;
        });
      }
    } catch (_) {
      if (!mounted) return;
      await _verifySubmission();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifySubmission() async {
    final patchId = _selectedPatchId;
    if (patchId == null) return;
    setState(() {
      _submissionUncertain = true;
      _submitting = true;
      _authExpired = false;
      _submitError = null;
    });
    try {
      final found = await widget.service.hasMatchingPatchPlant(
        patchId: patchId,
        plantId: widget.plant.id,
        quantity: _quantity,
        plantedAt: _plantedAt,
      );
      if (!mounted) return;
      setState(() {
        _submitError = found
            ? 'Ada catatan dengan tanaman, jumlah, dan tanggal yang sama. Periksa EcoPatch sebelum menambahkan lagi.'
            : 'Catatan yang cocok belum terlihat. Permintaan sebelumnya mungkin masih diproses.';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _authExpired = error.statusCode == 401;
        _submitError = _authExpired
            ? 'Masuk ulang untuk memeriksa hasil penanaman.'
            : 'Hasil penanaman belum dapat diperiksa. Periksa EcoPatch sebelum menambahkan lagi.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError =
          'Hasil penanaman belum dapat diperiksa. Periksa EcoPatch sebelum menambahkan lagi.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return PopScope(
      canPop: !_submitting,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tambah ke EcoPatch',
                    style: AppTheme.heading(fontSize: 22),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed:
                      _submitting ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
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
                onPressed: _relogging
                    ? null
                    : (_authExpired ? _relogin : _loadPatches),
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
                onChanged: _formLocked
                    ? null
                    : (value) => setState(() => _selectedPatchId = value),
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
                    onPressed: !_formLocked && _quantity > 1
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
                    onPressed: _formLocked
                        ? null
                        : () => setState(() => _quantity += 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    'Tanggal tanam',
                    style: AppTheme.body(fontWeight: FontWeight.w600),
                  ),
                  OutlinedButton.icon(
                    onPressed: _formLocked ? null : _pickDate,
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
                        onPressed: _submitting || _relogging
                            ? null
                            : (_authExpired
                                ? _relogin
                                : _submissionUncertain
                                    ? _verifySubmission
                                    : _submit),
                        child: Text(_authExpired
                            ? 'Masuk ulang'
                            : _submissionUncertain
                                ? 'Periksa status'
                                : 'Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _formLocked || _authExpired ? null : _submit,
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
      ),
    );
  }
}
