import 'package:flutter/material.dart';

class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.labelKey,
    required this.accent,
    required this.secondaryAccent,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
  });

  final String id;
  final String labelKey;
  final Color accent;
  final Color secondaryAccent;
  final Color background;
  final Color surface;
  final Color surfaceElevated;

  static const String defaultId = 'midnight_blue';

  static const List<ThemePreset> all = [
    ThemePreset(
      id: 'midnight_blue',
      labelKey: 'theme_preset_midnight_blue',
      accent: Color(0xFF3B82F6), // Electric Blue
      secondaryAccent: Color(0xFF38BDF8), // Sky Glow
      background: Color(0xFF070C17), // Deep Midnight
      surface: Color(0xFF0E1628), // Card Dark Blue
      surfaceElevated: Color(0xFF15213B),
    ),
    ThemePreset(
      id: 'electric_navy',
      labelKey: 'theme_preset_electric_navy',
      accent: Color(0xFF2563EB), // Cobalt Blue
      secondaryAccent: Color(0xFF60A5FA),
      background: Color(0xFF050914),
      surface: Color(0xFF0B1325),
      surfaceElevated: Color(0xFF13203D),
    ),
    ThemePreset(
      id: 'ocean_cyan',
      labelKey: 'theme_preset_ocean_cyan',
      accent: Color(0xFF06B6D4), // Cyan Wave
      secondaryAccent: Color(0xFF22D3EE),
      background: Color(0xFF040D12),
      surface: Color(0xFF0A1B24),
      surfaceElevated: Color(0xFF112A36),
    ),
    ThemePreset(
      id: 'royal_indigo',
      labelKey: 'theme_preset_royal_indigo',
      accent: Color(0xFF6366F1), // Indigo Glow
      secondaryAccent: Color(0xFF818CF8),
      background: Color(0xFF080917),
      surface: Color(0xFF111329),
      surfaceElevated: Color(0xFF1B1E3D),
    ),
    ThemePreset(
      id: 'slate_graphite',
      labelKey: 'theme_preset_slate_graphite',
      accent: Color(0xFF38BDF8), // Ice Blue
      secondaryAccent: Color(0xFF93C5FD),
      background: Color(0xFF0B0E14),
      surface: Color(0xFF141923),
      surfaceElevated: Color(0xFF1E2533),
    ),
  ];

  static const List<Color> customAccentPalette = [
    Color(0xFF3B82F6), // Electric Blue
    Color(0xFF2563EB), // Cobalt
    Color(0xFF06B6D4), // Cyan
    Color(0xFF0EA5E9), // Sky
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEC4899), // Neon Pink
    Color(0xFFF43F5E), // Rose
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFF14B8A6), // Teal
    Color(0xFFEF4444), // Crimson
  ];

  static ThemePreset byId(String id) {
    return all.firstWhere(
      (preset) => preset.id == id,
      orElse: () => all.first,
    );
  }
}
