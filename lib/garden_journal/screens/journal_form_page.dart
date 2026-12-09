// Ringkasan isi file:
// - Siapkan formulir sesuai mode buku baru, tambah catatan, atau edit.
// - Untuk buku baru, pilih EcoPatch, tanaman, dan sampul sebelum menulis.
// - Isi perkembangan tanaman dan foto opsional, lalu simpan catatan.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/models/journal_image.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_artwork.dart';
import 'package:ecopatch_app/garden_journal/widgets/cover_picker_sheet.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman form tambah / ubah catatan jurnal (matching web `form.html`).
///
/// - **Create baru** (`existingEntry == null && initialPlantName == null`):
///   2 tahap — Tahap 1 (`Setup Buku & Kebun`: pilih sampul, EcoPatch, & tanaman
///   yang terdaftar di EcoPatch), lalu Tahap 2 (`Lembar Catatan`).
/// - **Tambah ke buku** (`initialPlantName != null`) & **Edit** (`existingEntry != null`):
///   Langsung ke form catatan tanpa mengulang Tahap 1.
class JournalFormPage extends StatefulWidget {
  final JournalProvider provider;
  final GardenJournalEntry? existingEntry;
  final String? initialPlantName;
  final String? initialEcopatchName;

  const JournalFormPage({
    super.key,
    required this.provider,
    this.existingEntry,
    this.initialPlantName,
    this.initialEcopatchName,
  });

  @override
  State<JournalFormPage> createState() => _JournalFormPageState();
}

