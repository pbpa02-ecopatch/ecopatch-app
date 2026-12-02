import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/screens/care_task_form_page.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';
import 'package:ecopatch_app/smart_care/state/care_controller.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/smart_care/widgets/care_garden_card.dart';
import 'package:ecopatch_app/smart_care/widgets/care_state_view.dart';
import 'package:ecopatch_app/smart_care/widgets/care_task_card.dart';
import 'package:ecopatch_app/smart_care/widgets/weather_card.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Halaman Smart Care: tugas perawatan per tanggal dan cuaca 7 hari.
class SmartCarePage extends StatelessWidget {
  const SmartCarePage({super.key, this.controller});

  /// Dipakai test untuk menyuntikkan controller dengan klien palsu.
  final CareController? controller;

  @override
  Widget build(BuildContext context) {
    final injected = controller;
    if (injected != null) {
      return ChangeNotifierProvider.value(
        value: injected,
        child: const _AuthReload(child: _SmartCareView()),
      );
    }

    // Memakai klien bersama milik AuthProvider supaya token ikut terkirim.
    final auth = context.read<AuthProvider?>();
    return ChangeNotifierProvider(
      create: (_) =>
          CareController(service: CareService(client: auth?.client))..init(),
      child: const _AuthReload(child: _SmartCareView()),
    );
  }
}

/// Memuat ulang tugas dan cuaca saat akun berganti (login atau logout).
class _AuthReload extends StatefulWidget {
  const _AuthReload({required this.child});

  final Widget child;

  @override
  State<_AuthReload> createState() => _AuthReloadState();
}

class _AuthReloadState extends State<_AuthReload> {
  String? _lastToken;
  String? _lastCity;
  bool _first = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider?>(context);
    final token = auth?.token;
    final city = auth?.user?.city;
    if (_first) {
      _first = false;
      _lastToken = token;
      _lastCity = city;
      return;
    }
    final accountChanged = token != _lastToken;
    final cityChanged = city != _lastCity;
    _lastToken = token;
    _lastCity = city;
    if (!accountChanged && !cityChanged) return;
    // Setelah frame ini selesai, supaya notifyListeners tidak terjadi saat build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<CareController>();
      // Akun berganti: semuanya dimuat ulang. Hanya kota berubah: cuaca saja.
      if (accountChanged) {
        controller.init();
      } else {
        controller.loadWeather();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SmartCareView extends StatelessWidget {
  const _SmartCareView();

  Future<void> _openForm(BuildContext context, {CareTaskEntry? task}) async {
    final controller = context.read<CareController>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CareTaskFormPage(
          service: controller.service,
          task: task,
          initialDate: controller.date,
        ),
      ),
    );
    if (saved == true) await controller.reloadAfterSave();
  }

