import 'dart:io';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final token = Platform.environment['ECOPATCH_PREVIEW_TOKEN'];
  final baseUrl = Platform.environment['ECOPATCH_PREVIEW_API'];
  final enabled = token != null && token.isNotEmpty && baseUrl != null;
  final uri = Uri.tryParse(baseUrl ?? '');
  final local = uri != null &&
      uri.scheme == 'http' &&
      (uri.host == '127.0.0.1' || uri.host == 'localhost') &&
      uri.path == '/api';

  test('CRUD kebun dan tanaman melalui Django lokal', () async {
    expect(local, isTrue,
        reason: 'Gunakan database preview dan akun test lokal.');
    final service = EcoPatchService(
      client: ApiClient(baseUrl: baseUrl, token: token),
    );
    final before = await service.fetchPatches();
    final catalog = await service.fetchCatalog();
    expect(catalog, isNotEmpty,
        reason: 'Isi Plant Library pada database preview.');

    final created = await service.createPatch({
      'name': 'Kebun uji integrasi',
      'space_type': 'balcony',
      'size_m2': 2,
      'sunlight': 'partial',
      'goal': 'Uji Flutter dan Django',
    });
    var deleted = false;
    try {
      expect((await service.fetchPatch(created.id)).sizeM2, 2);
      expect((await service.fetchPatches()).map((patch) => patch.id),
          contains(created.id));
      final updated =
          await service.updatePatch(created.id, {'name': 'Kebun uji edit'});
      expect(updated.name, 'Kebun uji edit');
      expect(await service.fetchPlants(created.id), isEmpty);

      await service.addPlant(created.id, {
        'plant': catalog.first.id,
        'quantity': 2,
        'status': 'planned',
        'planted_at': null,
      });
      final row = (await service.fetchPlants(created.id)).single;
      expect(row.name, catalog.first.name);
      expect(row.quantity, 2);
      expect(row.plantedAt, isNull);

      await service.updatePlantStatus(row.id, 'growing');
      expect((await service.fetchPlants(created.id)).single.status, 'growing');
      await service.deletePlant(row.id);
      expect(await service.fetchPlants(created.id), isEmpty);

      await service.deletePatch(created.id);
      deleted = true;
      await expectLater(
          service.fetchPatch(created.id),
          throwsA(isA<ApiException>()
              .having((error) => error.statusCode, 'status', 404)));
      expect(
        (await service.fetchPatches()).map((patch) => patch.id),
        orderedEquals(before.map((patch) => patch.id)),
      );
    } finally {
      if (!deleted) await service.deletePatch(created.id);
    }
  }, skip: enabled ? false : 'Butuh backend lokal dan token untuk akun test.');
}
