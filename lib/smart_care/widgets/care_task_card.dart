import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

enum CareTaskAction { edit, delete }

/// Kartu satu tugas perawatan dengan tombol selesai/batal dan menu ubah/hapus.
class CareTaskCard extends StatelessWidget {
  const CareTaskCard({
    super.key,
    required this.task,
    required this.busy,
    required this.onToggle,
    required this.onAction,
  });

  final CareTaskEntry task;

  /// True selama request untuk tugas ini berjalan, mencegah ketukan ganda.
  final bool busy;
  final VoidCallback onToggle;
  final ValueChanged<CareTaskAction> onAction;

  @override
  Widget build(BuildContext context) {
    final done = task.isCompleted;
    final muted = done ? AppColors.inkMuted : AppColors.ink;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 4, 10),
      decoration: AppTheme.card(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : IconButton(
                    key: Key('toggle-${task.id}'),
                    tooltip: done ? 'Batalkan selesai' : 'Tandai selesai',
                    onPressed: onToggle,
                    icon: Icon(
                      done ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: done ? AppColors.brand600 : AppColors.inkMuted,
                      size: 28,
                    ),
                  ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.plantName.isEmpty ? task.taskTypeDisplay : task.plantName,
                    style: AppTheme.heading(fontSize: 18, color: muted).copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Pill(
                        label: task.taskTypeDisplay,
                        color: AppColors.brand300,
                        textColor: AppColors.sideActiveEdge,
                      ),
                      _Pill(
                        label: CareFormat.dateWithDay(task.dueDate),
                        color: AppColors.surface300,
                        textColor: AppColors.ink,
                      ),
                      if (task.patchName.isNotEmpty)
                        _Pill(
                          label: task.patchName,
                          color: AppColors.surface100,
                          textColor: AppColors.inkMuted,
                        ),
                      _Pill(
                        label: task.isOutdoor ? 'Outdoor' : 'Indoor',
                        color: AppColors.surface100,
                        textColor: AppColors.inkMuted,
                      ),
                      if (task.isOverdue && !done)
                        _Pill(
                          label: 'Terlambat',
                          color: AppColors.danger.withValues(alpha: 0.14),
                          textColor: AppColors.danger,
                        ),
                    ],
                  ),
                  if (task.notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      task.notes,
                      style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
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
            onSelected: onAction,
            itemBuilder: (_) => const [
              PopupMenuItem(value: CareTaskAction.edit, child: Text('Ubah')),
              PopupMenuItem(value: CareTaskAction.delete, child: Text('Hapus')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.3,
        ),
      ),
    );
  }
}
