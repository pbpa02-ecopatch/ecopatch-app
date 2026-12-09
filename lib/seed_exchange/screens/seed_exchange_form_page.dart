import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_image.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_dropdown_field.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Sumber foto yang bisa dipilih pengguna.
typedef SeedExchangePickImage = Future<SeedExchangeImage?> Function(
    ImageSource source);

/// Form buat dan ubah listing Seed Exchange.
class SeedExchangeFormPage extends StatefulWidget {
  const SeedExchangeFormPage({
    super.key,
    this.listing,
    this.service,
    this.pickImage,
  });

  /// Null berarti membuat listing baru.
  final SeedExchange? listing;

  /// Dipakai test atau pemanggil yang ingin berbagi token dengan layar lain.
  final SeedExchangeService? service;

  /// Cara mengambil foto; default memakai galeri atau kamera perangkat.
  final SeedExchangePickImage? pickImage;

  /// True bila form dipakai mengubah listing yang sudah ada.
  bool get isEditing => listing != null;

  @override
  State<SeedExchangeFormPage> createState() => _SeedExchangeFormPageState();
}

/// State form: kontroler teks, pilihan dropdown, foto, dan status pengiriman.
///
/// Pada mode ubah, field diisi dari listing lama saat [initState].
class _SeedExchangeFormPageState extends State<SeedExchangeFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _plantController = TextEditingController();
  final _descriptionController = TextEditingController();

  late final SeedExchangeService _service;
  String? _itemType;
  String? _transactionType;
  String? _city;
  SeedExchangeImage? _image;
  String? _imageError;
  String? _serverError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? SeedExchangeService();

    final listing = widget.listing;
    if (listing == null) return;
    _titleController.text = listing.title;
    _plantController.text = listing.plantName;
    _descriptionController.text = listing.description;
    _itemType = listing.itemType.isEmpty ? null : listing.itemType;
    _transactionType =
        listing.transactionType.isEmpty ? null : listing.transactionType;
    _city = listing.city.isEmpty ? null : listing.city;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _plantController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Ambil foto dari galeri atau kamera, diperkecil maksimal 1600 px.
  Future<SeedExchangeImage?> _pickFromDevice(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    return SeedExchangeImage(
      bytes: await file.readAsBytes(),
      filename: file.name,
    );
  }

  /// Pilih foto lalu validasi lokal (ukuran dan format) sebelum ditampilkan.
  Future<void> _pick(ImageSource source) async {
    if (_isSubmitting) return;

    try {
      final picked = await (widget.pickImage ?? _pickFromDevice)(source);
      if (picked == null || !mounted) return;

      setState(() {
        _image = picked;
        _imageError = picked.error;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _imageError = 'Tidak bisa membuka foto. Coba lagi.';
      });
    }
  }

  /// Validasi form dan foto, lalu buat atau ubah listing.
  ///
  /// Foto wajib ada. Pada mode ubah, foto lama boleh dipakai terus selama tidak
  /// ada foto baru yang tidak valid. Berhasil: `pop(listing)`.
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final formValid = _formKey.currentState?.validate() ?? false;
    final picked = _image;
    final validPicked = picked != null && picked.error == null;
    // Foto baru yang tidak valid harus memblokir pengiriman, walau listing lama
    // sudah punya foto. Tanpa `picked == null`, byte foto invalid tetap ikut
    // terkirim dan server menolaknya dengan 400.
    final hasImage = validPicked ||
        (picked == null && widget.isEditing && widget.listing!.image != null);

    setState(() {
      if (picked != null && picked.error != null) {
        _imageError = picked.error;
      } else {
        _imageError = hasImage ? null : 'Foto listing wajib diunggah.';
      }
      _serverError = null;
    });

    if (!formValid || !hasImage || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final listing = widget.isEditing
          ? await _service.updateListing(
              widget.listing!.id,
              title: _titleController.text.trim(),
              itemType: _itemType!,
              city: _city!,
              transactionType: _transactionType!,
              plantName: _plantController.text.trim(),
              description: _descriptionController.text.trim(),
              image: _image?.bytes,
              imageName: _image?.uploadFilename,
            )
          : await _service.createListing(
              title: _titleController.text.trim(),
              itemType: _itemType!,
              city: _city!,
              transactionType: _transactionType!,
              plantName: _plantController.text.trim(),
              description: _descriptionController.text.trim(),
              image: _image?.bytes,
              imageName: _image?.uploadFilename,
            );

      if (!mounted) return;
      Navigator.of(context).pop(listing);
    } catch (error) {
      if (!mounted) return;
      setState(() => _serverError = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Ubah galat jadi pesan ramah; galat login diberi arahan masuk.
  String _messageFor(Object error) {
    if (error is ApiException) {
      if (error.isAuthError) {
        return 'Kamu perlu masuk dulu untuk menyimpan listing.';
      }
      return error.message;
    }
    return 'Tidak bisa menyimpan listing. Periksa koneksi lalu coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SeedColors.sheetTop,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Ubah Listing' : 'Buat Listing'),
        backgroundColor: SeedColors.cream,
        foregroundColor: SeedColors.ink,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: SeedColors.sheetGradient),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              _Header(isEditing: widget.isEditing),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Detail bibit',
                children: [
                  TextFormField(
                    controller: _titleController,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                    style: AppTheme.body(fontSize: 14, color: SeedColors.ink),
                    decoration: _decoration(
                      label: 'Judul listing',
                      hint: 'cth: Bibit Cabai Rawit',
                    ).copyWith(counterText: ''),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Judul listing wajib diisi.';
                      if (text.length > 100) {
                        return 'Judul maksimal 100 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  SeedDropdownField(
                    label: 'Jenis item',
                    hint: 'Pilih jenis item',
                    value: _itemType,
                    options: SeedExchangeOptions.itemTypes,
                    enabled: !_isSubmitting,
                    onChanged: (value) => setState(() => _itemType = value),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _plantController,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                    style: AppTheme.body(fontSize: 14, color: SeedColors.ink),
                    decoration: _decoration(
                      label: 'Nama tanaman (opsional)',
                      hint: 'cth: Cabai Rawit',
                    ).copyWith(counterText: ''),
                  ),
                  const SizedBox(height: 14),
                  SeedDropdownField(
                    label: 'Jenis transaksi',
                    hint: 'Pilih jenis transaksi',
                    value: _transactionType,
                    options: SeedExchangeOptions.transactionTypes,
                    enabled: !_isSubmitting,
                    onChanged: (value) =>
                        setState(() => _transactionType = value),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Lokasi & kontak',
                children: [
                  Text(
                    'Kota dipakai untuk filter di Jelajahi. Kontak pemilik '
                    'dibagikan otomatis saat booking diterima.',
                    style: AppTheme.body(
                      fontSize: 12.5,
                      color: SeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SeedDropdownField(
                    label: 'Kota',
                    hint: 'Pilih kota',
                    value: _city,
                    options: [
                      for (final city in SeedExchangeOptions.cities)
                        SeedExchangeOption(city, city),
                    ],
                    enabled: !_isSubmitting,
                    onChanged: (value) => setState(() => _city = value),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Foto & catatan',
                children: [
                  _PhotoPicker(
                    picked: _image,
                    existingImage: widget.listing?.image,
                    error: _imageError,
                    enabled: !_isSubmitting,
                    onGallery: () => _pick(ImageSource.gallery),
                    onCamera: () => _pick(ImageSource.camera),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLength: 2000,
                    maxLines: 5,
                    minLines: 4,
                    style: AppTheme.body(fontSize: 14, color: SeedColors.ink),
                    decoration: _decoration(
                      label: 'Deskripsi (opsional)',
                      hint:
                          'Ceritakan kondisi bibit/tanaman, jumlah, cara ambil/tukar...',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.length > 2000) {
                        return 'Deskripsi maksimal 2000 karakter.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              if (_serverError != null) ...[
                const SizedBox(height: 12),
                _ErrorBanner(message: _serverError!),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SeedColors.brandStrong,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.isEditing
                              ? 'Simpan perubahan'
                              : 'Simpan listing',
                          style: AppTheme.body(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: SeedColors.muted),
                onPressed:
                    _isSubmitting ? null : () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Dekorasi field teks bergaya web: label di atas dan garis 1,5 px.
  InputDecoration _decoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: AppTheme.body(fontSize: 13, color: SeedColors.muted),
      hintStyle: AppTheme.body(fontSize: 13, color: SeedColors.muted),
      filled: true,
      fillColor: SeedColors.cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _border(),
      enabledBorder: _border(),
      focusedBorder: _border(color: SeedColors.brandStrong, width: 1.5),
      errorBorder: _border(color: SeedColors.late),
      focusedErrorBorder: _border(color: SeedColors.late, width: 1.5),
    );
  }

  OutlineInputBorder _border({
    Color color = SeedColors.fieldLine,
    double width = 1.5,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Kepala form: tombol kembali, judul, dan subjudul sesuai mode buat atau ubah.
class _Header extends StatelessWidget {
  const _Header({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: SeedColors.formCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing ? 'Komunitas · ubah listing' : 'Komunitas · listing baru',
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: SeedColors.brandStrong,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: SeedColors.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: const ModuleIcon(EcoModule.seedExchange, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isEditing ? 'Ubah Listing' : 'Buat Listing',
                  style: AppTheme.heading(fontSize: 24, color: SeedColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isEditing
                ? 'Segarkan foto dan detail listingmu, biar makin gampang ketemu tetangga.'
                : 'Bagikan atau tukar bibit, stek, biji, dan tanamanmu.',
            style: AppTheme.body(fontSize: 13, color: SeedColors.muted),
          ),
          const SizedBox(height: 6),
          Text(
            '* wajib diisi',
            style: AppTheme.body(fontSize: 12, color: SeedColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Kartu krem bergaris yang membungkus satu bagian form.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: SeedColors.card(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.heading(fontSize: 18, color: SeedColors.ink),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Area pilih foto: pratinjau, tombol galeri dan kamera, serta pesan galat foto.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.picked,
    required this.existingImage,
    required this.error,
    required this.enabled,
    required this.onGallery,
    required this.onCamera,
  });

  final SeedExchangeImage? picked;
  final String? existingImage;
  final String? error;
  final bool enabled;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: _preview(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          picked?.filename ??
              (existingImage != null
                  ? 'Ganti foto listing'
                  : 'Pilih foto listing'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(fontSize: 12, color: SeedColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          'JPG/PNG/WebP, maks 5 MB. Foto asli bibit/stekmu bikin listing '
          'lebih cepat dilirik.',
          style: AppTheme.body(fontSize: 11.5, color: SeedColors.muted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SeedColors.ink,
                  side: const BorderSide(color: SeedColors.line, width: 1.5),
                ),
                onPressed: enabled ? onGallery : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SeedColors.ink,
                  side: const BorderSide(color: SeedColors.line, width: 1.5),
                ),
                onPressed: enabled ? onCamera : null,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Kamera'),
              ),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error!,
            style: AppTheme.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SeedColors.late,
            ),
          ),
        ],
      ],
    );
  }

  /// Pratinjau foto baru, foto lama dari server, atau placeholder.
  Widget _preview() {
    final pickedImage = picked;
    if (pickedImage != null) {
      return Image.memory(
        pickedImage.bytes,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const _PhotoPlaceholder(),
      );
    }

    if (existingImage != null) {
      return Image.network(
        existingImage!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const _PhotoPlaceholder(),
      );
    }

    return const _PhotoPlaceholder();
  }
}

/// Kotak kosong dengan ikon dan petunjuk sebelum ada foto.
class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SeedColors.brandSoft,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ModuleIcon(EcoModule.seedExchange, size: 48),
          const SizedBox(height: 6),
          Text(
            'Belum ada foto',
            style: AppTheme.body(fontSize: 12, color: SeedColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Banner merah untuk galat penyimpanan dari server; tanpa tombol coba lagi
/// karena pengguna cukup menekan Simpan lagi.
class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SeedColors.lateBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 18,
            color: SeedColors.late,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: SeedColors.late,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
