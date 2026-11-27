import 'dart:typed_data';

/// Foto pilihan pengguna sebelum dikirim ke API sebagai multipart.
class SeedExchangeImage {
  const SeedExchangeImage({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;

  /// Batas unggahan yang sama dengan `api/views.py` di web.
  static const int maxBytes = 5 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  String get extension {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return '';
    return filename.substring(dot + 1).toLowerCase();
  }

  bool get hasAllowedExtension => allowedExtensions.contains(extension);

  bool get hasAllowedSize => bytes.length <= maxBytes;

  /// Pesan kesalahan pertama, atau null bila foto lolos validasi lokal.
  String? get error {
    if (!hasAllowedExtension) return 'Format foto harus JPG, PNG, atau WebP.';
    if (!hasAllowedSize) return 'Ukuran foto maksimal 5 MB.';
    return null;
  }
}
