import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';

/// Status kartu cuaca. Kegagalan cuaca tidak boleh menyembunyikan tugas.
enum WeatherStatus { loading, ready, unavailable }

/// State layar Smart Care: tugas per tanggal, filter status, dan cuaca.
class CareController extends ChangeNotifier {
  CareController({CareService? service, DateTime? today})
      : _service = service ?? CareService(),
        _today = _dateOnly(today ?? DateTime.now()),
        _date = _dateOnly(today ?? DateTime.now());

  final CareService _service;
  final DateTime _today;

  DateTime? _date;
  CareStatusFilter _status = CareStatusFilter.all;
  List<CareTaskEntry> _tasks = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasNext = false;
  int _page = 1;
  int _total = 0;
  String? _error;
  bool _needsLogin = false;

  WeatherForecast? _weather;
  WeatherStatus _weatherStatus = WeatherStatus.loading;

  final Set<int> _busyIds = <int>{};
  int _generation = 0;
  bool _disposed = false;

  CareService get service => _service;

  /// Tanggal yang dipilih, atau null untuk semua tanggal.
  DateTime? get date => _date;

  /// Hari ini menurut controller (bisa diatur test), tanpa jam.
  DateTime get today => _today;
  CareStatusFilter get status => _status;
  List<CareTaskEntry> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasNext => _hasNext;
  int get total => _total;
  String? get error => _error;

  /// Server menjawab 401/403, jadi pengguna perlu masuk dulu.
  bool get needsLogin => _needsLogin;

  WeatherForecast? get weather => _weather;
  WeatherStatus get weatherStatus => _weatherStatus;

  bool isBusy(int id) => _busyIds.contains(id);

  /// Memuat tugas dan cuaca bersamaan saat layar dibuka.
  Future<void> init() => Future.wait([load(), loadWeather()]);

  /// Memuat halaman pertama. [refresh] mempertahankan list lama selama request
  /// berjalan agar pull-to-refresh tidak mengosongkan layar.
  Future<void> load({bool refresh = false}) async {
    final generation = ++_generation;
    _page = 1;
    _error = null;
    _needsLogin = false;
    _isLoadingMore = false;

    final keepList = refresh && _tasks.isNotEmpty;
    if (!keepList) {
      _tasks = const [];
      _hasNext = false;
      _total = 0;
      _isLoading = true;
    }
    _notify();

    try {
      final result = await _service.fetchTasks(date: _date, status: _status);
      if (generation != _generation || _disposed) return;
      _tasks = result.results;
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _recordError(error);
    } finally {
      if (generation == _generation && !_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasNext) return;

    final generation = _generation;
    _isLoadingMore = true;
    _notify();

    try {
      final result = await _service.fetchTasks(
        date: _date,
        status: _status,
        page: _page + 1,
      );
      if (generation != _generation || _disposed) return;
      _page += 1;
      _tasks = [..._tasks, ...result.results];
      _hasNext = result.hasNext;
      _total = result.count;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      // Daftar yang sudah tampil dipertahankan; pengguna bisa mencoba lagi.
      _error = _messageFor(error);
    } finally {
      if (generation == _generation && !_disposed) {
        _isLoadingMore = false;
        _notify();
      }
    }
  }

  /// Memuat cuaca. Gagal (misalnya `503` dari Open-Meteo) hanya menyembunyikan
  /// kartu cuaca, daftar tugas tetap tampil.
  Future<void> loadWeather() async {
    _weatherStatus = WeatherStatus.loading;
    _notify();
    try {
      final forecast = await _service.fetchWeather();
      if (_disposed) return;
      _weather = forecast;
      _weatherStatus = WeatherStatus.ready;
    } catch (_) {
      if (_disposed) return;
      _weather = null;
      _weatherStatus = WeatherStatus.unavailable;
    }
    _notify();
  }

  /// Pilih tanggal, atau null untuk semua tanggal.
  Future<void> setDate(DateTime? date) {
    final next = date == null ? null : _dateOnly(date);
    if (next == _date) return Future.value();
    _date = next;
    return load();
  }

  Future<void> setStatus(CareStatusFilter status) {
    if (status == _status) return Future.value();
    _status = status;
    return load();
  }

  /// Tandai selesai atau batalkan. Mengembalikan pesan error, atau null bila
  /// berhasil.
  ///
  /// Optimistic update: layar langsung menampilkan hasilnya tanpa menunggu
  /// server. Bila server menolak atau jaringan putus, daftar dikembalikan ke
  /// keadaan semula dan pesan galat dikembalikan untuk ditampilkan.
  Future<String?> toggleComplete(CareTaskEntry task) async {
    if (_busyIds.contains(task.id)) return null;
    _busyIds.add(task.id);

    final generation = _generation;
    final snapshotTasks = _tasks;
    final snapshotTotal = _total;
    final completing = !task.isCompleted;
    _applyUpdate(task.withCompleted(completing, today: _today));
    _notify();

    try {
      final updated = completing
          ? await _service.completeTask(task.id)
          : await _service.undoTask(task.id);
      if (_disposed) return null;
      _applyUpdate(updated);
      return null;
    } catch (error) {
      // Daftar yang sudah dimuat ulang (filter atau tanggal berganti) tidak
      // dikembalikan ke salinan lama.
      if (!_disposed && generation == _generation) {
        _tasks = snapshotTasks;
        _total = snapshotTotal;
      }
      return _messageFor(error);
    } finally {
      _busyIds.remove(task.id);
      _notify();
    }
  }

  /// Hapus tugas. Konfirmasi dialog dilakukan oleh layar sebelum memanggil ini.
  Future<String?> delete(CareTaskEntry task) async {
    if (_busyIds.contains(task.id)) return null;
    _busyIds.add(task.id);
    _notify();
    try {
      await _service.deleteTask(task.id);
      if (_disposed) return null;
      _tasks = _tasks.where((t) => t.id != task.id).toList();
      if (_total > 0) _total -= 1;
      return null;
    } catch (error) {
      return _messageFor(error);
    } finally {
      _busyIds.remove(task.id);
      _notify();
    }
  }

  /// Dipanggil setelah form menyimpan, supaya daftar mengikuti server.
  Future<void> reloadAfterSave() => load(refresh: true);

  /// Mengganti tugas di daftar dengan [updated], atau mencabutnya bila tidak
  /// lagi cocok dengan filter status. Tugas yang sudah tidak ada di daftar
  /// dibiarkan, supaya total tidak berkurang dua kali.
  void _applyUpdate(CareTaskEntry updated) {
    if (!_tasks.any((task) => task.id == updated.id)) return;
    final stillVisible = switch (_status) {
      CareStatusFilter.all => true,
      CareStatusFilter.pending => !updated.isCompleted,
      CareStatusFilter.completed => updated.isCompleted,
    };
    _tasks = [
      for (final task in _tasks)
        if (task.id != updated.id)
          task
        else if (stillVisible)
          updated,
    ];
    if (!stillVisible && _total > 0) _total -= 1;
  }

  void _recordError(Object error) {
    _needsLogin = error is ApiException && error.isAuthError;
    _error = _messageFor(error);
  }

  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    return 'Tidak bisa terhubung ke server. Periksa koneksimu lalu coba lagi.';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
