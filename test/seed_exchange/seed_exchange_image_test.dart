import 'dart:convert';
import 'dart:typed_data';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange_image.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _png() => base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );

Uint8List _jpeg() =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]);

Uint8List _webp() => Uint8List.fromList([
      0x52,
      0x49,
      0x46,
      0x46,
      0x00,
      0x00,
      0x00,
      0x00,
      0x57,
      0x45,
      0x42,
      0x50,
      0x56,
      0x50,
      0x38,
      0x20,
    ]);

Uint8List _gif() => Uint8List.fromList(utf8.encode('GIF89a'));

Uint8List _padded(int length) {
  final bytes = Uint8List(length);
  bytes.setRange(0, 8, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  return bytes;
}

void main() {
  test('PNG lolos validasi dan memakai tipe image/png', () {
    final image = SeedExchangeImage(bytes: _png(), filename: 'foto.png');

    expect(image.error, isNull);
    expect(image.contentType, 'image/png');
    expect(image.uploadFilename, 'foto.png');
  });

  test('JPEG dengan nama HEIC tetap diterima sebagai JPEG', () {
    final image = SeedExchangeImage(bytes: _jpeg(), filename: 'IMG_1234.HEIC');

    expect(image.error, isNull);
    expect(image.contentType, 'image/jpeg');
    expect(image.uploadFilename, 'IMG_1234.jpg');
  });

  test('WebP lolos validasi', () {
    final image = SeedExchangeImage(bytes: _webp(), filename: 'foto.webp');

    expect(image.error, isNull);
    expect(image.contentType, 'image/webp');
    expect(image.uploadFilename, 'foto.webp');
  });

  test('isi GIF yang dinamai PNG tetap ditolak', () {
    final image = SeedExchangeImage(bytes: _gif(), filename: 'foto.png');

    expect(image.error, 'Format foto harus JPG, PNG, atau WebP.');
    expect(image.contentType, isNull);
  });

  test('nama file hanya berisi ekstensi tidak menghasilkan .png.png', () {
    final image = SeedExchangeImage(bytes: _png(), filename: '.png');

    expect(image.uploadFilename, 'foto.png');
  });

  test('PNG dengan tanda tangan tidak lengkap ditolak', () {
    final image = SeedExchangeImage(
      bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0]),
      filename: 'foto.png',
    );

    expect(image.error, 'Format foto harus JPG, PNG, atau WebP.');
    expect(image.contentType, isNull);
  });

  test('file kosong ditolak', () {
    final image = SeedExchangeImage(
      bytes: Uint8List(0),
      filename: 'foto.png',
    );

    expect(image.error, 'Format foto harus JPG, PNG, atau WebP.');
  });

  test('foto di atas 5 MB ditolak', () {
    final image = SeedExchangeImage(
      bytes: _padded(SeedExchangeImage.maxBytes + 1),
      filename: 'foto.png',
    );

    expect(image.error, 'Ukuran foto maksimal 5 MB.');
  });

  test('foto tepat 5 MB masih diterima', () {
    final image = SeedExchangeImage(
      bytes: _padded(SeedExchangeImage.maxBytes),
      filename: 'foto.png',
    );

    expect(image.error, isNull);
  });
}
