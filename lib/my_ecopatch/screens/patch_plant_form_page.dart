import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/my_ecopatch/screens/patch_plant_picker.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

class PatchPlantFormPage extends StatefulWidget {
  const PatchPlantFormPage(
      {super.key, required this.patchId, required this.service});

  final int patchId;
  final EcoPatchService service;

  @override
  State<PatchPlantFormPage> createState() => _PatchPlantFormPageState();
}

class _PatchPlantFormPageState extends State<PatchPlantFormPage> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  Plant? _plant;
  String _status = 'planned';
  DateTime? _date;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (mounted && date != null) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.addPlant(widget.patchId, {
        'plant': _plant?.id,
        'quantity': int.parse(_quantity.text),
        'status': _status,
        'planted_at': _date?.toIso8601String().split('T').first,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Tanaman belum bisa disimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: ModuleFormStyle.backgroundColor,
        appBar: AppBar(
            backgroundColor: ModuleFormStyle.appBarColor,
            foregroundColor: ModuleFormStyle.appBarForeground,
            title: const Text('Tambah tanaman')),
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
                          FormField<Plant>(
                            validator: (value) =>
                                value == null ? 'Pilih tanaman.' : null,
                            builder: (field) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                InkWell(
                                  borderRadius: ModuleFormStyle.fieldRadius,
                                  onTap: _saving
                                      ? null
                                      : () async {
                                          final plant =
                                              await Navigator.of(context)
                                                  .push<Plant>(
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    PatchPlantPicker(
                                                        library: widget
                                                            .service.library)),
                                          );
                                          if (!mounted ||
                                              !field.mounted ||
                                              plant == null) {
                                            return;
                                          }
                                          setState(() => _plant = plant);
                                          field.didChange(plant);
                                        },
                                  child: InputDecorator(
                                    isEmpty: _plant == null,
                                    decoration: ModuleFormStyle.field(
                                      label: const Text.rich(
                                        TextSpan(children: [
                                          TextSpan(text: 'Tanaman'),
                                          TextSpan(
                                            text: ' *',
                                            style: TextStyle(
                                                color: AppColors.danger),
                                          ),
                                        ]),
                                        semanticsLabel: 'Tanaman, wajib diisi',
                                      ),
                                      hintText: 'Pilih tanaman',
                                      errorText: field.errorText,
                                      suffixIcon: const Icon(Icons.search),
                                    ).copyWith(
                                        floatingLabelBehavior:
                                            FloatingLabelBehavior.always),
                                    child: Text(_plant?.name ?? '',
                                        style: AppTheme.body(fontSize: 14)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _quantity,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                ModuleFormStyle.field(labelText: 'Jumlah'),
                            validator: (value) =>
                                (int.tryParse(value ?? '') ?? 0) < 1
                                    ? 'Jumlah minimal 1.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _status,
                            isExpanded: true,
                            dropdownColor: ModuleFormStyle.menuColor,
                            borderRadius: ModuleFormStyle.menuRadius,
                            icon: ModuleFormStyle.dropdownIcon,
                            decoration:
                                ModuleFormStyle.field(labelText: 'Status'),
                            items: [
                              for (final entry in PatchPlant.statuses.entries)
                                DropdownMenuItem(
                                    value: entry.key, child: Text(entry.value)),
                            ],
                            onChanged: _saving
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => _status = value);
                                    }
                                  },
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            borderRadius: ModuleFormStyle.fieldRadius,
                            onTap: _saving ? null : _pickDate,
                            child: InputDecorator(
                              isEmpty: _date == null,
                              decoration: ModuleFormStyle.field(
                                labelText: 'Tanggal tanam, opsional',
                                suffixIcon:
                                    const Icon(Icons.calendar_today_outlined),
                              ),
                              child: Text(
                                  _date == null
                                      ? ''
                                      : MaterialLocalizations.of(context)
                                          .formatMediumDate(_date!),
                                  style: AppTheme.body(fontSize: 14)),
                            ),
                          ),
                          if (_date != null)
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _date = null),
                              child: const Text('Kosongkan tanggal'),
                            ),
                          if (_error case final error?)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(error,
                                  style:
                                      AppTheme.body(color: AppColors.danger)),
                            ),
                          const SizedBox(height: 16),
                          FilledButton(
                            style: ModuleFormStyle.primary,
                            onPressed: _saving ? null : _save,
                            child:
                                Text(_saving ? 'Menyimpan…' : 'Simpan tanaman'),
                          ),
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
