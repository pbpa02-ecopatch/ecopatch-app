import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

class EcoPatchFormPage extends StatefulWidget {
  const EcoPatchFormPage({super.key, required this.service, this.patch});

  final EcoPatchService service;
  final EcoPatch? patch;

  @override
  State<EcoPatchFormPage> createState() => _EcoPatchFormPageState();
}

class _EcoPatchFormPageState extends State<EcoPatchFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.patch?.name);
  late final _size = TextEditingController(
    text: widget.patch?.sizeM2?.toInt().toString(),
  );
  late final _goal = TextEditingController(text: widget.patch?.goal);
  late String? _space = widget.patch?.spaceType;
  late String _sunlight = widget.patch?.sunlight ?? '';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'space_type': _space,
      'size_m2': int.tryParse(_size.text.trim()),
      'sunlight': _sunlight,
      'goal': _goal.text.trim(),
    };
    try {
      final id = widget.patch?.id;
      final patch = id == null
          ? await widget.service.createPatch(data)
          : await widget.service.updatePatch(id, data);
      if (mounted) Navigator.of(context).pop(patch);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Kebun belum bisa disimpan. Coba lagi.';
      });
    }
  }

  InputDecoration _requiredField(String label) => ModuleFormStyle.field(
        label: Text.rich(
          TextSpan(children: [
            TextSpan(text: label),
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
          ]),
          semanticsLabel: '$label, wajib diisi',
        ),
      );

  @override
  Widget build(BuildContext context) {
    final spaces = PlantOptions.spaces.where((option) => option.value != 'any');
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: ModuleFormStyle.backgroundColor,
        appBar: AppBar(
            backgroundColor: ModuleFormStyle.appBarColor,
            foregroundColor: ModuleFormStyle.appBarForeground,
            title: Text(widget.patch == null ? 'Tambah kebun' : 'Edit kebun')),
        body: DecoratedBox(
            decoration: ModuleFormStyle.background,
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.card(),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('* wajib diisi',
                              style: AppTheme.body(
                                  fontSize: 12, color: AppColors.inkMuted)),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _name,
                            enabled: !_saving,
                            maxLength: 100,
                            decoration: _requiredField('Nama kebun'),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Nama kebun wajib diisi.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue:
                                spaces.any((option) => option.value == _space)
                                    ? _space
                                    : null,
                            isExpanded: true,
                            dropdownColor: ModuleFormStyle.menuColor,
                            borderRadius: ModuleFormStyle.menuRadius,
                            icon: ModuleFormStyle.dropdownIcon,
                            decoration: _requiredField('Tipe ruang'),
                            items: [
                              for (final option in spaces)
                                DropdownMenuItem(
                                  value: option.value,
                                  child: Text(option.value == 'indoor'
                                      ? 'Indoor'
                                      : option.label),
                                ),
                            ],
                            onChanged: _saving
                                ? null
                                : (value) => setState(() => _space = value),
                            validator: (value) => value == null ||
                                    !spaces
                                        .any((option) => option.value == value)
                                ? 'Pilih tipe ruang.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _size,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: ModuleFormStyle.field(
                                labelText: 'Ukuran ruang (m²), opsional'),
                            validator: (value) => value != null &&
                                    value.isNotEmpty &&
                                    (int.tryParse(value) ?? 0) < 1
                                ? 'Ukuran minimal 1 m².'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: PlantOptions.sunlights
                                    .any((option) => option.value == _sunlight)
                                ? _sunlight
                                : '',
                            isExpanded: true,
                            dropdownColor: ModuleFormStyle.menuColor,
                            borderRadius: ModuleFormStyle.menuRadius,
                            icon: ModuleFormStyle.dropdownIcon,
                            decoration: ModuleFormStyle.field(
                                labelText: 'Paparan sinar matahari'),
                            items: [
                              const DropdownMenuItem(
                                  value: '', child: Text('Belum ditentukan')),
                              for (final option in PlantOptions.sunlights)
                                DropdownMenuItem(
                                    value: option.value,
                                    child: Text(option.label)),
                            ],
                            onChanged: _saving
                                ? null
                                : (value) =>
                                    setState(() => _sunlight = value ?? ''),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _goal,
                            enabled: !_saving,
                            maxLines: 3,
                            decoration: ModuleFormStyle.field(
                                labelText: 'Tujuan berkebun, opsional'),
                          ),
                          const SizedBox(height: 12),
                          Text('Kota mengikuti profil EcoPatch.',
                              style: AppTheme.body(color: AppColors.inkMuted)),
                          if (_error case final error?) ...[
                            const SizedBox(height: 12),
                            Text(error,
                                style: AppTheme.body(color: AppColors.danger)),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                              style: ModuleFormStyle.primary,
                              onPressed: _saving ? null : _save,
                              child: Text(
                                  _saving ? 'Menyimpan…' : 'Simpan kebun')),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            style: ModuleFormStyle.cancel,
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Batal'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )),
      ),
    );
  }
}
