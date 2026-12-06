import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/constants/speed_test_endpoints.dart';
import '../../domain/entities/speed_test_progress.dart';

/// 100% Pure Dart Quick Speed Test & Ping Engine.
///
/// Works natively across Android, iOS, and Web using streaming `package:http`.
/// Measures:
///  1. Latency (Ping ms) & Jitter (ms) against global CDN endpoints.
///  2. Real-time Download throughput over ~8–10 seconds with smooth samples.
///  3. Real-time Upload throughput over ~6–7 seconds with smooth samples.
class SpeedTestEngine {
  SpeedTestEngine({http.Client? client}) : _externalClient = client;

  final http.Client? _externalClient;
  bool _isCancelled = false;
  http.Client? _activeClient;

  /// Cancels any in-flight speed test and closes active HTTP sockets.
  void cancel() {
    _isCancelled = true;
    if (_externalClient == null) {
      _activeClient?.close();
    }
    _activeClient = null;
  }

  /// Runs a full Ping -> Download -> Upload sequence and emits smooth
  /// [SpeedTestProgress] updates.
  Stream<SpeedTestProgress> runTest({
    Duration downloadDuration = const Duration(seconds: 9),
    Duration uploadDuration = const Duration(seconds: 6),
  }) async* {
    _isCancelled = false;
    final client = _externalClient ?? http.Client();
    _activeClient = client;

    int totalBytes = 0;
    double? pingMs;
    double? jitterMs;
    double downloadAvgBps = 0;
    double uploadAvgBps = 0;
    final downloadSamples = <double>[];
    final uploadSamples = <double>[];

    try {
      // ------------------------------------------------------------------
      // PHASE 1: PING & JITTER (0% -> 15%)
      // ------------------------------------------------------------------
      yield const SpeedTestProgress(
        stage: SpeedTestStage.ping,
        overallProgress: 0.04,
        statusMessage: 'Measuring latency & jitter...',
      );

      final pingResult = await _measurePingAndJitter(client);
      if (_isCancelled) {
        yield const SpeedTestProgress(
          stage: SpeedTestStage.cancelled,
          overallProgress: 0,
          statusMessage: 'Speed test cancelled',
        );
        return;
      }

      pingMs = pingResult.pingMs;
      jitterMs = pingResult.jitterMs;

      yield SpeedTestProgress(
        stage: SpeedTestStage.ping,
        overallProgress: 0.15,
        pingMs: pingMs,
        jitterMs: jitterMs,
        statusMessage:
            'Ping ${pingMs.round()} ms · Jitter ${jitterMs.round()} ms',
      );

      // ------------------------------------------------------------------
      // PHASE 2: REAL-TIME DOWNLOAD (15% -> 65%)
      // ------------------------------------------------------------------
      yield SpeedTestProgress(
        stage: SpeedTestStage.download,
        overallProgress: 0.16,
        pingMs: pingMs,
        jitterMs: jitterMs,
        statusMessage: 'Testing download speed...',
      );

      await for (final update in _measureDownload(
        client: client,
        duration: downloadDuration,
      )) {
        if (_isCancelled) {
          yield const SpeedTestProgress(
            stage: SpeedTestStage.cancelled,
            overallProgress: 0,
            statusMessage: 'Speed test cancelled',
          );
          return;
        }
        downloadAvgBps = update.averageBytesPerSec;
        downloadSamples.add(update.instantBytesPerSec);
        totalBytes = update.totalBytes;

        yield SpeedTestProgress(
          stage: SpeedTestStage.download,
          overallProgress: 0.15 + (update.phaseProgress * 0.50),
          currentSpeedBytesPerSec: update.instantBytesPerSec,
          downloadBytesPerSec: downloadAvgBps,
          pingMs: pingMs,
          jitterMs: jitterMs,
          bytesTransferred: totalBytes,
          downloadSamples: List.unmodifiable(downloadSamples),
          statusMessage: 'Downloading from Global CDN...',
        );
      }

      // ------------------------------------------------------------------
      // PHASE 3: REAL-TIME UPLOAD (65% -> 98%)
      // ------------------------------------------------------------------
      yield SpeedTestProgress(
        stage: SpeedTestStage.upload,
        overallProgress: 0.66,
        downloadBytesPerSec: downloadAvgBps,
        pingMs: pingMs,
        jitterMs: jitterMs,
        bytesTransferred: totalBytes,
        downloadSamples: List.unmodifiable(downloadSamples),
        statusMessage: 'Testing upload speed...',
      );

      final downloadTotalBytes = totalBytes;
      await for (final update in _measureUpload(
        client: client,
        duration: uploadDuration,
      )) {
        if (_isCancelled) {
          yield const SpeedTestProgress(
            stage: SpeedTestStage.cancelled,
            overallProgress: 0,
            statusMessage: 'Speed test cancelled',
          );
          return;
        }
        uploadAvgBps = update.averageBytesPerSec;
        uploadSamples.add(update.instantBytesPerSec);
        totalBytes = downloadTotalBytes + update.totalBytes;

        yield SpeedTestProgress(
          stage: SpeedTestStage.upload,
          overallProgress: 0.65 + (update.phaseProgress * 0.33),
          currentSpeedBytesPerSec: update.instantBytesPerSec,
          downloadBytesPerSec: downloadAvgBps,
          uploadBytesPerSec: uploadAvgBps,
          pingMs: pingMs,
          jitterMs: jitterMs,
          bytesTransferred: totalBytes,
          downloadSamples: List.unmodifiable(downloadSamples),
          uploadSamples: List.unmodifiable(uploadSamples),
          statusMessage: 'Uploading to Global CDN...',
        );
      }

      // ------------------------------------------------------------------
      // COMPLETED (100%)
      // ------------------------------------------------------------------
      yield SpeedTestProgress(
        stage: SpeedTestStage.completed,
        overallProgress: 1.0,
        currentSpeedBytesPerSec: downloadAvgBps,
        downloadBytesPerSec: downloadAvgBps,
        uploadBytesPerSec: uploadAvgBps,
        pingMs: pingMs,
        jitterMs: jitterMs,
        bytesTransferred: totalBytes,
        downloadSamples: List.unmodifiable(downloadSamples),
        uploadSamples: List.unmodifiable(uploadSamples),
        statusMessage: 'Speed test completed',
      );
    } catch (e) {
      if (_isCancelled) {
        yield const SpeedTestProgress(
          stage: SpeedTestStage.cancelled,
          overallProgress: 0,
          statusMessage: 'Speed test cancelled',
        );
      } else {
        yield SpeedTestProgress(
          stage: SpeedTestStage.failed,
          overallProgress: 0,
          downloadBytesPerSec: downloadAvgBps,
          uploadBytesPerSec: uploadAvgBps,
          pingMs: pingMs,
          jitterMs: jitterMs,
          bytesTransferred: totalBytes,
          downloadSamples: List.unmodifiable(downloadSamples),
          uploadSamples: List.unmodifiable(uploadSamples),
          statusMessage: 'Connection test failed',
          errorMessage: _friendlyError(e),
        );
      }
    } finally {
      if (_externalClient == null) {
        client.close();
      }
      _activeClient = null;
    }
  }

