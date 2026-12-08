import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_detail_page.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/locked_page.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

class MyEcoPatchPage extends StatelessWidget {
  const MyEcoPatchPage({super.key, this.service});

  final EcoPatchService? service;

  @override
  Widget build(BuildContext context) {
    final injected = service;
    if (injected != null) return _PatchList(service: injected);

    final auth = context.watch<AuthProvider?>();
    if (auth == null || auth.status == AuthStatus.guest) {
      return const LockedPage(module: EcoModule.myEcoPatch);
    }
    if (auth.status == AuthStatus.unknown) {
      return const Center(child: CircularProgressIndicator());
    }

    return _PatchList(
      key: ValueKey(auth.token),
      service: EcoPatchService(client: auth.client),
    );
  }
}

class _PatchList extends StatefulWidget {
  const _PatchList({super.key, required this.service});

  final EcoPatchService service;

  @override
  State<_PatchList> createState() => _PatchListState();
}

class _PatchListState extends State<_PatchList> {
  late Future<List<EcoPatch>> _patches;

  @override
  void initState() {
    super.initState();
    _patches = widget.service.fetchPatches();
  }

  Future<void> _create() async {
    final patch = await Navigator.of(context).push<EcoPatch>(
      MaterialPageRoute(
          builder: (_) => EcoPatchFormPage(service: widget.service)),
    );
    if (mounted && patch != null) await _reload();
  }

  Future<void> _open(EcoPatch patch) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
          builder: (_) => EcoPatchDetailPage(
                patchId: patch.id,
                service: widget.service,
              )),
    );
    if (mounted) await _reload();
  }

  Future<void> _reload() async {
    final request = widget.service.fetchPatches();
    setState(() {
      _patches = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder menampilkan keadaan gagal dan aksi coba lagi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EcoPatch>>(
      future: _patches,
      builder: (context, snapshot) {
        final patches = snapshot.data ?? const <EcoPatch>[];
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.brand300,
                    child: ModuleIcon(EcoModule.myEcoPatch, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('My EcoPatch',
                        style: AppTheme.heading(fontSize: 24)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _create,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah kebun'),
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState != ConnectionState.done &&
                  patches.isEmpty)
                const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Memuat daftar kebun',
                  ),
                )
              else if (snapshot.hasError)
                _ListMessage(
                  message: 'Daftar kebun belum bisa dimuat.',
                  action: OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                )
              else if (patches.isEmpty)
                const _ListMessage(message: 'Kamu belum punya kebun.')
              else
                for (final patch in patches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () => _open(patch),
                        borderRadius: BorderRadius.circular(28),
                        child: _PatchCard(patch: patch),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ListMessage extends StatelessWidget {
  const _ListMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(),
      child: Column(
        children: [
          Text(message,
              textAlign: TextAlign.center,
              style: AppTheme.body(color: AppColors.inkMuted)),
          if (action case final button?) ...[
            const SizedBox(height: 12),
            button,
          ],
        ],
      ),
    );
  }
}

class _PatchCard extends StatelessWidget {
  const _PatchCard({required this.patch});

  final EcoPatch patch;

  @override
  Widget build(BuildContext context) {
    final space = patch.spaceType == 'indoor'
        ? 'Indoor'
        : PlantOptions.labelOf(PlantOptions.spaces, patch.spaceType);
    final sunlight =
        PlantOptions.labelOf(PlantOptions.sunlights, patch.sunlight);
    final meta =
        [space, patch.city, sunlight].where((value) => value.isNotEmpty);
    final size = patch.sizeM2;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(patch.name, style: AppTheme.heading(fontSize: 20)),
          if (meta.isNotEmpty || size != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                ...meta,
                if (size != null) '${size % 1 == 0 ? size.toInt() : size} m²'
              ].join(' · '),
              style: AppTheme.body(color: AppColors.inkMuted),
            ),
          ],
          if (patch.goal.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(patch.goal,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body()),
          ],
        ],
      ),
    );
  }
}