class _JournalFormPageState extends State<JournalFormPage> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late TextEditingController _heightController;

  String? _selectedEcopatch;
  String? _selectedPlant;

  late DateTime _selectedDate;
  late String _selectedCondition;
  late String _selectedCoverPattern;
  late String _coverColor;

  int _currentStep = 1;
  XFile? _pickedImage;
  JournalImage? _validatedImage;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existingEntry != null;
  bool get _isAddToExistingBook => !_isEdit && widget.initialPlantName != null;
  bool get _needsTwoStepSetup => !_isEdit && widget.initialPlantName == null;

  List<String> get _ecopatchOptions {
    final names = <String>{};
    for (final name in widget.provider.ecopatchNames) {
      if (name.trim().isNotEmpty) {
        names.add(name.trim());
      }
    }
    for (final p in widget.provider.userPlants) {
      if (p.ecopatchName.trim().isNotEmpty) {
        names.add(p.ecopatchName.trim());
      }
    }
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  List<String> _plantsForEcopatch(String? ecopatchName) {
    if (ecopatchName == null || ecopatchName.trim().isEmpty) return const [];
    final target = ecopatchName.trim().toLowerCase();
    final names = <String>{};
    for (final p in widget.provider.userPlants) {
      if (p.ecopatchName.trim().toLowerCase() == target &&
          p.plantName.trim().isNotEmpty) {
        names.add(p.plantName.trim());
      }
    }
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  // Isi data awal sesuai mode agar pengguna bisa lanjut dari buku atau catatan yang dibuka.
  @override
  void initState() {
    super.initState();
    final e = widget.existingEntry;

    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _heightController = TextEditingController(
      text: e?.plantHeight != null ? e!.plantHeight.toString() : '',
    );

    _selectedDate = e?.date ?? DateTime.now();
    _selectedCondition = e?.plantCondition ?? 'healthy';
    _selectedCoverPattern = e?.coverPattern ?? 'flowers';
    _coverColor = e?.coverColor ?? '';

    if (_isEdit) {
      _selectedPlant = e!.plantName;
      _selectedEcopatch = e.ecopatchName;
      _currentStep = 2;
    } else if (_isAddToExistingBook) {
      _selectedPlant = widget.initialPlantName;
      final existingBook = _findExistingBook(
        widget.initialPlantName!,
        ecopatchName: widget.initialEcopatchName,
      );
      if (existingBook != null) {
        _selectedEcopatch = existingBook.ecopatchName;
        _selectedCoverPattern = existingBook.coverPattern;
        _coverColor = existingBook.coverColor;
      } else {
        _selectedEcopatch = widget.initialEcopatchName;
        if (_selectedEcopatch == null || _selectedEcopatch!.isEmpty) {
          final match = widget.provider.userPlants.where(
            (p) =>
                p.plantName.toLowerCase() ==
                widget.initialPlantName!.trim().toLowerCase(),
          );
          if (match.isNotEmpty) {
            _selectedEcopatch = match.first.ecopatchName;
          }
        }
      }
      _currentStep = 2;
    } else {
      // Create baru: mulai di Tahap 1 (Setup Buku & Kebun)
      final patches = _ecopatchOptions;
      if (patches.isNotEmpty) {
        _selectedEcopatch = patches.first;
      }
      _currentStep = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.provider.loadData(silent: true);
        }
      });
    }
  }

  GardenJournalBook? _findExistingBook(
    String plantName, {
    String? ecopatchName,
  }) {
    final lowerPlant = plantName.trim().toLowerCase();
    final lowerPatch = ecopatchName?.trim().toLowerCase();
    for (final b in widget.provider.books) {
      if (b.plantName.trim().toLowerCase() != lowerPlant) continue;
      if (lowerPatch != null &&
          b.ecopatchName.trim().toLowerCase() != lowerPatch) {
        continue;
      }
      return b;
    }
    return null;
  }

  void _syncCoverFromExistingBook(String plantName, {String? ecopatchName}) {
    final existing = _findExistingBook(
      plantName,
      ecopatchName: ecopatchName ?? _selectedEcopatch,
    );
    if (existing != null) {
      _selectedCoverPattern = existing.coverPattern;
      _coverColor = existing.coverColor;
    } else {
      _selectedCoverPattern = 'flowers';
      _coverColor = '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  // Cek jenis dan ukuran foto dari kamera atau galeri sebelum dipakai.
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
                title: const Text('Kamera belakang'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.photo_library, color: AppColors.brand600),
                title: const Text('Galeri / File'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_pickedImage != null || widget.existingEntry?.image != null)
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: AppColors.danger),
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

  Future<void> _showCoverPickerSheet() async {
    final result = await CoverPickerSheet.show(
      context,
      initialPattern: _selectedCoverPattern,
      initialColor: _coverColor,
    );
    if (result != null && mounted) {
      setState(() {
        _selectedCoverPattern = result.pattern;
        _coverColor = result.coverColor;
      });
    }
  }

  Future<void> _selectDate() async {
    final first = DateTime(2020);
    final last = DateTime.now().add(const Duration(days: 1));
    final safeInitial = _selectedDate.isBefore(first)
        ? first
        : (_selectedDate.isAfter(last) ? last : _selectedDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: first,
      lastDate: last,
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

  // Pastikan pilihan di langkah pertama sudah valid sebelum masuk ke isi catatan.
  void _goToStep2() {
    if (!_step1FormKey.currentState!.validate()) return;
    setState(() {
      _currentStep = 2;
    });
  }

  // Validasi catatan, kirim sesuai mode tambah atau edit, lalu kembali saat berhasil.
  Future<void> _submit() async {
    if (!_step2FormKey.currentState!.validate()) return;

    final plantName = _selectedPlant?.trim() ?? '';
    final ecopatchName = _selectedEcopatch?.trim() ?? '';
    if (plantName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tanaman dari EcoPatch terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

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
          plantName: plantName,
          date: _selectedDate,
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          plantCondition: _selectedCondition,
          plantHeight: plantHeight,
          ecopatchName: ecopatchName,
          coverPattern: _selectedCoverPattern,
          coverColor: selectedColor,
          image: imageBytes,
          imageName: imageName,
        );
      } else {
        await widget.provider.createEntry(
          plantName: plantName,
          date: _selectedDate,
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          plantCondition: _selectedCondition,
          plantHeight: plantHeight,
          ecopatchName: ecopatchName,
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

  String _conditionIndoLabel(PlantConditionOption opt) {
    switch (opt.value) {
      case 'healthy':
        return 'Sehat';
      case 'needs_attention':
        return 'Perlu perhatian';
      case 'wilting':
        return 'Layu';
      case 'flowering':
        return 'Berbunga';
      case 'fruiting':
        return 'Berbuah';
      case 'ready_to_harvest':
        return 'Siap panen';
      default:
        return opt.label;
    }
  }

  @override
  Widget build(BuildContext context) {
    final headerTitle = _isEdit
        ? 'Edit Catatan Jurnal'
        : (_isAddToExistingBook
            ? 'Tambah Catatan: ${widget.initialPlantName}'
            : 'Tulis Jurnal Baru');

    return Scaffold(
      backgroundColor: AppColors.surface100,
      appBar: AppBar(
        backgroundColor: AppColors.surface100,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Kembali ke Garden Journal',
          style: AppTheme.body(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.provider,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_needsTwoStepSetup) ...[
                        _buildStepperHeader(),
                        const SizedBox(height: 18),
                      ],
                      Text(
                        headerTitle,
                        style: AppTheme.heading(fontSize: 22),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Catat pertumbuhan tanamanmu bersama Petak',
                        style: AppTheme.body(
                          fontSize: 13,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_needsTwoStepSetup && _currentStep == 1)
                        _buildStep1Setup()
                      else
                        _buildStep2Notes(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStepperHeader() {
    final step2Active = _currentStep == 2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6EE),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _stepBadge(number: '1', active: true),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '1. Setup Buku & Kebun',
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.brand600,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('·', style: TextStyle(color: AppColors.inkMuted)),
          ),
          _stepBadge(number: '2', active: step2Active),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '2. Lembar Catatan',
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                fontSize: 11.5,
                fontWeight: step2Active ? FontWeight.w700 : FontWeight.w500,
                color: step2Active ? AppColors.brand600 : AppColors.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBadge({required String number, required bool active}) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: active
            ? AppColors.brand600
            : AppColors.brand300.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          number,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : AppColors.inkMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildMiniCoverThumbnail() {
    return Container(
      width: 34,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: BookCoverArtwork(
        pattern: _selectedCoverPattern,
        coverColor: _coverColor,
        borderRadius: BorderRadius.circular(5),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 6,
            height: double.infinity,
            color: Colors.black.withValues(alpha: 0.14),
          ),
        ),
      ),
    );
  }

  // Pilih EcoPatch dan tanaman, lalu atur tampilan sampul buku.
  Widget _buildStep1Setup() {
    final patches = _ecopatchOptions;
    final plants = _plantsForEcopatch(_selectedEcopatch);
    final coverOption = CoverPatternOption.fromValue(_selectedCoverPattern);

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(
            'Sampul Buku Jurnal',
            'Pilih motif atau warna sampul favoritmu untuk tanaman ini:',
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6EE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _buildMiniCoverThumbnail(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coverOption.label,
                        style: AppTheme.heading(fontSize: 14),
                      ),
                      Text(
                        'Sampul buku jurnalmu',
                        style: AppTheme.body(
                          fontSize: 11.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _showCoverPickerSheet,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  child: const Text(
                    'Ganti sampul',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_selectedPlant != null &&
              _findExistingBook(
                    _selectedPlant!,
                    ecopatchName: _selectedEcopatch,
                  ) !=
                  null &&
              _findExistingBook(
                    _selectedPlant!,
                    ecopatchName: _selectedEcopatch,
                  )!
                      .totalEntries >
                  0) ...[
            Builder(
              builder: (context) {
                final existing = _findExistingBook(
                  _selectedPlant!,
                  ecopatchName: _selectedEcopatch,
                )!;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brand300.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.brand600.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 17,
                          color: AppColors.brand600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: AppTheme.body(
                              fontSize: 12,
                              color: AppColors.ink,
                              height: 1.4,
                            ),
                            children: [
                              const TextSpan(text: 'Buku untuk '),
                              TextSpan(
                                text: existing.plantName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(text: ' sudah ada ('),
                              TextSpan(
                                text: '${existing.totalEntries}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(
                                text:
                                    ' lembar). Sampul otomatis disinkronkan, catatan baru akan ditambahkan ke buku ini.',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          // EcoPatch * (Dropdown dari EcoPatch milik user)
          _buildLabel('EcoPatch *'),
          _buildWebDropdownField(
            key: ValueKey('ep-$_selectedEcopatch'),
            value: patches.contains(_selectedEcopatch) ? _selectedEcopatch : null,
            hint: 'Pilih EcoPatch...',
            options: patches,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Pilih lokasi EcoPatch terlebih dahulu.';
              }
              return null;
            },
            onSelected: (val) {
              setState(() {
                _selectedEcopatch = val;
                final nextPlants = _plantsForEcopatch(val);
                if (!nextPlants.contains(_selectedPlant)) {
                  _selectedPlant =
                      nextPlants.length == 1 ? nextPlants.first : null;
                }
                if (_selectedPlant != null) {
                  _syncCoverFromExistingBook(
                    _selectedPlant!,
                    ecopatchName: val,
                  );
                } else {
                  _selectedCoverPattern = 'flowers';
                  _coverColor = '';
                }
              });
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih lokasi EcoPatch tempat tanamanmu tumbuh.',
            style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
          ),

          const SizedBox(height: 16),

          // Nama Tanaman * (Dropdown dari tanaman yang terdaftar di EcoPatch terpilih)
          _buildLabel('Nama Tanaman *'),
          _buildWebDropdownField(
            key: ValueKey('pl-$_selectedEcopatch-$_selectedPlant'),
            value: plants.contains(_selectedPlant) ? _selectedPlant : null,
            hint: 'Pilih tanaman...',
            options: plants,
            showExistingBadge: true,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Pilih tanaman dari EcoPatch terlebih dahulu.';
              }
              return null;
            },
            onSelected: (val) {
              setState(() {
                _selectedPlant = val;
                _syncCoverFromExistingBook(
                  val,
                  ecopatchName: _selectedEcopatch,
                );
              });
            },
          ),
          const SizedBox(height: 4),
          Text(
            plants.isEmpty
                ? 'Belum ada tanaman di kebun ini. Tambahkan tanaman di My EcoPatch dulu.'
                : 'Pilih tanaman yang terdaftar di EcoPatch kamu.',
            style: AppTheme.body(
              fontSize: 11,
              color: plants.isEmpty ? AppColors.danger : AppColors.inkMuted,
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _goToStep2,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Lanjut ke Catatan'),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Catat kondisi dan perkembangan tanaman. Foto dan tinggi bisa ditambahkan bila ada.
  Widget _buildStep2Notes() {
    final plantLabel = _selectedPlant ?? '';
    final patchLabel = _selectedEcopatch ?? '';

    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner buku terpilih
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.brand300.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _buildMiniCoverThumbnail(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Buku Jurnal Tanaman',
                        style: AppTheme.body(
                          fontSize: 11.5,
                          color: AppColors.brand600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          style: AppTheme.heading(
                            fontSize: 14,
                            color: AppColors.ink,
                          ),
                          children: [
                            TextSpan(text: plantLabel),
                            if (patchLabel.isNotEmpty)
                              TextSpan(
                                text: ' @ $patchLabel',
                                style: AppTheme.body(
                                  fontSize: 13,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_needsTwoStepSetup) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _currentStep = 1),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label: const Text(
                      'Ubah Setup /\nSampul',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      backgroundColor: Colors.white.withValues(alpha: 0.65),
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Judul Catatan *
          _buildLabel('Judul Catatan *'),
          TextFormField(
            controller: _titleController,
            decoration: _inputDecoration(hint: 'cth: Daun baru mulai merekah'),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Judul catatan wajib diisi.';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Tanggal *
          _buildLabel('Tanggal *'),
          InkWell(
            onTap: _selectDate,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                      style: AppTheme.body(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.inkMuted,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Ukuran / Tinggi Tanaman (opsional)
          _buildLabel('Ukuran / Tinggi Tanaman (opsional)'),
          TextFormField(
            controller: _heightController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: false,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: _inputDecoration(hint: 'cth: 15').copyWith(
              suffixText: 'cm',
              suffixStyle: AppTheme.body(
                fontSize: 13,
                color: AppColors.inkMuted,
              ),
            ),
            validator: (val) {
              if (val != null && val.trim().isNotEmpty) {
                final trimmed = val.trim();
                if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(trimmed)) {
                  return 'Tinggi tanaman harus berupa angka positif (contoh: 15 atau 15.5).';
                }
                final num = double.tryParse(trimmed);
                if (num == null || num.isNaN || num.isInfinite) {
                  return 'Harus berupa angka valid.';
                }
                if (num < 0) return 'Ukuran tidak boleh negatif.';
              }
              return null;
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Tinggi batang, panjang sulur, atau bentang tanaman dalam cm.',
            style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
          ),

          const SizedBox(height: 16),

          // Kondisi tanaman * (3 kolom di desktop, 2 kolom di mobile, tinggi tetap)
          _buildLabel('Kondisi tanaman *'),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 560 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 94,
                ),
                itemCount: PlantConditionOption.all.length,
                itemBuilder: (ctx, idx) {
              final opt = PlantConditionOption.all[idx];
              final isSelected = _selectedCondition == opt.value;
              return InkWell(
                onTap: () => setState(() => _selectedCondition = opt.value),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.brand300.withValues(alpha: 0.35)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppColors.brand600 : AppColors.border,
                      width: isSelected ? 1.6 : 1.0,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        _conditionMascotAsset(opt.value),
                        width: 42,
                        height: 42,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _conditionIndoLabel(opt),
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected
                              ? AppColors.brand600
                              : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
            },
          ),

          const SizedBox(height: 16),

          // Catatan jurnal *
          _buildLabel('Catatan jurnal *'),
          TextFormField(
            controller: _notesController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'Ada daun baru? Perlu disiram? Tulis apa yang kamu lihat hari ini.',
              hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.brand600, width: 1.6),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Catatan wajib diisi.';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Foto tanaman (opsional)
          _buildLabel('Foto tanaman (opsional)'),
          InkWell(
            onTap: _showImageSourceSheet,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6EE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.brand300.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _pickedImage != null || widget.existingEntry?.image != null
                          ? Icons.check_circle
                          : Icons.photo_camera_outlined,
                      color: AppColors.brand600,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pickedImage != null
                              ? _pickedImage!.name
                              : (widget.existingEntry?.image != null
                                  ? 'Sudah ada foto tersimpan'
                                  : 'Pilih foto tanaman'),
                          style: AppTheme.heading(fontSize: 13.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'JPG/PNG, maks 5 MB. Foto tanaman bikin jurnalmu lebih hidup.',
                          style: AppTheme.body(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 16),
                label: const Text('Kamera belakang'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 16),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          if (_needsTwoStepSetup) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _currentStep = 1),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Kembali ke Setup'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(
                _isEdit ? 'Simpan Perubahan' : 'Simpan ke Buku',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _conditionMascotAsset(String value) {
    switch (value) {
      case 'needs_attention':
        return 'assets/garden_journal/petak-penasaran.png';
      case 'wilting':
        return 'assets/garden_journal/petak-layu.png';
      case 'flowering':
        return 'assets/garden_journal/petak-semangat.png';
      case 'fruiting':
      case 'ready_to_harvest':
        return 'assets/garden_journal/petak-bangga.png';
      case 'healthy':
      default:
        return 'assets/garden_journal/petak-senang.png';
    }
  }

  Widget _existingBookBadge(int totalEntries) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        'Buku Ada ($totalEntries lembar)',
        style: AppTheme.body(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.inkMuted,
        ),
      ),
    );
  }

  Widget _buildWebDropdownField({
    Key? key,
    required String? value,
    required String hint,
    required List<String> options,
    required ValueChanged<String> onSelected,
    required FormFieldValidator<String> validator,
    bool showExistingBadge = false,
  }) {
    return FormField<String>(
      key: key,
      initialValue: value,
      validator: validator,
      builder: (state) {
        final hasError = state.hasError;
        final selected = state.value;
        final existingSelected = showExistingBadge && selected != null
            ? _findExistingBook(selected, ecopatchName: _selectedEcopatch)
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, fieldConstraints) {
                return PopupMenuButton<String>(
                  enabled: options.isNotEmpty,
                  color: AppColors.surface200,
                  elevation: 6,
                  offset: const Offset(0, 6),
                  position: PopupMenuPosition.under,
                  constraints: BoxConstraints(
                    minWidth: fieldConstraints.maxWidth,
                    maxWidth: fieldConstraints.maxWidth,
                  ),
                  shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              onSelected: (val) {
                state.didChange(val);
                onSelected(val);
              },
              itemBuilder: (ctx) => options.map((name) {
                final isSelected = name == selected;
                final existing = showExistingBadge
                    ? _findExistingBook(name, ecopatchName: _selectedEcopatch)
                    : null;
                return PopupMenuItem<String>(
                  value: name,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.brand300.withValues(alpha: 0.45)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: AppTheme.body(
                            fontSize: 13.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.brand600
                                : AppColors.ink,
                          ),
                        ),
                        if (existing != null && existing.totalEntries > 0) ...[
                          const SizedBox(height: 4),
                          _existingBookBadge(existing.totalEntries),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasError
                        ? AppColors.danger
                        : (selected != null
                            ? AppColors.brand600
                            : AppColors.border),
                    width: (hasError || selected != null) ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: selected == null
                          ? Text(
                              hint,
                              style: AppTheme.body(
                                fontSize: 13.5,
                                color: AppColors.inkMuted,
                              ),
                            )
                          : Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    selected,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                if (existingSelected != null &&
                                    existingSelected.totalEntries > 0) ...[
                                  const SizedBox(width: 8),
                                  _existingBookBadge(
                                    existingSelected.totalEntries,
                                  ),
                                ],
                              ],
                            ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: AppColors.inkMuted,
                    ),
                  ],
                ),
              ),
            );
              },
            ),
            if (hasError) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  state.errorText!,
                  style: AppTheme.body(
                    fontSize: 11.5,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildLabel(String title, [String? hint]) {
    final isRequired = title.endsWith(' *');
    final baseTitle =
        isRequired ? title.substring(0, title.length - 2) : title;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: AppTheme.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
              children: [
                TextSpan(text: baseTitle),
                if (isRequired)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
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

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.brand600, width: 1.6),
      ),
    );
  }
}
