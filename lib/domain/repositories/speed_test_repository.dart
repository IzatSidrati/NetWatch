import '../entities/speed_test_progress.dart';
import '../entities/speed_test_result.dart';

/// Repository contract for running speed tests and persisting history.
abstract class SpeedTestRepository {
  Stream<SpeedTestProgress> runQuickSpeedTest();
  void cancelActiveTest();
  Future<List<SpeedTestResult>> getHistory();
  Future<void> saveResult(SpeedTestResult result);
  Future<void> deleteResult(String id);
  Future<void> clearHistory();
}