  /// Sends multiple lightweight HTTP probes and computes Ping (ms) & Jitter (ms).
  Future<({double pingMs, double jitterMs})> _measurePingAndJitter(
    http.Client client,
  ) async {
    const probeCount = 6;
    final rtts = <double>[];

    for (final url in SpeedTestEndpoints.pingUrls) {
      rtts.clear();
      for (int i = 0; i < probeCount; i++) {
        if (_isCancelled) break;
        final sw = Stopwatch()..start();
        try {
          final uri = Uri.parse(
            '$url${url.contains('?') ? '&' : '?'}t=${DateTime.now().microsecondsSinceEpoch}',
          );
          final response = await client
              .get(uri)
              .timeout(const Duration(seconds: 4));
          sw.stop();
          if (response.statusCode >= 200 && response.statusCode < 400) {
            rtts.add(sw.elapsedMicroseconds / 1000.0);
          }
        } catch (_) {
          sw.stop();
          // Try next probe or fallback endpoint.
        }
      }
      if (rtts.length >= 2) break;
    }

    if (rtts.isEmpty) {
      throw Exception('Unable to reach speed test servers. Check your internet.');
    }

    // Drop the first cold TCP/TLS handshake sample when enough probes exist.
    final effective = rtts.length > 3 ? rtts.sublist(1) : rtts;
    final avgPing =
        effective.reduce((a, b) => a + b) / effective.length;

    double jitter = 0;
    if (effective.length > 1) {
      double diffSum = 0;
      for (int i = 1; i < effective.length; i++) {
        diffSum += (effective[i] - effective[i - 1]).abs();
      }
      jitter = diffSum / (effective.length - 1);
    }

    return (pingMs: avgPing, jitterMs: jitter);
  }

  /// Streams download payloads for [duration] (8–10s) and yields smooth samples.
  Stream<_PhaseSample> _measureDownload({
    required http.Client client,
    required Duration duration,
  }) async* {
    final totalSw = Stopwatch()..start();
    final windowSw = Stopwatch()..start();
    int totalBytes = 0;
    int windowBytes = 0;
    double smoothedBps = 0;
    int requestIndex = 0;
    // Progressive chunk sizes: start at 2 MB, scale up to 12 MB for fast links.
    int chunkBytes = 2 * 1024 * 1024;

    while (!_isCancelled && totalSw.elapsed < duration) {
      requestIndex++;
      final uri = SpeedTestEndpoints.downloadUri(
        chunkBytes,
        DateTime.now().millisecondsSinceEpoch + requestIndex,
      );

      final request = http.Request('GET', uri);
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 400) {
        throw Exception('Download server returned HTTP ${response.statusCode}');
      }

      await for (final chunk in response.stream) {
        if (_isCancelled) break;
        totalBytes += chunk.length;
        windowBytes += chunk.length;

        final windowMs = windowSw.elapsedMilliseconds;
        if (windowMs >= 250) {
          final rawInstant = windowBytes / (windowMs / 1000.0);
          smoothedBps = smoothedBps == 0
              ? rawInstant
              : (smoothedBps * 0.45) + (rawInstant * 0.55);

          final elapsedSec =
              max(totalSw.elapsedMilliseconds / 1000.0, 0.1);
          final avgBps = totalBytes / elapsedSec;
          final progress =
              (totalSw.elapsedMilliseconds / duration.inMilliseconds)
                  .clamp(0.0, 1.0);

          yield _PhaseSample(
            instantBytesPerSec: smoothedBps,
            averageBytesPerSec: avgBps,
            totalBytes: totalBytes,
            phaseProgress: progress,
          );

          windowBytes = 0;
          windowSw.reset();
          windowSw.start();
        }

        if (totalSw.elapsed >= duration) break;
      }

      // Adapt payload size for faster connections so fewer round-trips occur.
      if (smoothedBps > 5 * 1024 * 1024) {
        chunkBytes = 12 * 1024 * 1024;
      } else if (smoothedBps > 1 * 1024 * 1024) {
        chunkBytes = 6 * 1024 * 1024;
      }
    }

