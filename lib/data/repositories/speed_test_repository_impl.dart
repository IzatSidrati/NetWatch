import '../../domain/entities/speed_test_progress.dart';
import '../../domain/entities/speed_test_result.dart';
import '../../domain/repositories/speed_test_repository.dart';
import '../datasources/local_storage_datasource.dart';
import '../datasources/speed_test_engine.dart';

class SpeedTestRepositoryImpl implements SpeedTestRepository {
  SpeedTestRepositoryImpl(this._engine, this._storage);

  final SpeedTestEngine _engine;
  final LocalStorageDataSource _storage;

  @override
  Stream<SpeedTestProgress> runQuickSpeedTest() => _engine.runTest();

  @override
  void cancelActiveTest() => _engine.cancel();

  @override
  Future<List<SpeedTestResult>> getHistory() =>
      _storage.loadSpeedTestHistory();

  @override
  Future<void> saveResult(SpeedTestResult result) async {
    final current = await _storage.loadSpeedTestHistory();
    final updated = [result, ...current];
    await _storage.saveSpeedTestHistory(updated);
  }

  @override
  Future<void> deleteResult(String id) async {
    final current = await _storage.loadSpeedTestHistory();
    final updated = current.where((item) => item.id != id).toList();
    await _storage.saveSpeedTestHistory(updated);
  }

  @override
  Future<void> clearHistory() async {
    await _storage.saveSpeedTestHistory(const []);
  }
}
