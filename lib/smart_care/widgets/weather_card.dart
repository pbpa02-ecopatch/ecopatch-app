import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';
import 'package:ecopatch_app/smart_care/utils/care_format.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kartu cuaca hari ini, saran perawatan, dan prakiraan 7 hari.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.forecast});

  final WeatherForecast forecast;

  @override
  Widget build(BuildContext context) {
    final advice = forecast.advice;
    final temperature = forecast.temperature;
    final humidity = forecast.humidity;
    final rain = forecast.rainProbability;
    final rainMm = forecast.rainMm;

    return Container(
      key: const Key('weather-card'),
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined,
                  color: AppColors.accentMango, size: 22),
              const SizedBox(width: 8),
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
                          fontSize: 12.5,
                          color: AppColors.inkMuted,
                          height: 1.3,
                        ),
                      ),
                  ],
                ),
              ),
              if (temperature != null)
                Text(
                  '${CareFormat.number(temperature)}°C',
                  style: AppTheme.heading(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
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
                  icon: Icons.grain,
                  label: '${CareFormat.number(rainMm)} mm',
                ),
            ],
          ),
          if (advice.pill.isNotEmpty || advice.message.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.brand300.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (advice.pill.isNotEmpty)
                    Text(
                      advice.pill,
                      style: AppTheme.body(
                        fontWeight: FontWeight.w700,
                        color: AppColors.sideActiveEdge,
                      ),
                    ),
                  if (advice.message.isNotEmpty)
                    Text(
                      advice.message,
                      style: AppTheme.body(fontSize: 13, color: AppColors.ink),
                    ),
                ],
              ),
            ),
          ],
          if (forecast.daily.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 92,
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
        color: AppColors.surface100,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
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
        color: day.rainy ? AppColors.accentSky.withValues(alpha: 0.12) : AppColors.surface100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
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
          if (max != null)
            line(
              '${CareFormat.number(max)}°',
              AppTheme.body(
                fontSize: 11.5,
                color: AppColors.inkMuted,
                height: 1.3,
              ),
            ),
          if (rain != null)
            line(
              '${CareFormat.number(rain)}%',
              AppTheme.body(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.accentSky,
                height: 1.3,
              ),
            ),
          if (day.label.isNotEmpty)
            line(
              day.label,
              AppTheme.body(
                fontSize: 10.5,
                color: AppColors.inkMuted,
                height: 1.3,
              ),
            ),
        ],
      ),
    );
  }
}
