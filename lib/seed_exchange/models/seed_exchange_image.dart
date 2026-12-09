import 'dart:typed_data';

/// Foto pilihan pengguna sebelum dikirim ke API sebagai multipart.
class SeedExchangeImage {
  const SeedExchangeImage({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;

  /// Batas unggahan yang sama dengan `api/views.py` di web.
  static const int maxBytes = 5 * 1024 * 1024;

  /// Tipe MIME dari isi file, bukan dari ekstensi.
  ///
  /// iOS kadang mengembalikan nama `.HEIC` padahal isinya sudah JPEG, jadi
  /// yang diperiksa adalah magic bytes seperti yang divalidasi server.
  String? get contentType {
    final data = bytes;
    if (data.length >= 8 &&
        data[0] == 0x89 &&
        data[1] == 0x50 &&
        data[2] == 0x4E &&
        data[3] == 0x47 &&
        data[4] == 0x0D &&
        data[5] == 0x0A &&
        data[6] == 0x1A &&
        data[7] == 0x0A) {
      return 'image/png';
    }
    if (data.length >= 3 &&
        data[0] == 0xFF &&
        data[1] == 0xD8 &&
        data[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (data.length >= 12 &&
        data[0] == 0x52 && // R
        data[1] == 0x49 && // I
        data[2] == 0x46 && // F
        data[3] == 0x46 && // F
        data[8] == 0x57 && // W
        data[9] == 0x45 && // E
        data[10] == 0x42 && // B
        data[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  /// Ukuran foto tidak melebihi [maxBytes].
  bool get hasAllowedSize => bytes.length <= maxBytes;

  /// Nama file dengan ekstensi yang cocok dengan isi foto.
  ///
  /// Contohnya foto HEIC yang sudah dikonversi image_picker tetap dikirim
  /// sebagai `.jpg` supaya server membaca `content-type` yang benar.
  String get uploadFilename {
    final type = contentType;
    if (type == null) return filename;

    final extension = switch (type) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final dot = filename.lastIndexOf('.');
    var base = dot > 0 ? filename.substring(0, dot) : filename;
    // Nama seperti ".png" tidak punya batang nama; jangan sampai menghasilkan
    // ".png.png". Beri nama cadangan agar server tetap menerima file.
    if (base.startsWith('.')) base = '';
    return '${base.isEmpty ? 'foto' : base}.$extension';
  }

  /// Pesan kesalahan pertama, atau null bila foto lolos validasi lokal.
  String? get error {
    if (!hasAllowedSize) return 'Ukuran foto maksimal 5 MB.';
    if (contentType == null) return 'Format foto harus JPG, PNG, atau WebP.';
    return null;
  }
}
