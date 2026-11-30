import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

const Color _muted = Color(0xFF4C6853);
const Color _brandStrong = Color(0xFF167A38);
const Color _brandEdge = Color(0xFF0F5A28);
const Color _line = Color(0x61B69A63);

/// Tanggal terpilih dengan tombol kalender di sampingnya.
class CareDateHeader extends StatelessWidget {
  const CareDateHeader({super.key, required this.date, required this.onPick});

  final DateTime date;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            CareFormat.dateFull(date),
            key: const Key('date-title'),
            style: AppTheme.heading(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _RoundButton(
          key: const Key('pick-date'),
          tooltip: 'Pilih tanggal',
          icon: 'calendar',
          onTap: onPick,
        ),
      ],
    );
  }
}

/// Panah minggu lalu, rentang minggu dengan "Hari ini", dan panah minggu depan.
class CareWeekControls extends StatelessWidget {
  const CareWeekControls({
    super.key,
    required this.selected,
    required this.isToday,
    required this.onShiftWeek,
    required this.onToday,
  });

  final DateTime selected;
  final bool isToday;
  final ValueChanged<int> onShiftWeek;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final monday = CareWeekStrip.mondayOf(selected);
    final sunday = monday.add(const Duration(days: 6));
    final range = monday.month == sunday.month
        ? '${monday.day} – ${sunday.day} ${CareFormat.monthShort(sunday)}'
        : '${monday.day} ${CareFormat.monthShort(monday)} – '
            '${sunday.day} ${CareFormat.monthShort(sunday)}';

    return Row(
      children: [
        _RoundButton(
          key: const Key('week-prev'),
          tooltip: 'Minggu lalu',
          icon: 'chevron-left',
          onTap: () => onShiftWeek(-1),
        ),
        Expanded(
          child: InkWell(
            key: const Key('go-today'),
            borderRadius: BorderRadius.circular(16),
            onTap: onToday,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    range,
                    key: const Key('week-range'),
                    style: AppTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _muted,
                      height: 1.3,
                    ),
                  ),
                  Text(
                    'Hari ini',
                    style: AppTheme.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isToday ? _muted : _brandStrong,
                      height: 1.3,
                    ).copyWith(
                      decoration: isToday
                          ? TextDecoration.none
                          : TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _RoundButton(
          key: const Key('week-next'),
          tooltip: 'Minggu depan',
          icon: 'chevron-right',
          onTap: () => onShiftWeek(1),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: Colors.white.withValues(alpha: 0.7),
          shape: const CircleBorder(side: BorderSide(color: _line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: CareLineIcon(icon, size: 20, color: _brandStrong),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tujuh hari satu minggu (Senin sampai Minggu) dengan ikon cuaca per hari.
class CareWeekStrip extends StatelessWidget {
  const CareWeekStrip({
    super.key,
    required this.selected,
    required this.today,
    required this.weather,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final WeatherForecast? weather;
  final ValueChanged<DateTime> onSelect;

  /// Senin dari minggu yang memuat [date].
  static DateTime mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  WeatherDay? _dayFor(DateTime date) {
    final list = weather?.daily ?? const <WeatherDay>[];
    for (final day in list) {
      if (CareFormat.sameDay(day.date, date)) return day;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final monday = mondayOf(selected);
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _DayCell(
                date: monday.add(Duration(days: i)),
                isSelected:
                    CareFormat.sameDay(monday.add(Duration(days: i)), selected),
                isToday:
                    CareFormat.sameDay(monday.add(Duration(days: i)), today),
                weather: _dayFor(monday.add(Duration(days: i))),
                onTap: () => onSelect(monday.add(Duration(days: i))),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.weather,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final WeatherDay? weather;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nameColor = isSelected ? const Color(0xFFD6F2DC) : _muted;
    final numColor = isSelected ? Colors.white : const Color(0xFF17301F);
    final mm = weather?.rainMm;
    final amount = (mm != null && mm >= 0.5) ? CareFormat.mm(mm) : '';
    final heavy = weather?.rainy ?? false;
    final wxColor = isSelected
        ? (heavy ? Colors.white : const Color(0xFFD6F2DC))
        : (heavy ? const Color(0xFF1F6F99) : _muted);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${CareFormat.dateFull(date)}'
          '${isToday ? ', hari ini' : ''}'
          '${heavy && amount.isNotEmpty ? '. Hujan $amount milimeter' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('date-${formatApiDate(date)}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          transform: Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
          constraints: const BoxConstraints(minHeight: 100),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? _brandStrong : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? const [BoxShadow(color: _brandEdge, offset: Offset(0, 5))]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                CareFormat.dayShort(date).toUpperCase(),
                style: AppTheme.body(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: nameColor,
                  height: 1.2,
                ).copyWith(letterSpacing: 0.5),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 34,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: AppTheme.heading(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: numColor,
                        height: 1,
                      ),
                    ),
                    if (isToday)
                      Positioned(
                        bottom: 0,
                        child: Container(
                          width: 18,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF9D2E),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 32,
                child: weather == null
                    ? null
                    : Column(
                        children: [
                          CareLineIcon(weather!.icon, size: 17, color: wxColor),
                          if (amount.isNotEmpty)
                            Text(
                              amount,
                              style: AppTheme.body(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: wxColor,
                                height: 1.2,
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
