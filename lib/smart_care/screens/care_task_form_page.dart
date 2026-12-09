import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

/// Form tambah atau ubah tugas. Mengembalikan `true` lewat `Navigator.pop`
/// bila data tersimpan, supaya pemanggil memuat ulang daftar.
///
/// Tanaman dipilih dari My EcoPatch (`care-tasks/plants/`); nama tanaman dan
/// penanda outdoor diisi server dari tanaman yang dipilih.
class CareTaskFormPage extends StatefulWidget {
  const CareTaskFormPage({
    super.key,
    required this.service,
    this.task,
    this.initialDate,
  });

  final CareService service;

  /// Tugas yang diubah, atau null untuk membuat tugas baru.
  final CareTaskEntry? task;

  /// Tanggal awal untuk tugas baru (tanggal yang sedang dilihat).
  final DateTime? initialDate;

  @override
  State<CareTaskFormPage> createState() => _CareTaskFormPageState();
}

class _CareTaskFormPageState extends State<CareTaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesController;
  late String _taskType;
  late DateTime _dueDate;
  int? _plantId;

  List<CarePlant> _plants = const [];
  bool _plantsLoading = true;
  String? _plantsError;

  bool _saving = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  bool get _isEdit => widget.task != null;

  /// Tugas lama yang belum tertaut ke tanaman boleh tetap tanpa tanaman.
  bool get _plantOptional => _isEdit && widget.task!.patchPlant == null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _notesController = TextEditingController(text: task?.notes ?? '');
    _taskType = task?.taskType ?? CareTaskType.all.first.value;
    _plantId = task?.patchPlant;
    final base = task?.dueDate ?? widget.initialDate ?? DateTime.now();
    _dueDate = DateTime(base.year, base.month, base.day);
    _loadPlants();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadPlants() async {
    setState(() {
      _plantsLoading = true;
      _plantsError = null;
    });
    try {
      final plants = await widget.service.fetchPlants();
      if (!mounted) return;
      setState(() {
        _plants = _withCurrentPlant(plants);
        _plantsLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _plantsError = error.message;
        _plantsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _plantsError = 'Tidak bisa memuat daftar tanaman.';
        _plantsLoading = false;
      });
    }
  }

  /// Tanaman dari tugas yang diubah tetap bisa dipilih walau statusnya di My
  /// EcoPatch sudah berpindah dan server tidak lagi mendaftarkannya.
  List<CarePlant> _withCurrentPlant(List<CarePlant> plants) {
    final task = widget.task;
    final id = task?.patchPlant;
    if (task == null || id == null || plants.any((p) => p.id == id)) {
      return plants;
    }
    return [
      CarePlant(
        id: id,
        name: task.plantName,
        place: task.patchName,
        isOutdoor: task.isOutdoor,
      ),
      ...plants,
    ];
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var first = today.subtract(const Duration(days: careDateWindowDays));
    var last = today.add(const Duration(days: careDateWindowDays));
    // Tanggal tugas lama di luar jendela tetap harus bisa ditampilkan.
    if (_dueDate.isBefore(first)) first = _dueDate;
    if (_dueDate.isAfter(last)) last = _dueDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    setState(() => _dueDate = picked);
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _formError = null;
      _fieldErrors = const {};
    });

    try {
      if (_isEdit) {
        await widget.service.updateTask(
          widget.task!.id,
          patchPlant: _plantId,
          taskType: _taskType,
          dueDate: _dueDate,
          notes: _notesController.text,
        );
      } else {
        await widget.service.createTask(
          patchPlant: _plantId!,
          taskType: _taskType,
          dueDate: _dueDate,
          notes: _notesController.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _fieldErrors = error.fields;
        // Pesan umum hanya bila tidak ada error per field yang bisa ditunjuk.
        _formError = error.fields.isEmpty ? error.message : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = 'Tidak bisa terhubung ke server. Coba lagi.';
      });
    }
  }

  String? _serverError(String field) {
    final messages = _fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.join('\n');
  }

  Widget _plantField() {
    if (_plantsLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_plantsError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _plantsError!,
            key: const Key('plants-error'),
            style: AppTheme.body(color: AppColors.danger),
          ),
          TextButton(
            key: const Key('plants-retry'),
            onPressed: _loadPlants,
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }

    if (_plants.isEmpty && !_plantOptional) {
      return Container(
        key: const Key('plants-empty'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface300,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'Belum ada tanaman yang sedang ditanam. Tambahkan tanaman di '
          'My EcoPatch dulu (status Ditanam atau Tumbuh), lalu buat tugasnya di sini.',
          style: AppTheme.body(fontSize: 13),
        ),
      );
    }

    return DropdownButtonFormField<int>(
      key: const Key('field-plant'),
      initialValue: _plants.any((p) => p.id == _plantId) ? _plantId : null,
      isExpanded: true,
      dropdownColor: ModuleFormStyle.menuColor,
      borderRadius: ModuleFormStyle.menuRadius,
      icon: ModuleFormStyle.dropdownIcon,
      decoration: ModuleFormStyle.field(
        labelText: 'Tanaman',
        errorText: _serverError('patch_plant'),
      ),
      hint: const Text('Pilih tanaman'),
      items: [
        for (final plant in _plants)
          DropdownMenuItem(value: plant.id, child: Text(plant.label)),
      ],
      onChanged: _saving ? null : (value) => setState(() => _plantId = value),
      validator: (value) =>
          value == null && !_plantOptional ? 'Pilih tanamannya dulu.' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final types = CareTaskType.withCurrent(widget.task);
    final canSubmit = !_saving &&
        !_plantsLoading &&
        _plantsError == null &&
        (_plants.isNotEmpty || _plantOptional);

    return Scaffold(
      backgroundColor: ModuleFormStyle.backgroundColor,
      appBar: AppBar(
          backgroundColor: ModuleFormStyle.appBarColor,
          foregroundColor: ModuleFormStyle.appBarForeground,
          title: Text(_isEdit ? 'Ubah tugas' : 'Tugas baru')),
      body: DecoratedBox(
          decoration: ModuleFormStyle.background,
          child: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  Container(
                    key: const Key('care-task-form-card'),
                    decoration: ModuleFormStyle.card(),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _plantField(),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: const Key('field-type'),
                          isExpanded: true,
                          dropdownColor: ModuleFormStyle.menuColor,
                          borderRadius: ModuleFormStyle.menuRadius,
                          icon: ModuleFormStyle.dropdownIcon,
                          initialValue: _taskType,
                          decoration: ModuleFormStyle.field(
                            labelText: 'Jenis tugas',
                            errorText: _serverError('task_type'),
                          ),
                          items: [
                            for (final type in types)
                              DropdownMenuItem(
                                  value: type.value, child: Text(type.label)),
                          ],
                          onChanged: _saving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _taskType = value);
                                  }
                                },
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          key: const Key('field-date'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: _saving ? null : _pickDate,
                          child: InputDecorator(
                            decoration: ModuleFormStyle.field(
                              labelText: 'Tanggal',
                              helperText:
                                  'Maksimal $careDateWindowDays hari dari hari ini.',
                              suffixIcon:
                                  const Icon(Icons.calendar_today_outlined),
                              errorText: _serverError('due_date'),
                            ),
                            child: Text(
                              CareFormat.dateWithDay(_dueDate),
                              style: AppTheme.body(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('field-notes'),
                          controller: _notesController,
                          enabled: !_saving,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 500,
                          decoration: ModuleFormStyle.field(
                            labelText: 'Catatan (opsional)',
                            errorText: _serverError('notes'),
                          ),
                        ),
                        if (_formError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _formError!,
                            key: const Key('form-error'),
                            style: AppTheme.body(color: AppColors.danger),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: ModuleFormStyle.primary,
                    key: const Key('submit'),
                    onPressed: canSubmit ? _submit : null,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEdit ? 'Simpan perubahan' : 'Simpan tugas'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: ModuleFormStyle.cancel,
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ),
          )),
    );
  }
}
