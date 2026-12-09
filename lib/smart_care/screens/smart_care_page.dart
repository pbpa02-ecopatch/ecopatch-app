import 'package:flutter/material.dart';
import 'package:ecopatch_app/widgets/module_create_action.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/screens/care_task_form_page.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';
import 'package:ecopatch_app/smart_care/state/care_controller.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/smart_care/widgets/care_garden_card.dart';
import 'package:ecopatch_app/smart_care/widgets/care_state_view.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/smart_care/widgets/care_scene.dart';
import 'package:ecopatch_app/smart_care/widgets/care_task_card.dart';
import 'package:ecopatch_app/smart_care/widgets/care_task_group.dart';
import 'package:ecopatch_app/smart_care/widgets/care_week_strip.dart';
import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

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
            style: ModuleFormStyle.dialogCancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ModuleFormStyle.dialogDelete,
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

  Future<void> _pickDate(BuildContext context, DateTime selected) async {
    final controller = context.read<CareController>();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(now.year, now.month, now.day - 90),
      lastDate: DateTime(now.year, now.month, now.day + 90),
      helpText: 'Pilih tanggal perawatan',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: const Color(0xFF167A38),
                onPrimary: Colors.white,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) await controller.setDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CareController>();
    final today = controller.today;
    final selected = controller.date ?? today;
    final isToday = CareFormat.sameDay(selected, today);
    final scene = _sceneData(context, controller, selected, isToday);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          DecoratedBox(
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
                padding: EdgeInsets.zero,
                children: [
                  CareScene(data: scene),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        20, 20, 20, ModuleCreateAction.scrollClearance),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CareDateHeader(
                          date: selected,
                          onPick: () => _pickDate(context, selected),
                        ),
                        const SizedBox(height: 12),
                        CareWeekControls(
                          selected: selected,
                          isToday: isToday,
                          onShiftWeek: (dir) => controller
                              .setDate(selected.add(Duration(days: 7 * dir))),
                          onToday: () => controller.setDate(today),
                        ),
                        const SizedBox(height: 6),
                        CareWeekStrip(
                          selected: selected,
                          today: today,
                          weather: controller.weather,
                          onSelect: controller.setDate,
                        ),
                        const SizedBox(height: 20),
                        if (!controller.needsLogin &&
                            !controller.isLoading) ...[
                          CareGardenCard(
                            title: _gardenTitle(selected, isToday),
                            done: controller.tasks
                                .where((t) => t.isCompleted)
                                .length,
                            total: controller.tasks.length,
                          ),
                          const SizedBox(height: 20),
                        ],
                        ..._taskSection(context, controller, scene),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!controller.needsLogin)
            ModuleCreateAction(
              key: const Key('add-task'),
              heroTag: 'smart-care-create',
              tooltip: 'Tambah Care Task',
              onPressed: () => _openForm(context),
            ),
        ],
      ),
    );
  }

  static String _gardenTitle(DateTime date, bool isToday) => isToday
      ? 'Kebun hari ini'
      : 'Kebun ${date.day} ${CareFormat.monthShort(date)}';

  /// Menyusun isi adegan dari cuaca hari terpilih, seperti `renderScene()` di web.
  CareSceneData _sceneData(
    BuildContext context,
    CareController controller,
    DateTime selected,
    bool isToday,
  ) {
    final forecast = controller.weather;
    final tasks = controller.tasks;
    final proud = !controller.needsLogin &&
        !controller.isLoading &&
        tasks.isNotEmpty &&
        tasks.every((t) => t.isCompleted);

    WeatherDay? day;
    for (final d in forecast?.daily ?? const <WeatherDay>[]) {
      if (CareFormat.sameDay(d.date, selected)) day = d;
    }

    final dateLabel = isToday
        ? 'Hari ini'
        : CareFormat.dayAndMonth(selected) +
            (day != null ? ' (prakiraan)' : '');
    final city =
        forecast?.city ?? context.read<AuthProvider?>()?.user?.city ?? '';

    var sky = 'soft';
    var mood = PetakMood.curious;
    var temperature = '--°';
    var condition = 'Memuat cuaca';
    String? icon;
    var stats = const <CareStat>[];
    var pill = 'Memuat cuaca';
    var tone = 'soft';
    var message = 'Mengambil data cuaca';
    VoidCallback? retry;

    if (controller.needsLogin && forecast == null) {
      condition = 'Belum masuk';
      pill = 'Belum masuk';
      message = 'Masuk dulu, lalu aku kasih saran perawatan sesuai cuaca.';
    } else if (controller.weatherStatus == WeatherStatus.unavailable) {
      condition = 'Tidak tersedia';
      pill = 'Cuaca tidak tersedia';
      message = 'Saran sesuai cuaca muncul setelah data berhasil dimuat.';
      retry = controller.loadWeather;
    } else if (forecast != null && day == null) {
      condition = 'Tanpa prakiraan';
      pill = 'Tanpa prakiraan';
      message = 'Prakiraan cuaca hanya tersedia untuk 7 hari ke depan.';
    } else if (forecast != null && day != null) {
      sky = day.sky;
      mood = switch (sky) {
        'rain' => PetakMood.curious,
        'soft' => PetakMood.happy,
        _ => PetakMood.cheer,
      };
      final temp = isToday ? forecast.temperature : day.temperatureMax;
      temperature = temp == null ? '--°' : '${temp.round()}°';
      condition = isToday && forecast.condition.isNotEmpty
          ? forecast.condition
          : day.label;
      icon = day.icon;
      stats = [
        if (isToday && forecast.humidity != null)
          CareStat('Kelembapan', '${forecast.humidity!.round()}%'),
        if (day.rainProbability != null)
          CareStat(
              'Peluang hujan tertinggi', '${day.rainProbability!.round()}%'),
        if (day.rainMm != null)
          CareStat('Curah hujan', '${CareFormat.mm(day.rainMm!)} mm'),
      ];
      final advice = isToday ? forecast.advice : day.advice;
      if (advice != null) {
        pill = advice.pill;
        tone = advice.tone;
        message = advice.message;
      }
    }

    if (proud) {
      mood = PetakMood.proud;
      pill = 'Semua beres';
      tone = 'proud';
      message = isToday
          ? 'Kebun hari ini terawat. Petak bangga padamu!'
          : 'Semua tugas di hari itu sudah beres.';
    }

    return CareSceneData(
      sky: sky,
      mood: mood,
      city: city,
      dateLabel: dateLabel,
      temperature: temperature,
      condition: condition,
      iconName: icon,
      stats: stats,
      pill: pill,
      tone: tone,
      message: message,
      onRetry: retry,
      proud: proud,
    );
  }

  /// Kelompok tugas: Terlewat, Hari ini, dan Selesai (terlipat), seperti web.
  List<Widget> _groupedTasks(
    BuildContext context,
    CareController controller,
    DateTime selected,
    bool isToday,
  ) {
    Widget row(CareTaskEntry task) => CareTaskCard(
          key: ValueKey('task-${task.id}'),
          task: task,
          today: controller.today,
          busy: controller.isBusy(task.id),
          onToggle: () => _toggle(context, task),
          onAction: (action) => switch (action) {
            CareTaskAction.edit => _openForm(context, task: task),
            CareTaskAction.delete => _delete(context, task),
          },
        );

    final overdue =
        controller.tasks.where((t) => t.isOverdue && !t.isCompleted).toList();
    final pending =
        controller.tasks.where((t) => !t.isOverdue && !t.isCompleted).toList();
    final completed = controller.tasks.where((t) => t.isCompleted).toList();

    return [
      if (overdue.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: CareTaskGroup(
            title: 'Terlewat',
            icon: 'alert',
            count: overdue.length,
            color: const Color(0xFFA3301F),
            children: [for (final t in overdue) row(t)],
          ),
        ),
      if (pending.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: CareTaskGroup(
            title: isToday
                ? 'Hari ini'
                : 'Tugas ${selected.day} ${CareFormat.monthShort(selected)}',
            icon: 'sprig',
            count: pending.length,
            color: const Color(0xFF17301F),
            children: [for (final t in pending) row(t)],
          ),
        ),
      if (completed.isNotEmpty)
        CareTaskGroup(
          title: 'Selesai',
          count: completed.length,
          color: const Color(0xFF4C6853),
          foldable: true,
          initiallyOpen: overdue.isEmpty && pending.isEmpty,
          children: [for (final t in completed) row(t)],
        ),
    ];
  }

  List<Widget> _taskSection(
    BuildContext context,
    CareController controller,
    CareSceneData scene,
  ) {
    if (controller.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    final selected = controller.date ?? controller.today;
    final isToday = CareFormat.sameDay(selected, controller.today);

    if (controller.tasks.isEmpty) {
      if (controller.needsLogin) {
        return [
          CareStateView(
            mood: PetakMood.curious,
            title: 'Masuk dulu, ya',
            message: 'Tugas perawatan tersimpan di akunmu. '
                'Masuk untuk melihat dan mengelolanya.',
            // Tanpa AuthProvider (test) tombol masuk tidak ditampilkan.
            actionLabel: context.read<AuthProvider?>() == null ? null : 'Masuk',
            actionKey: const Key('login-cta'),
            onAction: () => Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
        ];
      }
      if (controller.error != null) {
        return [
          CareStateView(
            mood: PetakMood.curious,
            title: 'Gagal memuat tugas',
            message: controller.error!,
            actionLabel: 'Coba lagi',
            onAction: controller.load,
          ),
        ];
      }
      return [
        CareStateView(
          // Petak mengikuti suasana cuaca; "bangga" hanya untuk hari yang tuntas.
          mood: scene.mood == PetakMood.proud ? PetakMood.happy : scene.mood,
          title: 'Belum ada tugas di tanggal ini',
          message: isToday
              ? 'Hari yang santai untuk kebunmu. '
                  'Tambah Care Task kalau ada yang perlu dijadwalkan.'
              : 'Tidak ada tugas pada ${CareFormat.dateWithDay(selected)}. '
                  'Tambah Care Task kalau ada yang perlu dijadwalkan.',
          actionLabel: 'Tambah Care Task',
          actionIcon: 'plus',
          actionKey: const Key('add-task-empty'),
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
      ..._groupedTasks(context, controller, selected, isToday),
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
