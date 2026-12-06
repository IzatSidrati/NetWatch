# NetWatch: Live Speed & Data

Multi-platform Flutter application (**Android, iOS, and Web**) built with Clean Architecture and Riverpod (`com.netwatch.speedmonitor`).

## Features

- **Adaptive Material 3 UI**: Automatic Dark/Light mode, mobile-first portrait layout on Android & iOS, and centered `max-width: 600px` dashboard on desktop Web.
- **Tab 1 — Dashboard**: Animated radial speed gauge, real-time `fl_chart` throughput graph, 1-tap **Quick Speed Test** (Ping/Jitter, Download, Upload), and Mobile Data vs Wi-Fi summary card.
- **Tab 2 — Data & Apps**:
  - **Android**: 7-day Mobile vs Wi-Fi bar chart + top data-consuming installed apps via native `NetworkStatsManager`.
  - **iOS & Web**: Manual/session data usage tracker, Daily/Monthly Data Cap Alert, and local Speed Test History.
- **Tab 3 — Settings & Pro**: Speed unit switcher (`KB/s & MB/s` vs `Kbps & Mbps`), Android live Status Bar indicator toggle, Data Cap Alert configuration, and **NetWatch Pro** upgrade screen with custom telemetry themes.
- **Pure Dart `SpeedTestEngine`**: Streaming HTTP client (`package:http`) measuring Ping/Jitter, 8–10s Download, and Upload throughput across Android, iOS, and Web, persisted via `shared_preferences`.
- **Android Native Bridge (`com.netwatch.speedmonitor/traffic`)**: Kotlin `NetSpeedService` Foreground Service rendering live speed numbers directly in the Android Status Bar (`IconCompat.createWithBitmap`) every 1 second via `TrafficStats`, plus `DataUsageHelper` for `NetworkStatsManager`.

## Getting Started

```bash
# If bootstrapping platform runners for the first time (optional, keeps custom files intact):
flutter create --org com.netwatch --project-name netwatch_speedmonitor --platforms=android,ios,web .

# Install dependencies
flutter pub get

# Run tests
flutter test

# Run on Android, iOS, or Web
flutter run -d chrome
flutter run -d android
flutter run -d ios
```
