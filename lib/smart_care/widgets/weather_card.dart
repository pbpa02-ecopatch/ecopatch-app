import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Warna dan ikon langit per `tone` saran cuaca, mengikuti adegan balkon di web.
class _Sky {
  const _Sky({
    required this.top,
    required this.bottom,
    required this.pillBg,
    required this.pillFg,
    required this.icon,
    required this.iconColor,
  });

  final Color top;
  final Color bottom;
  final Color pillBg;
  final Color pillFg;
  final IconData icon;
  final Color iconColor;

  static _Sky of(String tone) {
    switch (tone) {
      case 'rain':
        return const _Sky(
          top: Color(0xFFB4D3E3),
          bottom: Color(0xFFDCEDF3),
          pillBg: Color(0xFFDCEDF3),
          pillFg: Color(0xFF1F6F99),
          icon: Icons.thunderstorm_outlined,
          iconColor: Color(0xFF1F6F99),
        );
      case 'drizzle':
        return const _Sky(
          top: Color(0xFFC6DFEA),
          bottom: Color(0xFFEAF3F6),
          pillBg: Color(0xFFDCEDF3),
          pillFg: Color(0xFF1F6F99),
          icon: Icons.grain,
          iconColor: Color(0xFF4AA6CF),
        );
      case 'heat':
        return const _Sky(
          top: Color(0xFFFFD99A),
          bottom: Color(0xFFFFF0CC),
          pillBg: Color(0xFFFDE5CB),
          pillFg: Color(0xFF9A4A12),
          icon: Icons.wb_sunny,
          iconColor: AppColors.accentMango,
        );
      case 'humid':
        return const _Sky(
          top: Color(0xFFCFE8D8),
          bottom: Color(0xFFEAF5EC),
          pillBg: Color(0xFFE2F4E5),
          pillFg: Color(0xFF167A38),
          icon: Icons.water_drop_outlined,
          iconColor: Color(0xFF2E9B6A),
        );
      default:
        return const _Sky(
          top: Color(0xFFCDEFFF),
          bottom: Color(0xFFFFF6D8),
          pillBg: Color(0xFFE2F4E5),
          pillFg: Color(0xFF167A38),
          icon: Icons.wb_sunny_outlined,
          iconColor: AppColors.accentMango,
        );
    }
  }
}

/// Adegan cuaca hari ini: langit berubah mengikuti saran, plus prakiraan 7 hari.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.forecast});

  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final advice = forecast.advice;
    final sky = _Sky.of(advice.tone);
    final temperature = forecast.temperature;
    final humidity = forecast.humidity;
    final rain = forecast.rainProbability;
    final rainMm = forecast.rainMm;

    return Container(
      key: const Key('weather-card'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.top, sky.bottom],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
                child: Icon(sky.icon, color: sky.iconColor, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      forecast.city.isEmpty
                          ? 'Cuaca hari ini'
                          : 'Cuaca di ${forecast.city}',
                      style: AppTheme.heading(fontSize: 18),
                    ),
                    if (forecast.condition.isNotEmpty)
                      Text(
                        forecast.condition,
                        style: AppTheme.body(
                          fontSize: 13,
                          color: AppColors.inkMuted,
                          height: 1.3,
                        ),
                      ),
                  ],
                ),
              ),
              if (temperature != null)
                Text(
                  '${CareFormat.number(temperature)}°',
                  style: AppTheme.heading(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (humidity != null)
                _Stat(
                  icon: Icons.water_drop_outlined,
                  label: 'Lembap ${CareFormat.number(humidity)}%',
                ),
              if (rain != null)
                _Stat(
                  icon: Icons.umbrella_outlined,
                  label: 'Hujan ${CareFormat.number(rain)}%',
                ),
              if (rainMm != null)
                _Stat(
                  icon: Icons.opacity,
                  label: '${CareFormat.number(rainMm)} mm',
                ),
            ],
          ),
          if (advice.pill.isNotEmpty || advice.message.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppColors.border.withValues(alpha: 0.7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (advice.pill.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: sky.pillBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        advice.pill,
                        style: AppTheme.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sky.pillFg,
                          height: 1.3,
                        ),
                      ),
                    ),
                  if (advice.pill.isNotEmpty && advice.message.isNotEmpty)
                    const SizedBox(height: 8),
                  if (advice.message.isNotEmpty)
                    Text(
                      advice.message,
                      style:
                          AppTheme.body(fontSize: 13.5, color: AppColors.ink),
                    ),
                ],
              ),
            ),
          ],
          if (forecast.daily.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: forecast.daily.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) => _DayTile(day: forecast.daily[index]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.inkMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day});

  final WeatherDay day;

  @override
  Widget build(BuildContext context) {
    final rain = day.rainProbability;
    final max = day.temperatureMax;

    // Tiap baris dibungkus FittedBox supaya teks mengecil, bukan overflow,
    // saat font sistem lebih besar atau angkanya panjang.
    Widget line(String text, TextStyle style) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: style),
        );

    return Container(
      key: Key('day-${day.date.day}-${day.date.month}'),
      width: 72,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: day.rainy ? 0.9 : 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: day.rainy
              ? AppColors.accentSky.withValues(alpha: 0.6)
              : Colors.white,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          line(
            CareFormat.dayShort(day.date),
            AppTheme.body(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          Icon(
            day.rainy ? Icons.umbrella_outlined : Icons.wb_sunny_outlined,
            size: 17,
            color: day.rainy ? AppColors.accentSky : AppColors.accentMango,
          ),
          if (max != null)
            line(
              '${CareFormat.number(max)}°',
              AppTheme.body(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          if (rain != null)
            line(
              '${CareFormat.number(rain)}%',
              AppTheme.body(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.accentSky,
                height: 1.3,
              ),
            ),
          if (day.label.isNotEmpty)
            line(
              day.label,
              AppTheme.body(
                fontSize: 10,
                color: AppColors.inkMuted,
                height: 1.3,
              ),
            ),
        ],
      ),
    );
  }
}
