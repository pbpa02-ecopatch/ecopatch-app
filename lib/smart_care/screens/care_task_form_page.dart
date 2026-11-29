import 'package:flutter/material.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Form tambah atau ubah tugas. Mengembalikan `true` lewat `Navigator.pop`
/// bila data tersimpan, supaya pemanggil memuat ulang daftar.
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
  late final TextEditingController _plantController;
  late final TextEditingController _notesController;
  late String _taskType;
  late DateTime _dueDate;
  late bool _isOutdoor;

  bool _saving = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _plantController = TextEditingController(text: task?.plantName ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _taskType = task?.taskType ?? CareTaskType.all.first.value;
    _isOutdoor = task?.isOutdoor ?? true;
    final fallback = widget.initialDate ?? DateTime.now();
    final base = task?.dueDate ?? fallback;
    _dueDate = DateTime(base.year, base.month, base.day);
  }

  @override
  void dispose() {
    _plantController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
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
          plantName: _plantController.text,
          taskType: _taskType,
          dueDate: _dueDate,
          isOutdoor: _isOutdoor,
          notes: _notesController.text,
        );
      } else {
        await widget.service.createTask(
          plantName: _plantController.text,
          taskType: _taskType,
          dueDate: _dueDate,
          isOutdoor: _isOutdoor,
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

  @override
  Widget build(BuildContext context) {
    final types = CareTaskType.withCurrent(widget.task);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah tugas' : 'Tugas baru')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              TextFormField(
                key: const Key('field-plant'),
                controller: _plantController,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Nama tanaman',
                  hintText: 'Contoh: Cabai rawit',
                  errorText: _serverError('plant_name'),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Nama tanaman wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('field-type'),
                initialValue: _taskType,
                decoration: InputDecoration(
                  labelText: 'Jenis tugas',
                  errorText: _serverError('task_type'),
                ),
                items: [
                  for (final type in types)
                    DropdownMenuItem(value: type.value, child: Text(type.label)),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _taskType = value);
                      },
              ),
              const SizedBox(height: 16),
              InkWell(
                key: const Key('field-date'),
                borderRadius: BorderRadius.circular(12),
                onTap: _saving ? null : _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal',
                    suffixIcon: const Icon(Icons.calendar_today_outlined),
                    errorText: _serverError('due_date'),
                  ),
                  child: Text(
                    CareFormat.dateWithDay(_dueDate),
                    style: AppTheme.body(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('field-outdoor'),
                contentPadding: EdgeInsets.zero,
                title: Text('Tanaman outdoor', style: AppTheme.body()),
                subtitle: Text(
                  'Saran cuaca hanya berlaku untuk tanaman di luar ruangan.',
                  style: AppTheme.body(fontSize: 12.5, color: AppColors.inkMuted),
                ),
                value: _isOutdoor,
                onChanged:
                    _saving ? null : (value) => setState(() => _isOutdoor = value),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('field-notes'),
                controller: _notesController,
                enabled: !_saving,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Catatan (opsional)',
                  errorText: _serverError('notes'),
                ),
              ),
              if (_formError != null) ...[
                const SizedBox(height: 16),
                Text(
                  _formError!,
                  key: const Key('form-error'),
                  style: AppTheme.body(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('submit'),
                onPressed: _saving ? null : _submit,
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
            ],
          ),
        ),
      ),
    );
  }
}
