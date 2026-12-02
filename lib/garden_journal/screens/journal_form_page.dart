import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/models/journal_image.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman form tambah / ubah catatan jurnal (matching web `form.html`).
class JournalFormPage extends StatefulWidget {
  final JournalProvider provider;
  final GardenJournalEntry? existingEntry;
  final String? initialPlantName;

  const JournalFormPage({
    super.key,
    required this.provider,
    this.existingEntry,
    this.initialPlantName,
  });

  @override
  State<JournalFormPage> createState() => _JournalFormPageState();
}

class _JournalFormPageState extends State<JournalFormPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _plantNameController;
  late TextEditingController _ecopatchNameController;
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late TextEditingController _heightController;

  late DateTime _selectedDate;
  late String _selectedCondition;
  late String _selectedCoverPattern;
  late String _coverColor;

  XFile? _pickedImage;
  JournalImage? _validatedImage;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEntry;

    _plantNameController = TextEditingController(
      text: e?.plantName ?? widget.initialPlantName ?? '',
    );
    _ecopatchNameController = TextEditingController(text: e?.ecopatchName ?? '');
    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _heightController = TextEditingController(
      text: e?.plantHeight != null ? e!.plantHeight.toString() : '',
    );

    _selectedDate = e?.date ?? DateTime.now();
    _selectedCondition = e?.plantCondition ?? 'healthy';
    _selectedCoverPattern = e?.coverPattern ?? 'flowers';
    _coverColor = e?.coverColor ?? '';
  }

  @override
  void dispose() {
    _plantNameController.dispose();
    _ecopatchNameController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final image = JournalImage(bytes: bytes, filename: file.name);
      final error = image.error;
      if (error != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: AppColors.danger,
            ),
          );
        }
        return;
      }
      if (mounted) {
        setState(() {
          _pickedImage = file;
          _validatedImage = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih foto: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.brand600),
                title: const Text('Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.brand600),
                title: const Text('Galeri / File'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_pickedImage != null || (widget.existingEntry?.image != null))
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                  title: const Text('Hapus Foto Terpilih'),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _pickedImage = null;
                      _validatedImage = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.brand600,
              onPrimary: Colors.white,
              surface: AppColors.surface200,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      double? plantHeight;
      if (_heightController.text.trim().isNotEmpty) {
        plantHeight = double.tryParse(_heightController.text.trim());
      }

      final imageBytes = _validatedImage?.bytes ??
          (_pickedImage != null ? await _pickedImage!.readAsBytes() : null);
      final imageName = _validatedImage?.uploadFilename ?? _pickedImage?.name;
      final selectedColor =
          _selectedCoverPattern == 'solid' ? _coverColor : '';

      if (_isEdit) {
        await widget.provider.updateEntry(
          widget.existingEntry!.id,
          plantName: _plantNameController.text.trim(),
          date: _selectedDate,
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          plantCondition: _selectedCondition,
          plantHeight: plantHeight,
          ecopatchName: _ecopatchNameController.text.trim(),
          coverPattern: _selectedCoverPattern,
          coverColor: selectedColor,
          image: imageBytes,
          imageName: imageName,
        );
      } else {
        await widget.provider.createEntry(
          plantName: _plantNameController.text.trim(),
          date: _selectedDate,
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          plantCondition: _selectedCondition,
          plantHeight: plantHeight,
          ecopatchName: _ecopatchNameController.text.trim(),
          coverPattern: _selectedCoverPattern,
          coverColor: selectedColor,
          image: imageBytes,
          imageName: imageName,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEdit ? 'Catatan berhasil diperbarui' : 'Catatan berhasil dibuat',
            ),
            backgroundColor: AppColors.brand600,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface100,
      appBar: AppBar(
        backgroundColor: AppColors.surface100,
        elevation: 0,
        title: Text(
          _isEdit ? 'Edit Catatan Jurnal' : 'Tulis Jurnal Baru',
          style: AppTheme.heading(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.card(),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Tanaman (Wajib)
                  _buildLabel('Nama Tanaman *', 'Contoh: Monstera Deliciosa, Tomat Ceri'),
                  TextFormField(
                    controller: _plantNameController,
                    decoration: _inputDecoration(
                      hint: 'cth: Monstera Deliciosa',
                      icon: Icons.local_florist_outlined,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama tanaman wajib diisi.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Nama EcoPatch (Opsional)
                  _buildLabel('Nama EcoPatch', 'Kebun tempat tanamanmu tumbuh'),
                  TextFormField(
                    controller: _ecopatchNameController,
                    decoration: _inputDecoration(
                      hint: 'cth: Balkon Timur',
                      icon: Icons.yard_outlined,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tanggal & Kondisi Tanaman (Column untuk mobile safety)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tanggal
                      _buildLabel('Tanggal *'),
                      InkWell(
                        onTap: _selectDate,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                size: 16,
                                color: AppColors.brand600,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}",
                                style: AppTheme.body(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Kondisi Tanaman
                      _buildLabel('Kondisi Tanaman'),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCondition,
                        isExpanded: true,
                        decoration: _inputDecoration(),
                        dropdownColor: AppColors.surface200,
                        items: PlantConditionOption.all.map((opt) {
                          return DropdownMenuItem(
                            value: opt.value,
                            child: Text(
                              opt.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 13,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedCondition = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Tinggi Tanaman (cm)
                  _buildLabel('Ukuran / Tinggi Tanaman (cm)', 'Opsional, untuk grafik pertumbuhan'),
                  TextFormField(
                    controller: _heightController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _inputDecoration(
                      hint: 'cth: 24.5',
                      icon: Icons.straighten,
                    ),
                    validator: (val) {
                      if (val != null && val.trim().isNotEmpty) {
                        final num = double.tryParse(val.trim());
                        if (num == null) return 'Harus berupa angka valid.';
                        if (num < 0) return 'Ukuran tidak boleh negatif.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Judul Catatan (Wajib)
                  _buildLabel('Judul Catatan *', 'Ringkasan cerita hari ini'),
                  TextFormField(
                    controller: _titleController,
                    decoration: _inputDecoration(
                      hint: 'cth: Daun baru mulai mekar',
                      icon: Icons.title,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Judul catatan wajib diisi.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Isi Catatan (Wajib)
                  _buildLabel('Catatan Perkembangan *', 'Ceritakan apa yang kamu lihat dan lakukan'),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Ada tunas baru? Sudah disiram pupuk? Tulis detailnya di sini...',
                      hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.brand600, width: 1.6),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Catatan wajib diisi.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // Pilihan Sampul Buku (Cover Pattern)
                  _buildLabel('Pilihan Sampul Buku (Cover Pattern)', 'Motif cover buku untuk tanaman ini'),
                  SizedBox(
                    height: 54,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: CoverPatternOption.all.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (ctx, idx) {
                        final opt = CoverPatternOption.all[idx];
                        final isSelected = _selectedCoverPattern == opt.value;
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedCoverPattern = opt.value;
                              if (opt.value == 'solid' && _coverColor.isEmpty) {
                                _coverColor =
                                    CoverPatternOption.solidColorPalette.first;
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 80,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                            decoration: BoxDecoration(
                              color: opt.primaryColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: isSelected ? 2.5 : 0,
                              ),
                              boxShadow: [
                                if (isSelected)
                                  const BoxShadow(
                                    color: Color(0x40000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                opt.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'PlusJakartaSans',
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  if (_selectedCoverPattern == 'solid') ...[
                    const SizedBox(height: 12),
                    _buildLabel('Pilih Warna Sampul Polos', 'Palet warna EcoPatch'),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: CoverPatternOption.solidColorPalette.map((hex) {
                        final selected = _coverColor.toUpperCase() == hex;
                        final color = Color(
                          int.parse('FF${hex.replaceAll('#', '')}', radix: 16),
                        );
                        return InkWell(
                          onTap: () => setState(() => _coverColor = hex),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected ? AppColors.ink : Colors.white,
                                width: selected ? 2.5 : 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 3,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: selected
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Upload Foto
                  _buildLabel('Foto Tanaman (Opsional)', 'JPG, PNG atau WebP (Maks 5 MB)'),
                  InkWell(
                    onTap: _showImageSourceSheet,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6EE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.border,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        children: [
                          if (_pickedImage != null) ...[
                            const Icon(Icons.check_circle, color: AppColors.brand600, size: 28),
                            const SizedBox(height: 6),
                            Text(
                              _pickedImage!.name,
                              style: AppTheme.body(fontSize: 12, fontWeight: FontWeight.w600),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ketuk untuk mengganti foto',
                              style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
                            ),
                          ] else if (widget.existingEntry?.image != null) ...[
                            const Icon(Icons.image, color: AppColors.brand600, size: 28),
                            const SizedBox(height: 6),
                            Text(
                              'Sudah ada foto tersimpan',
                              style: AppTheme.body(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ketuk untuk mengganti foto baru',
                              style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
                            ),
                          ] else ...[
                            const Icon(Icons.add_a_photo_outlined, color: AppColors.brand600, size: 30),
                            const SizedBox(height: 8),
                            Text(
                              'Ambil Foto atau Pilih dari Galeri',
                              style: AppTheme.heading(fontSize: 13, color: AppColors.brand600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Tombol Simpan
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 1,
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdit ? 'Simpan Perubahan' : 'Terbitkan Catatan',
                              style: AppTheme.heading(fontSize: 15, color: Colors.white),
                            ),
                    ),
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

  Widget _buildLabel(String title, [String? hint]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.body(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          if (hint != null)
            Text(
              hint,
              style: AppTheme.body(
                fontSize: 11,
                color: AppColors.inkMuted,
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint, IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
      prefixIcon: icon != null ? Icon(icon, size: 18, color: AppColors.brand600) : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.brand600, width: 1.6),
      ),
    );
  }
}
