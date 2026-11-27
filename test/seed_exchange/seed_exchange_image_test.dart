import 'dart:typed_data';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('foto JPG, PNG, dan WebP lolos validasi', () {
    for (final name in ['foto.jpg', 'foto.jpeg', 'foto.png', 'foto.webp']) {
      final image = SeedExchangeImage(
        bytes: Uint8List.fromList([1, 2, 3]),
        filename: name,
      );

      expect(image.error, isNull, reason: name);
    }
  });

  test('ekstensi huruf besar tetap diterima', () {
    final image = SeedExchangeImage(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'FOTO.PNG',
    );

    expect(image.error, isNull);
  });

  test('format lain ditolak', () {
    final image = SeedExchangeImage(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'foto.gif',
    );

    expect(image.error, 'Format foto harus JPG, PNG, atau WebP.');
  });

  test('file tanpa ekstensi ditolak', () {
    final image = SeedExchangeImage(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'foto',
    );

    expect(image.error, 'Format foto harus JPG, PNG, atau WebP.');
  });

  test('foto di atas 5 MB ditolak', () {
    final image = SeedExchangeImage(
      bytes: Uint8List(SeedExchangeImage.maxBytes + 1),
      filename: 'foto.png',
    );

    expect(image.error, 'Ukuran foto maksimal 5 MB.');
  });

  test('foto tepat 5 MB masih diterima', () {
    final image = SeedExchangeImage(
      bytes: Uint8List(SeedExchangeImage.maxBytes),
      filename: 'foto.png',
    );

    expect(image.error, isNull);
  });
}
