class EqPreset {
  const EqPreset({
    required this.id,
    required this.labelKey,
    required this.normalizedGains,
  });

  final String id;
  final String labelKey;

  /// Relative gains from -1.0 (minDecibels) to +1.0 (maxDecibels)
  /// across low -> high frequency bands. Resampled cleanly for any band count.
  final List<double> normalizedGains;

  static const String customId = 'custom';

  static const List<EqPreset> builtIn = [
    EqPreset(
      id: 'flat',
      labelKey: 'eq_preset_flat',
      normalizedGains: [0.0, 0.0, 0.0, 0.0, 0.0],
    ),
    EqPreset(
      id: 'bass_boost',
      labelKey: 'eq_preset_bass_boost',
      normalizedGains: [0.75, 0.45, 0.0, 0.1, 0.2],
    ),
    EqPreset(
      id: 'vocal',
      labelKey: 'eq_preset_vocal',
      normalizedGains: [-0.25, 0.1, 0.65, 0.45, -0.1],
    ),
    EqPreset(
      id: 'pop',
      labelKey: 'eq_preset_pop',
      normalizedGains: [0.25, 0.45, 0.1, 0.35, 0.45],
    ),
    EqPreset(
      id: 'rock',
      labelKey: 'eq_preset_rock',
      normalizedGains: [0.55, 0.25, -0.15, 0.3, 0.55],
    ),
    EqPreset(
      id: 'classical',
      labelKey: 'eq_preset_classical',
      normalizedGains: [0.35, 0.2, -0.1, 0.25, 0.45],
    ),
    EqPreset(
      id: 'electronic',
      labelKey: 'eq_preset_electronic',
      normalizedGains: [0.65, 0.3, 0.0, 0.25, 0.6],
    ),
  ];

  static EqPreset byId(String id) {
    return builtIn.firstWhere(
      (preset) => preset.id == id,
      orElse: () => builtIn.first,
    );
  }

  /// Linearly maps preset ratios onto a device's actual band count and dB range.
  List<double> gainsForDevice({
    required int bandCount,
    required double minDb,
    required double maxDb,
  }) {
    if (bandCount <= 0) return const [];
    final halfRange = (maxDb - minDb) / 2.0;
    final center = minDb + halfRange;
    final source = normalizedGains;

    return List<double>.generate(bandCount, (i) {
      final double ratio;
      if (bandCount == 1 || source.length == 1) {
        ratio = source.first;
      } else {
        final pos = i * (source.length - 1) / (bandCount - 1);
        final low = pos.floor();
        final high = pos.ceil();
        final t = pos - low;
        ratio = source[low] * (1.0 - t) + source[high] * t;
      }
      return (center + ratio.clamp(-1.0, 1.0) * halfRange)
          .clamp(minDb, maxDb);
    });
  }
}

String formatFrequencyHz(double hz) {
  if (hz >= 1000) {
    final khz = hz / 1000.0;
    final label = khz == khz.roundToDouble()
        ? khz.toStringAsFixed(0)
        : khz.toStringAsFixed(1);
    return '$label kHz';
  }
  return '${hz.round()} Hz';
}
