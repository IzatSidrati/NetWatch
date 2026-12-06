import 'package:flutter/material.dart';

/// Custom accent theme palettes for NetWatch: Live Speed & Data.
/// Default free palette (`netwatch_pulse`) matches the NetWatch logo
/// (Deep Slate Navy + Electric Cyan pulse + Amber-Orange ribbon).
class ProThemePalette {
  const ProThemePalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.seedColor,
    required this.downloadAccent,
    required this.uploadAccent,
    this.isProOnly = false,
  });

  final String id;
  final String name;
  final String subtitle;
  final Color seedColor;
  final Color downloadAccent;
  final Color uploadAccent;
  final bool isProOnly;

  static const List<ProThemePalette> all = [
    ProThemePalette(
      id: 'netwatch_pulse',
      name: 'NetWatch Pulse',
      subtitle: 'Signature Cyan pulse & Amber-Orange',
      seedColor: Color(0xFF06B6D4),
      downloadAccent: Color(0xFF00E5FF),
      uploadAccent: Color(0xFFFF8C1A),
      isProOnly: false,
    ),
    ProThemePalette(
      id: 'emerald',
      name: 'Emerald Telemetry',
      subtitle: 'Crisp neon green & ocean blue',
      seedColor: Color(0xFF00B894),
      downloadAccent: Color(0xFF00D2A0),
      uploadAccent: Color(0xFF3B82F6),
      isProOnly: true,
    ),
    ProThemePalette(
      id: 'cyber_violet',
      name: 'Cyber Violet',
      subtitle: 'High-contrast neon indigo',
      seedColor: Color(0xFF7C3AED),
      downloadAccent: Color(0xFFA78BFA),
      uploadAccent: Color(0xFFEC4899),
      isProOnly: true,
    ),
    ProThemePalette(
      id: 'sunset_amber',
      name: 'Sunset Amber',
      subtitle: 'Warm gold & coral telemetry',
      seedColor: Color(0xFFD97706),
      downloadAccent: Color(0xFFFBBF24),
      uploadAccent: Color(0xFFF97316),
      isProOnly: true,
    ),
  ];

  static ProThemePalette byId(String id) {
    return all.firstWhere(
      (p) => p.id == id,
      orElse: () => all.first,
    );
  }
}
