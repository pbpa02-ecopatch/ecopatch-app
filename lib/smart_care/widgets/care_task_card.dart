import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

enum CareTaskAction { edit, delete }

/// Satu baris tugas perawatan: kotak centang, lencana jenis tugas, nama,
/// keterangan, dan menu ubah/hapus. Ditaruh di dalam [CareTaskGroup].
class CareTaskCard extends StatelessWidget {
  const CareTaskCard({
    super.key,
    required this.task,
    required this.busy,
    required this.onToggle,
    required this.onAction,
    required this.today,
  });

  final CareTaskEntry task;

  /// Hari ini, untuk menghitung keterlambatan.
  final DateTime today;

  /// True selama request untuk tugas ini berjalan, mencegah ketukan ganda.
  final bool busy;
  final VoidCallback onToggle;
  final ValueChanged<CareTaskAction> onAction;

  int get _daysLate {
    final due =
        DateTime(task.dueDate.year, task.dueDate.month, task.dueDate.day);
    return today.difference(due).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final done = task.isCompleted;
    final late = task.isOverdue && !done;
    final look = _TypeLook.of(task.taskType);
    final name =
        task.plantName.isEmpty ? task.taskTypeDisplay : task.plantName;
    final place = [
      task.isOutdoor ? 'Outdoor' : 'Indoor',
      if (task.patchName.isNotEmpty) task.patchName,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 2, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CheckButton(
            taskId: task.id,
            done: done,
            busy: busy,
            onTap: onToggle,
          ),
          const SizedBox(width: 4),
          Container(
            width: 38,
            height: 38,
            margin: const EdgeInsets.only(top: 3, right: 12),
            decoration: BoxDecoration(
              color: done ? const Color(0xFFEAEFE2) : look.background,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(
              child: CareLineIcon(
                task.taskType,
                size: 20,
                color: done ? AppColors.inkMuted : look.color,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTheme.heading(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: done ? AppColors.inkMuted : AppColors.ink,
                      height: 1.15,
                    ).copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    place,
                    style: AppTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _Meta(task.taskTypeDisplay, color: look.color),
                      _Meta(
                        '${task.dueDate.day} ${CareFormat.monthShort(task.dueDate)}',
                        color: AppColors.inkMuted,
                      ),
                      if (late)
                        _Chip(
                          _daysLate > 0
                              ? 'Terlambat $_daysLate hari'
                              : 'Terlambat',
                          background: const Color(0xFFFBDCD5),
                          color: const Color(0xFFA3301F),
                        ),
                    ],
                  ),
                  if (task.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      task.notes,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          PopupMenuButton<CareTaskAction>(
            key: Key('menu-${task.id}'),
            tooltip: 'Aksi tugas',
            enabled: !busy,
            icon: const Icon(Icons.more_vert, color: AppColors.inkMuted),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onSelected: onAction,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: CareTaskAction.edit,
                child: Row(children: [
                  const CareLineIcon('edit',
                      size: 18, color: AppColors.inkMuted),
                  const SizedBox(width: 10),
                  Text('Ubah', style: AppTheme.body(fontWeight: FontWeight.w600)),
                ]),
              ),
              PopupMenuItem(
                value: CareTaskAction.delete,
                child: Row(children: [
                  const CareLineIcon('trash',
                      size: 18, color: Color(0xFFA3301F)),
                  const SizedBox(width: 10),
                  Text(
                    'Hapus',
                    style: AppTheme.body(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFA3301F),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lingkaran centang yang terisi hijau saat tugas selesai.
class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.taskId,
    required this.done,
    required this.busy,
    required this.onTap,
  });

  final int taskId;
  final bool done;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: busy
          ? const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Semantics(
              button: true,
              checked: done,
              label: done ? 'Batalkan selesai' : 'Tandai selesai',
              excludeSemantics: true,
              child: InkResponse(
                key: Key('toggle-$taskId'),
                radius: 26,
                onTap: onTap,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? const Color(0xFF167A38) : Colors.white,
                      border: Border.all(
                        color: done
                            ? const Color(0xFF167A38)
                            : const Color(0xFFB9A46A),
                        width: 2,
                      ),
                    ),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: done ? 1 : 0,
                      child: const Center(
                        child: CareLineIcon('check',
                            size: 17, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Ikon dan warna per jenis tugas, supaya daftar mudah dipindai.
class _TypeLook {
  const _TypeLook(this.color, this.background);

  final Color color;
  final Color background;

  static _TypeLook of(String type) {
    switch (type) {
      case 'fertilizing':
        return const _TypeLook(Color(0xFF167A38), Color(0xFFE2F4E5));
      case 'pruning':
        return const _TypeLook(Color(0xFF9A4A12), Color(0xFFFDE5CB));
      case 'repotting':
        return const _TypeLook(Color(0xFF8A6A4A), Color(0xFFF4DCAA));
      case 'harvesting':
        return const _TypeLook(Color(0xFFB36A00), Color(0xFFFFE9BF));
      case 'inspection':
        return const _TypeLook(Color(0xFF4C6853), Color(0xFFEAEFE2));
      default:
        return const _TypeLook(Color(0xFF1F6F99), Color(0xFFDCEDF3));
    }
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.label, {required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTheme.body(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.4,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.background, required this.color});

  final String label;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
          height: 1.5,
        ),
      ),
    );
  }
}