    totalSw.stop();
    if (totalBytes > 0 && !_isCancelled) {
      final elapsedSec = max(totalSw.elapsedMilliseconds / 1000.0, 0.1);
      final avgBps = totalBytes / elapsedSec;
      yield _PhaseSample(
        instantBytesPerSec: smoothedBps > 0 ? smoothedBps : avgBps,
        averageBytesPerSec: avgBps,
        totalBytes: totalBytes,
        phaseProgress: 1.0,
      );
    }
  }

  /// Streams chunked POST payloads for [duration] and yields smooth samples.
  Stream<_PhaseSample> _measureUpload({
    required http.Client client,
    required Duration duration,
  }) async* {
    final totalSw = Stopwatch()..start();
    int totalBytes = 0;
    double smoothedBps = 0;
    int requestIndex = 0;

    // Pre-allocate reusable pseudo-random payload buffers (512 KB & 1.5 MB).
    final smallPayload = _buildPayload(512 * 1024);
    final largePayload = _buildPayload(1536 * 1024);

    while (!_isCancelled && totalSw.elapsed < duration) {
      requestIndex++;
      final payload =
          smoothedBps > 2 * 1024 * 1024 ? largePayload : smallPayload;
      final uri = SpeedTestEndpoints.uploadUri(
        DateTime.now().millisecondsSinceEpoch + requestIndex,
      );

      final chunkSw = Stopwatch()..start();
      try {
        final response = await client
            .post(
              uri,
              headers: const {'Content-Type': 'application/octet-stream'},
              body: payload,
            )
            .timeout(const Duration(seconds: 10));
        chunkSw.stop();

        if (response.statusCode >= 200 && response.statusCode < 400) {
          totalBytes += payload.length;
          final chunkSec = max(chunkSw.elapsedMilliseconds / 1000.0, 0.05);
          final rawInstant = payload.length / chunkSec;
          smoothedBps = smoothedBps == 0
              ? rawInstant
              : (smoothedBps * 0.45) + (rawInstant * 0.55);

          final elapsedSec =
              max(totalSw.elapsedMilliseconds / 1000.0, 0.1);
          final avgBps = totalBytes / elapsedSec;
          final progress =
              (totalSw.elapsedMilliseconds / duration.inMilliseconds)
                  .clamp(0.0, 1.0);

          yield _PhaseSample(
            instantBytesPerSec: smoothedBps,
            averageBytesPerSec: avgBps,
            totalBytes: totalBytes,
            phaseProgress: progress,
          );
        }
      } catch (_) {
        chunkSw.stop();
        // If we already collected valid upload samples, stop cleanly; otherwise rethrow.
        if (totalBytes > 0) break;
        rethrow;
      }
    }

    totalSw.stop();
    if (totalBytes > 0 && !_isCancelled) {
      final elapsedSec = max(totalSw.elapsedMilliseconds / 1000.0, 0.1);
      final avgBps = totalBytes / elapsedSec;
      yield _PhaseSample(
        instantBytesPerSec: smoothedBps > 0 ? smoothedBps : avgBps,
        averageBytesPerSec: avgBps,
        totalBytes: totalBytes,
        phaseProgress: 1.0,
      );
    }
  }

  Uint8List _buildPayload(int sizeBytes) {
    final data = Uint8List(sizeBytes);
    final rng = Random(42);
    for (int i = 0; i < sizeBytes; i += 64) {
      data[i] = rng.nextInt(256);
    }
    return data;
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('TimeoutException')) {
      return 'Server timed out. Please check your connection and try again.';
    }
    if (text.contains('ClientException') || text.contains('SocketException')) {
      return 'Network unavailable or blocked by browser CORS/firewall.';
    }
    return text.replaceFirst('Exception: ', '');
  }
}

class _PhaseSample {
  const _PhaseSample({
    required this.instantBytesPerSec,
    required this.averageBytesPerSec,
    required this.totalBytes,
    required this.phaseProgress,
  });

  final double instantBytesPerSec;
  final double averageBytesPerSec;
  final int totalBytes;
  final double phaseProgress;
}
