import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../l10n/app_localizations.dart';
import 'theme_preset.dart';

class ThemeSettingsState {
  const ThemeSettingsState({
    required this.presetId,
    required this.useCustomAccent,
    required this.customAccent,
    required this.amoledMode,
    required this.gradientIntensity,
  });

  final String presetId;
  final bool useCustomAccent;
  final Color customAccent;
  final bool amoledMode;
  final double gradientIntensity;

  ThemePreset get preset => ThemePreset.byId(presetId);

  Color get activeAccent => useCustomAccent ? customAccent : preset.accent;

  Color get activeBackground =>
      amoledMode ? const Color(0xFF000000) : preset.background;

  Color get activeSurface =>
      amoledMode ? const Color(0xFF0B0E14) : preset.surface;

  Color get activeSurfaceElevated =>
      amoledMode ? const Color(0xFF141A24) : preset.surfaceElevated;

  static const ThemeSettingsState defaults = ThemeSettingsState(
    presetId: ThemePreset.defaultId,
    useCustomAccent: false,
    customAccent: Color(0xFF3B82F6),
    amoledMode: false,
    gradientIntensity: 0.72,
  );

  ThemeSettingsState copyWith({
    String? presetId,
    bool? useCustomAccent,
    Color? customAccent,
    bool? amoledMode,
    double? gradientIntensity,
  }) {
    return ThemeSettingsState(
      presetId: presetId ?? this.presetId,
      useCustomAccent: useCustomAccent ?? this.useCustomAccent,
      customAccent: customAccent ?? this.customAccent,
      amoledMode: amoledMode ?? this.amoledMode,
      gradientIntensity: gradientIntensity ?? this.gradientIntensity,
    );
  }
}

class ThemeController extends StateNotifier<ThemeSettingsState> {
  ThemeController(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;

  static ThemeSettingsState _load(SharedPreferences prefs) {
    final presetId =
        prefs.getString(AppConstants.prefThemePresetId) ?? ThemePreset.defaultId;
    final useCustomAccent =
        prefs.getBool(AppConstants.prefUseCustomAccent) ?? false;
    final accentHex = prefs.getString(AppConstants.prefCustomAccentHex);
    final amoledMode = prefs.getBool(AppConstants.prefAmoledMode) ?? false;
    final intensity =
        prefs.getDouble(AppConstants.prefGradientIntensity) ?? 0.72;

    Color accent = ThemeSettingsState.defaults.customAccent;
    if (accentHex != null && accentHex.isNotEmpty) {
      final parsed = int.tryParse(accentHex, radix: 16);
      if (parsed != null) {
        accent = Color(parsed | 0xFF000000);
      }
    }

    return ThemeSettingsState(
      presetId: presetId,
      useCustomAccent: useCustomAccent,
      customAccent: accent,
      amoledMode: amoledMode,
      gradientIntensity: intensity.clamp(0.0, 1.0),
    );
  }

  Future<void> selectPreset(String presetId) async {
    state = state.copyWith(
      presetId: presetId,
      useCustomAccent: false,
    );
    await _prefs.setString(AppConstants.prefThemePresetId, presetId);
    await _prefs.setBool(AppConstants.prefUseCustomAccent, false);
  }

  Future<void> setCustomAccent(Color color) async {
    final opaque = color.withAlpha(255);
    final argb = (((opaque.a * 255).round() & 0xFF) << 24) |
        (((opaque.r * 255).round() & 0xFF) << 16) |
        (((opaque.g * 255).round() & 0xFF) << 8) |
        ((opaque.b * 255).round() & 0xFF);
    state = state.copyWith(
      useCustomAccent: true,
      customAccent: opaque,
    );
    await _prefs.setBool(AppConstants.prefUseCustomAccent, true);
    await _prefs.setString(
      AppConstants.prefCustomAccentHex,
      argb.toRadixString(16).padLeft(8, '0'),
    );
  }

  Future<void> setAmoledMode(bool enabled) async {
    state = state.copyWith(amoledMode: enabled);
    await _prefs.setBool(AppConstants.prefAmoledMode, enabled);
  }

  Future<void> setGradientIntensity(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    state = state.copyWith(gradientIntensity: clamped);
    await _prefs.setDouble(AppConstants.prefGradientIntensity, clamped);
  }

  Future<void> resetToDefault() async {
    state = ThemeSettingsState.defaults;
    await _prefs.remove(AppConstants.prefThemePresetId);
    await _prefs.remove(AppConstants.prefUseCustomAccent);
    await _prefs.remove(AppConstants.prefCustomAccentHex);
    await _prefs.remove(AppConstants.prefAmoledMode);
    await _prefs.remove(AppConstants.prefGradientIntensity);
  }
}

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemeSettingsState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeController(prefs);
});
