import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/screens/plant_relogin.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

/// Form tambah/ubah tanaman (khusus admin `is_staff`).
class PlantFormPage extends StatefulWidget {
  const PlantFormPage({
    super.key,
    required this.service,
    this.initial,
    this.onUnavailable,
  });

  final PlantService service;
  final Plant? initial;
  final VoidCallback? onUnavailable;

  bool get isEditing => initial != null;

  @override
  State<PlantFormPage> createState() => _PlantFormPageState();
}

class _PlantFormPageState extends State<PlantFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _scientificController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _imageUrlController;

  late String _category;
  late String _sunlight;
  late String _difficulty;
  late String _indoorOutdoor;
  late String _space;
  late String _watering;

  static const Set<String> _knownFields = {
    'name',
    'scientific_name',
    'category',
    'sunlight',
    'difficulty',
    'indoor_outdoor',
    'space_requirement',
    'watering',
    'image_url',
    'description',
  };

  bool _submitting = false;
  bool _unavailable = false;
  bool _authExpired = false;
  bool _relogging = false;
  String? _generalError;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _nameController = TextEditingController(text: p?.name ?? '');
    _scientificController =
        TextEditingController(text: p?.scientificName ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _imageUrlController = TextEditingController(text: p?.imageUrl ?? '');

    _category = _validOrDefault(
      p?.category,
      PlantOptions.categories,
    );
    _sunlight = _validOrDefault(
      p?.sunlight,
      PlantOptions.sunlights,
    );
    _difficulty = _validOrDefault(
      p?.difficulty,
      PlantOptions.difficulties,
    );
    _indoorOutdoor = _validOrDefault(
      p?.indoorOutdoor,
      PlantOptions.indoorOutdoors,
    );
    _space = _validOrDefault(
      p?.spaceRequirement,
      PlantOptions.spaces,
    );
    _watering = _validOrDefault(
      p?.watering,
      PlantOptions.waterings,
    );
  }

  String _validOrDefault(String? current, List<PlantOption> options) {
    if (current != null && options.any((o) => o.value == current)) {
      return current;
    }
    return options.first.value;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _scientificController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  String? _serverError(String field) {
    final errors = _fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.join('\n');
  }

  Future<void> _relogin() async {
    if (_relogging) return;
    setState(() => _relogging = true);
    try {
      final signedIn = await reloginForPlantLibrary(context);
      if (mounted && signedIn) {
        setState(() {
          _authExpired = false;
          _generalError = null;
        });
      }
    } finally {
      if (mounted) setState(() => _relogging = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting || _unavailable || _relogging) return;
    final auth = context.read<AuthProvider?>();
    if (auth != null && auth.user?.isStaff != true) {
      setState(() {
        _authExpired = !auth.isLoggedIn;
        _generalError = _authExpired
            ? 'Sesi kamu sudah berakhir. Silakan masuk ulang.'
            : 'Akses ditolak: akun ini bukan admin.';
      });
      return;
    }
    setState(() {
      _generalError = null;
      _authExpired = false;
      _fieldErrors = const {};
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final imageUrl = _imageUrlController.text.trim();
    final hadInitialImage =
        widget.isEditing && (widget.initial?.imageUrl?.isNotEmpty ?? false);
    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'scientific_name': _scientificController.text.trim(),
      'category': _category,
      'sunlight': _sunlight,
      'difficulty': _difficulty,
      'indoor_outdoor': _indoorOutdoor,
      'space_requirement': _space,
      'watering': _watering,
      'description': _descriptionController.text.trim(),
      if (imageUrl.isNotEmpty)
        'image_url': imageUrl
      else if (hadInitialImage)
        'image_url': '',
    };

    setState(() => _submitting = true);
    try {
      final saved = widget.isEditing
          ? await widget.service.updatePlant(widget.initial!.id, payload)
          : await widget.service.createPlant(payload);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        setState(() {
          _authExpired = true;
          _generalError = 'Sesi kamu sudah berakhir. Silakan masuk ulang.';
        });
      } else if (error.statusCode == 403) {
        setState(() {
          _generalError = 'Akses ditolak: akun ini bukan admin.';
        });
      } else if (error.statusCode == 404) {
        setState(() {
          _unavailable = widget.isEditing;
          _generalError = 'Tanaman tidak ditemukan atau sudah dihapus.';
        });
        if (_unavailable) widget.onUnavailable?.call();
      } else {
        final fieldErrors = <String, List<String>>{};
        final generalMessages = <String>[];
        error.fields.forEach((key, messages) {
          if (_knownFields.contains(key)) {
            fieldErrors[key] = messages;
          } else {
            generalMessages.addAll(messages);
          }
        });
        if (generalMessages.isEmpty && fieldErrors.isEmpty) {
          generalMessages.add(error.message);
        }
        setState(() {
          _fieldErrors = fieldErrors;
          _generalError =
              generalMessages.isEmpty ? null : generalMessages.join('\n');
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError =
            'Tidak bisa menyimpan tanaman. Periksa koneksimu lalu coba lagi.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: ModuleFormStyle.backgroundColor,
        appBar: AppBar(
          backgroundColor: ModuleFormStyle.appBarColor,
          foregroundColor: ModuleFormStyle.appBarForeground,
          title: Text(widget.isEditing ? 'Ubah Tanaman' : 'Tambah Tanaman'),
        ),
        body: DecoratedBox(
            decoration: ModuleFormStyle.background,
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_generalError != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _generalError!,
                                  style: AppTheme.body(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.danger,
                                  ),
                                ),
                                if (_authExpired) ...[
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                    onPressed: _relogging ? null : _relogin,
                                    child: const Text('Masuk ulang'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        TextFormField(
                          controller: _nameController,
                          enabled: !_submitting,
                          decoration: _inputDecoration(
                            label: 'Nama tanaman *',
                            hint: 'Contoh: Bayam Hijau',
                            errorText: _serverError('name'),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama tanaman wajib diisi.';
                            }
                            return _validateLength(value, 100);
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _scientificController,
                          enabled: !_submitting,
                          validator: (value) => _validateLength(value, 150),
                          decoration: _inputDecoration(
                            label: 'Nama ilmiah',
                            hint: 'Contoh: Amaranthus tricolor',
                            errorText: _serverError('scientific_name'),
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Kategori *',
                          value: _category,
                          options: PlantOptions.categories,
                          errorText: _serverError('category'),
                          onChanged: (v) => setState(() => _category = v),
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Kebutuhan cahaya *',
                          value: _sunlight,
                          options: PlantOptions.sunlights,
                          errorText: _serverError('sunlight'),
                          onChanged: (v) => setState(() => _sunlight = v),
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Tingkat kesulitan *',
                          value: _difficulty,
                          options: PlantOptions.difficulties,
                          errorText: _serverError('difficulty'),
                          onChanged: (v) => setState(() => _difficulty = v),
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Penempatan *',
                          value: _indoorOutdoor,
                          options: PlantOptions.indoorOutdoors,
                          errorText: _serverError('indoor_outdoor'),
                          onChanged: (v) => setState(() => _indoorOutdoor = v),
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Kebutuhan ruang *',
                          value: _space,
                          options: PlantOptions.spaces,
                          errorText: _serverError('space_requirement'),
                          onChanged: (v) => setState(() => _space = v),
                        ),
                        const SizedBox(height: 14),
                        _buildDropdown(
                          label: 'Frekuensi penyiraman',
                          value: _watering,
                          options: PlantOptions.waterings,
                          errorText: _serverError('watering'),
                          onChanged: (v) => setState(() => _watering = v),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _imageUrlController,
                          enabled: !_submitting,
                          decoration: _inputDecoration(
                            label: 'URL gambar',
                            hint: 'https://...',
                            errorText: _serverError('image_url'),
                          ),
                          keyboardType: TextInputType.url,
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            final lengthError = _validateLength(trimmed, 500);
                            if (lengthError != null) return lengthError;
                            final uri = Uri.tryParse(trimmed);
                            final validScheme = uri != null &&
                                (uri.scheme == 'http' ||
                                    uri.scheme == 'https') &&
                                uri.host.isNotEmpty &&
                                !RegExp(r'\s').hasMatch(trimmed);
                            if (!validScheme) {
                              return 'URL gambar harus diawali http:// atau https:// yang valid.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionController,
                          enabled: !_submitting,
                          decoration: _inputDecoration(
                            label: 'Deskripsi tanaman',
                            hint:
                                'Jelaskan karakteristik dan kecocokan ruang...',
                            errorText: _serverError('description'),
                          ),
                          maxLines: 4,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: ModuleFormStyle.primary,
                            onPressed: _submitting || _unavailable || _relogging
                                ? null
                                : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    widget.isEditing
                                        ? 'Simpan Perubahan'
                                        : 'Simpan Tanaman',
                                  ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: ModuleFormStyle.cancel,
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Batal'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<PlantOption> options,
    required ValueChanged<String> onChanged,
    String? errorText,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      dropdownColor: ModuleFormStyle.menuColor,
      borderRadius: ModuleFormStyle.menuRadius,
      icon: ModuleFormStyle.dropdownIcon,
      decoration: _inputDecoration(label: label, errorText: errorText),
      items: [
        for (final option in options)
          DropdownMenuItem<String>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: _submitting
          ? null
          : (next) {
              if (next != null) onChanged(next);
            },
    );
  }

  String? _validateLength(String? value, int maxLength) {
    if ((value?.trim().runes.length ?? 0) <= maxLength) return null;
    return 'Maksimal $maxLength karakter.';
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? errorText,
  }) {
    return ModuleFormStyle.field(
      labelText: label,
      hintText: hint,
      errorText: errorText,
    );
  }
}
