// Ringkasan isi file:
// - Kenali jenis foto sebelum dipakai untuk jurnal.
// - Cek batas ukuran foto dan siapkan nama file untuk unggahan.
// - Siapkan URL foto yang tersimpan agar bisa ditampilkan lagi.

import 'dart:typed_data';

import 'package:ecopatch_app/core/config.dart';

/// Validasi dan utilitas foto untuk modul Garden Journal (maks 5 MB, JPG/PNG/WebP).
class JournalImage {
  const JournalImage({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;

  /// Batas maksimal ukuran foto sama dengan validasi server (5 MB).
  static const int maxBytes = 5 * 1024 * 1024;

  /// Mendeteksi MIME type dari magic bytes agar tidak bergantung pada ekstensi saja.
  String? get contentType {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x45 && // E
        bytes[10] == 0x42 && // B
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  bool get hasAllowedSize => bytes.length <= maxBytes;

  /// Nama file yang diselaraskan ekstensinya dengan isi file.
  String get uploadFilename {
    final type = contentType;
    if (type == null) return filename;

    final extension = switch (type) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final dot = filename.lastIndexOf('.');
    final base = dot > 0 ? filename.substring(0, dot) : filename;
    return '$base.$extension';
  }

  // Kembalikan pesan kalau jenis foto tidak didukung atau ukurannya melebihi 5 MB.
  /// Pesan error pertama, atau null bila foto valid.
  String? get error {
    if (!hasAllowedSize) return 'Ukuran foto maksimal 5 MB.';
    if (contentType == null) return 'Format foto harus JPG, PNG, atau WebP.';
    return null;
  }

  /// Mengubah path media relatif (`/media/...`) menjadi URL penuh menggunakan [apiBaseUrl].
  static String? resolveUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final apiUri = Uri.parse(apiBaseUrl);
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '${apiUri.scheme}://${apiUri.authority}$path';
  }
}
