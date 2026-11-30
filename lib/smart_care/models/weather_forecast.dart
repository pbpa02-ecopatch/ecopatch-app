/// Saran perawatan dari server (`recommendation` di `GET /api/weather/`).
///
/// `pill` adalah judul pendek ("Hujan cukup deras"), `message` kalimat saran,
/// `tone` salah satu `rain`, `drizzle`, `heat`, `humid`, `ok`.
class WeatherAdvice {
  const WeatherAdvice({
    required this.pill,
    required this.message,
    required this.tone,
  });

  final String pill;
  final String message;
  final String tone;

  factory WeatherAdvice.fromJson(Object? json) {
    final map = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    return WeatherAdvice(
      pill: map['pill'] as String? ?? '',
      message: map['message'] as String? ?? '',
      tone: map['tone'] as String? ?? 'ok',
    );
  }
}

/// Satu hari pada prakiraan 7 hari (`daily[]`).
class WeatherDay {
  const WeatherDay({
    required this.date,
    this.temperatureMax,
    this.rainProbability,
    this.rainMm,
    this.label = '',
    this.sky = 'soft',
    this.icon = 'cloud',
    this.advice,
    this.rainy = false,
  });

  final DateTime date;
  final double? temperatureMax;
  final double? rainProbability;
  final double? rainMm;

  /// Label cuaca hari itu, misalnya "Cerah berawan" (`outlook.label`).
  final String label;

  /// Langit adegan di atas: `clear`, `soft`, atau `rain` (`outlook.sky`).
  final String sky;

  /// Ikon cuaca: `sun`, `cloudsun`, `cloud`, atau `rain` (`outlook.icon`).
  final String icon;

  /// Saran khusus hari itu (`recommendation` milik tiap hari di `daily[]`).
  final WeatherAdvice? advice;
  final bool rainy;

  static WeatherDay? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final date = DateTime.tryParse(raw['date'] as String? ?? '');
    if (date == null) return null;
    final outlook = raw['outlook'];
    return WeatherDay(
      date: date,
      temperatureMax: _numOrNull(raw['temperature_max']),
      rainProbability: _numOrNull(raw['rain_probability']),
      rainMm: _numOrNull(raw['rain_mm']),
      label: outlook is Map<String, dynamic>
          ? outlook['label'] as String? ?? ''
          : '',
      sky: outlook is Map<String, dynamic>
          ? outlook['sky'] as String? ?? 'soft'
          : 'soft',
      icon: outlook is Map<String, dynamic>
          ? outlook['icon'] as String? ?? 'cloud'
          : 'cloud',
      advice: raw['recommendation'] is Map<String, dynamic>
          ? WeatherAdvice.fromJson(raw['recommendation'])
          : null,
      rainy: raw['rainy'] as bool? ?? false,
    );
  }
}

/// Respons `GET /api/weather/`: cuaca hari ini, saran, dan prakiraan harian.
///
/// Nilai angka bisa null dari Open-Meteo, jadi semuanya opsional.
class WeatherForecast {
  const WeatherForecast({
    required this.city,
    required this.condition,
    required this.advice,
    required this.daily,
    this.temperature,
    this.humidity,
    this.rainProbability,
    this.rainMm,
  });

  final String city;
  final String condition;
  final double? temperature;
  final double? humidity;
  final double? rainProbability;
  final double? rainMm;
  final WeatherAdvice advice;
  final List<WeatherDay> daily;

  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'];
    return WeatherForecast(
      city: json['city'] as String? ?? '',
      condition: json['condition'] as String? ?? '',
      temperature: _numOrNull(json['temperature']),
      humidity: _numOrNull(json['humidity']),
      rainProbability: _numOrNull(json['rain_probability']),
      rainMm: _numOrNull(json['rain_mm']),
      advice: WeatherAdvice.fromJson(json['recommendation']),
      daily: daily is List
          ? daily.map(WeatherDay.tryParse).whereType<WeatherDay>().toList()
          : const [],
    );
  }
}

double? _numOrNull(Object? value) => value is num ? value.toDouble() : null;