  Future<void> _toggle(BuildContext context, CareTaskEntry task) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<CareController>().toggleComplete(task);
    if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _delete(BuildContext context, CareTaskEntry task) async {
    final controller = context.read<CareController>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text(
          'Tugas "${task.plantName.isEmpty ? task.taskTypeDisplay : task.plantName}" '
          'akan dihapus dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final error = await controller.delete(task);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Tugas dihapus.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CareController>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: controller.needsLogin
          ? null
          : FloatingActionButton.extended(
              key: const Key('add-task'),
              onPressed: () => _openForm(context),
              backgroundColor: AppColors.brand500,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tugas'),
            ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFDF7E8), Color(0xFFFAEFD5)],
          ),
        ),
        child: RefreshIndicator(
          color: AppColors.brand600,
          onRefresh: () async {
            await Future.wait([
              controller.load(refresh: true),
              controller.loadWeather(),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            children: [
              const _Header(),
              const SizedBox(height: 16),
              _WeatherSection(controller: controller),
              const SizedBox(height: 16),
              _DateStrip(controller: controller),
              const SizedBox(height: 12),
              _StatusFilter(controller: controller),
              const SizedBox(height: 16),
              if (!controller.needsLogin && !controller.isLoading) ...[
                CareGardenCard(
                  title: _gardenTitle(controller.date),
                  done: controller.tasks.where((t) => t.isCompleted).length,
                  total: controller.tasks.length,
                ),
                const SizedBox(height: 16),
              ],
              ..._taskSection(context, controller),
            ],
          ),
        ),
      ),
    );
  }

  static String _gardenTitle(DateTime? date) {
    if (date == null) return 'Kebunmu';
    final now = DateTime.now();
    if (CareFormat.sameDay(date, now)) return 'Kebun hari ini';
    return 'Kebun ${date.day} ${CareFormat.monthShort(date)}';
  }

  /// Daftar tugas; bila campur, dikelompokkan seperti di web.
  List<Widget> _groupedTasks(BuildContext context, CareController controller) {
    Widget card(CareTaskEntry task) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CareTaskCard(
            task: task,
            busy: controller.isBusy(task.id),
            onToggle: () => _toggle(context, task),
            onAction: (action) => switch (action) {
              CareTaskAction.edit => _openForm(context, task: task),
              CareTaskAction.delete => _delete(context, task),
            },
          ),
        );

    final overdue =
        controller.tasks.where((t) => t.isOverdue && !t.isCompleted).toList();
    final pending =
        controller.tasks.where((t) => !t.isOverdue && !t.isCompleted).toList();
    final completed = controller.tasks.where((t) => t.isCompleted).toList();
    final groups = [
      ('Terlewat', Icons.error_outline, AppColors.danger, overdue),
      ('Belum selesai', Icons.schedule, AppColors.inkMuted, pending),
      ('Selesai', Icons.check_circle_outline, AppColors.brand600, completed),
    ].where((g) => g.$4.isNotEmpty).toList();

    // Satu kelompok saja: tanpa judul, daftar polos.
    if (groups.length <= 1) return [for (final t in controller.tasks) card(t)];

    return [
      for (final g in groups) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 0, 10),
          child: Row(
            children: [
              Icon(g.$2, size: 18, color: g.$3),
              const SizedBox(width: 6),
              Text(g.$1, style: AppTheme.heading(fontSize: 17, color: g.$3)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(
                  color: g.$3.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${g.$4.length}',
                  style: AppTheme.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: g.$3,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final t in g.$4) card(t),
      ],
    ];
  }

  List<Widget> _taskSection(BuildContext context, CareController controller) {
    if (controller.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (controller.tasks.isEmpty) {
      if (controller.needsLogin) {
        return [
          CareStateView(
            icon: Icons.lock_outline,
            title: 'Masuk dulu, ya',
            message: 'Tugas perawatan tersimpan di akunmu. '
                'Masuk untuk melihat dan mengelolanya.',
            // Tanpa AuthProvider (test) tombol masuk tidak ditampilkan.
            actionLabel: context.read<AuthProvider?>() == null ? null : 'Masuk',
            onAction: () => Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
        ];
      }
      if (controller.error != null) {
        return [
          CareStateView(
            icon: Icons.cloud_off_outlined,
            title: 'Gagal memuat tugas',
            message: controller.error!,
            actionLabel: 'Coba lagi',
            onAction: controller.load,
          ),
        ];
      }
      return [
        CareStateView(
          icon: Icons.eco_outlined,
          title: 'Belum ada tugas',
          message: controller.date == null
              ? 'Tambahkan tugas perawatan pertamamu.'
              : 'Tidak ada tugas pada ${CareFormat.dateWithDay(controller.date!)}.',
          actionLabel: 'Tambah tugas',
          onAction: () => _openForm(context),
        ),
      ];
    }

    return [
      if (controller.error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            controller.error!,
            key: const Key('inline-error'),
            style: AppTheme.body(fontSize: 13, color: AppColors.danger),
          ),
        ),
      ..._groupedTasks(context, controller),
      if (controller.hasNext)
        Center(
          child: controller.isLoadingMore
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                )
              : OutlinedButton(
                  key: const Key('load-more'),
                  onPressed: controller.loadMore,
                  child: const Text('Muat lagi'),
                ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.brand300,
            shape: BoxShape.circle,
          ),
          child: const ModuleIcon(EcoModule.smartCare, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Smart Care',
                  style: AppTheme.heading(
                      fontSize: 28, fontWeight: FontWeight.w800)),
              Text(
                EcoModule.smartCare.heading,
                style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeatherSection extends StatelessWidget {
  const _WeatherSection({required this.controller});

  final CareController controller;

  @override
  Widget build(BuildContext context) {
    switch (controller.weatherStatus) {
      case WeatherStatus.ready:
        final forecast = controller.weather;
        return forecast == null
            ? const SizedBox.shrink()
            : WeatherCard(forecast: forecast);
      case WeatherStatus.loading:
        return Container(
          height: 72,
          alignment: Alignment.center,
          decoration: AppTheme.card(),
          child: const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        );
      case WeatherStatus.unavailable:
        // Open-Meteo gagal: kartu cuaca disembunyikan, tugas tetap tampil.
        return const SizedBox.shrink();
    }
  }
}

class _DateStrip extends StatelessWidget {
  const _DateStrip({required this.controller});

  final CareController controller;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 0; i < 7; i++) today.add(Duration(days: i))];
    final selected = controller.date;

    return SizedBox(
      height: 80,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _DateChip(
            key: const Key('date-all'),
            top: 'Semua',
            bottom: 'tanggal',
            selected: selected == null,
            onTap: () => controller.setDate(null),
          ),
          for (final day in days)
            _DateChip(
              key: Key('date-${formatApiDate(day)}'),
              top: CareFormat.sameDay(day, today)
                  ? 'Hari ini'
                  : CareFormat.dayShort(day),
              bottom: '${day.day} ${CareFormat.monthShort(day)}',
              selected: selected != null && CareFormat.sameDay(day, selected),
              onTap: () => controller.setDate(day),
            ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    super.key,
    required this.top,
    required this.bottom,
    required this.selected,
    required this.onTap,
  });

  final String top;
  final String bottom;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink;
    final soft = selected ? Colors.white70 : AppColors.inkMuted;

    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 5),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.sideActive : AppColors.surface200,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.sideActiveEdge : AppColors.border,
              width: 1.2,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: AppColors.sideActiveEdge,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                top,
                style: AppTheme.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  height: 1.3,
                ),
              ),
              Text(
                bottom,
                style: AppTheme.body(
                  fontSize: 11.5,
                  color: soft,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.controller});

  final CareController controller;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final status in CareStatusFilter.values)
          ChoiceChip(
            key: Key('status-${status.name}'),
            label: Text(status.label),
            selected: controller.status == status,
            showCheckmark: false,
            selectedColor: AppColors.brand300,
            backgroundColor: AppColors.surface200,
            side: const BorderSide(color: AppColors.border),
            shape: const StadiumBorder(),
            labelStyle: AppTheme.body(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => controller.setStatus(status),
          ),
      ],
    );
  }
}
