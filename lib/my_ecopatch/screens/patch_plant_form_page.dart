import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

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
  late Future<List<Plant>> _catalog = widget.service.fetchCatalog();
  int? _plant;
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
        'plant': _plant,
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
        appBar: AppBar(title: const Text('Tambah tanaman')),
        body: SafeArea(
          child: FutureBuilder<List<Plant>>(
            future: _catalog,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                    child: OutlinedButton(
                  onPressed: () => setState(() {
                    _catalog = widget.service.fetchCatalog();
                  }),
                  child: const Text('Coba muat Plant Library lagi'),
                ));
              }
              final plants = snapshot.data ?? [];
              if (plants.isEmpty) {
                return const Center(
                    child: Text('Belum ada tanaman di Plant Library.'));
              }
              return ListView(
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
                          DropdownButtonFormField<int>(
                            initialValue: _plant,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Pilih tanaman'),
                            items: [
                              for (final plant in plants)
                                DropdownMenuItem(
                                    value: plant.id,
                                    child: Text(plant.name,
                                        overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: _saving
                                ? null
                                : (value) => setState(() => _plant = value),
                            validator: (value) =>
                                value == null ? 'Pilih tanaman.' : null,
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
                                const InputDecoration(labelText: 'Jumlah'),
                            validator: (value) =>
                                (int.tryParse(value ?? '') ?? 0) < 1
                                    ? 'Jumlah minimal 1.'
                                    : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _status,
                            isExpanded: true,
                            decoration:
                                const InputDecoration(labelText: 'Status'),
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
                          OutlinedButton.icon(
                            onPressed: _saving ? null : _pickDate,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(_date == null
                                ? 'Tanggal tanam, opsional'
                                : MaterialLocalizations.of(context)
                                    .formatMediumDate(_date!)),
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
                            onPressed: _saving ? null : _save,
                            child:
                                Text(_saving ? 'Menyimpan…' : 'Simpan tanaman'),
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
    );
  }
}
