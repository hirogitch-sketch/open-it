import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_it/core/theme/theme_controller.dart';
import 'package:open_it/core/theme/theme_preset.dart';

void main() {
  test('ThemeController defaults to Midnight Blue and persists custom accent',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = ThemeController(prefs);

    expect(controller.state.presetId, ThemePreset.defaultId);
    expect(controller.state.amoledMode, isFalse);

    const customColor = Color(0xFF06B6D4);
    await controller.setCustomAccent(customColor);
    await controller.setAmoledMode(true);
    await controller.setGradientIntensity(0.4);

    final reloaded = ThemeController(prefs);
    expect(reloaded.state.useCustomAccent, isTrue);
    expect(reloaded.state.customAccent.value, customColor.value);
    expect(reloaded.state.amoledMode, isTrue);
    expect(reloaded.state.activeBackground, const Color(0xFF000000));
    expect(reloaded.state.gradientIntensity, closeTo(0.4, 0.001));

    await reloaded.resetToDefault();
    expect(reloaded.state.presetId, ThemePreset.defaultId);
    expect(reloaded.state.useCustomAccent, isFalse);
    expect(reloaded.state.amoledMode, isFalse);
  });
}
