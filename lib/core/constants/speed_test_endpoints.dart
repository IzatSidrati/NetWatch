/// Global CDN endpoints used by [SpeedTestEngine].
class SpeedTestEndpoints {
  SpeedTestEndpoints._();

  /// Lightweight endpoint for latency (Ping) and Jitter probes.
  static const List<String> pingUrls = [
    'https://speed.cloudflare.com/__down?bytes=0',
    'https://1.1.1.1/cdn-cgi/trace',
    'https://www.google.com/generate_204',
  ];

  /// Streaming download payload endpoint (Cloudflare Global Edge).
  /// Accepts `bytes` query parameter for chunk size.
  static Uri downloadUri(int bytes, int cacheBuster) => Uri.parse(
        'https://speed.cloudflare.com/__down?bytes=$bytes&cb=$cacheBuster',
      );

  /// Streaming upload endpoint (Cloudflare Global Edge).
  static Uri uploadUri(int cacheBuster) => Uri.parse(
        'https://speed.cloudflare.com/__up?cb=$cacheBuster',
      );

  /// Default server label displayed in UI.
  static const String defaultServerLabel = 'Cloudflare Global Edge CDN';
}
