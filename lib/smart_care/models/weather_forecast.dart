/// Cuaca hari ini dari `GET /api/weather/`.
class WeatherToday {
  const WeatherToday({
    required this.temperature,
    required this.humidity,
    required this.rainProbability,
    required this.precipitation,
  });

  final double temperature;
  final double humidity;
  final double rainProbability;
  final double precipitation;

  factory WeatherToday.fromJson(Map<String, dynamic> json) => WeatherToday(
        temperature: _num(json['temperature']),
        humidity: _num(json['humidity']),
        rainProbability: _num(json['rain_probability']),
        precipitation: _num(json['precipitation']),
      );
}

/// Saran perawatan yang dihitung server dari cuaca.
class WeatherAdvice {
  const WeatherAdvice({required this.title, required this.message});

  final String title;
  final String message;

  factory WeatherAdvice.fromJson(Map<String, dynamic> json) => WeatherAdvice(
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
      );
}

/// Satu hari pada prakiraan 7 hari.
///
/// Bentuk `daily` belum dibakukan di `ARCHITECTURE.md`, jadi semua field
/// bersifat opsional dan tampilan hanya menampilkan yang tersedia.
class WeatherDay {
  const WeatherDay({
    required this.date,
    this.tempMax,
    this.tempMin,
    this.rainProbability,
    this.precipitation,
  });

  final DateTime date;
  final double? tempMax;
  final double? tempMin;
  final double? rainProbability;
  final double? precipitation;

  static WeatherDay? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final date = DateTime.tryParse(raw['date'] as String? ?? '');
    if (date == null) return null;
    return WeatherDay(
      date: date,
      tempMax: _numOrNull(raw['temp_max'] ?? raw['temperature_max']),
      tempMin: _numOrNull(raw['temp_min'] ?? raw['temperature_min']),
      rainProbability: _numOrNull(raw['rain_probability']),
      precipitation: _numOrNull(raw['precipitation']),
    );
  }
}

/// Respons lengkap `GET /api/weather/`.
class WeatherForecast {
  const WeatherForecast({
    required this.city,
    required this.today,
    required this.advice,
    required this.daily,
  });

  final String city;
  final WeatherToday today;
  final WeatherAdvice advice;
  final List<WeatherDay> daily;

  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    final today = json['today'];
    final advice = json['advice'];
    final daily = json['daily'];
    return WeatherForecast(
      city: json['city'] as String? ?? '',
      today: WeatherToday.fromJson(
        today is Map<String, dynamic> ? today : const {},
      ),
      advice: WeatherAdvice.fromJson(
        advice is Map<String, dynamic> ? advice : const {},
      ),
      daily: daily is List
          ? daily.map(WeatherDay.tryParse).whereType<WeatherDay>().toList()
          : const [],
    );
  }
}

double _num(Object? value) => _numOrNull(value) ?? 0;

double? _numOrNull(Object? value) => value is num ? value.toDouble() : null;
