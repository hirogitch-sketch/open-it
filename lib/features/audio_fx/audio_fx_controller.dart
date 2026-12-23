import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/models/eq_preset.dart';
import '../player/open_it_audio_handler.dart';
import '../player/player_controller.dart';

class AudioFxState {
  const AudioFxState({
    required this.eqEnabled,
    required this.presetId,
    required this.crossfadeSeconds,
    required this.playbackSpeed,
    this.customGainsDb = const [],
  });

  final bool eqEnabled;
  final String presetId;
  final int crossfadeSeconds;
  final double playbackSpeed;
  final List<double> customGainsDb;

  static const AudioFxState defaults = AudioFxState(
    eqEnabled: false,
    presetId: 'flat',
    crossfadeSeconds: 0,
    playbackSpeed: 1.0,
  );

  AudioFxState copyWith({
    bool? eqEnabled,
    String? presetId,
    int? crossfadeSeconds,
    double? playbackSpeed,
    List<double>? customGainsDb,
  }) {
    return AudioFxState(
      eqEnabled: eqEnabled ?? this.eqEnabled,
      presetId: presetId ?? this.presetId,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      customGainsDb: customGainsDb ?? this.customGainsDb,
    );
  }
}

class AudioFxController extends StateNotifier<AudioFxState> {
  AudioFxController({
    required SharedPreferences prefs,
    required OpenItAudioHandler handler,
  })  : _prefs = prefs,
        _handler = handler,
        super(_load(prefs)) {
    _applyInitialSettings();
    _bindFadeTransitions();
  }

  final SharedPreferences _prefs;
  final OpenItAudioHandler _handler;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<int?>? _indexSub;
  bool _fadingIn = false;

  static AudioFxState _load(SharedPreferences prefs) {
    final enabled = prefs.getBool(AppConstants.prefEqEnabled) ?? false;
    final presetId = prefs.getString(AppConstants.prefEqPresetId) ?? 'flat';
    final crossfade =
        (prefs.getInt(AppConstants.prefCrossfadeSeconds) ?? 0).clamp(0, 12);
    final speed =
        (prefs.getDouble(AppConstants.prefPlaybackSpeed) ?? 1.0).clamp(0.5, 2.0);
    final rawCustom = prefs.getString(AppConstants.prefEqCustomGains);
    var customGains = <double>[];
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        customGains = decoded.map((e) => (e as num).toDouble()).toList();
      } catch (_) {
        customGains = [];
      }
    }

    return AudioFxState(
      eqEnabled: enabled,
      presetId: presetId,
      crossfadeSeconds: crossfade,
      playbackSpeed: speed,
      customGainsDb: customGains,
    );
  }

  Future<void> _applyInitialSettings() async {
    try {
      await _handler.player.setSpeed(state.playbackSpeed);
      if (Platform.isAndroid) {
        await _handler.equalizer.setEnabled(state.eqEnabled);
        await _applyPresetToDevice(state.presetId);
      }
    } catch (_) {
      // Gracefully skip on unsupported platforms/emulators
    }
  }

  void _bindFadeTransitions() {
    _positionSub = _handler.player.positionStream.listen((pos) {
      final fadeSec = state.crossfadeSeconds;
      if (fadeSec <= 0 || !_handler.player.playing || _fadingIn) return;
      final duration = _handler.player.duration;
      if (duration == null || duration.inSeconds <= fadeSec * 2) return;
      final remainingMs = duration.inMilliseconds - pos.inMilliseconds;
      final fadeMs = fadeSec * 1000;
      if (remainingMs > 0 && remainingMs <= fadeMs) {
        final vol = (remainingMs / fadeMs).clamp(0.15, 1.0);
        _handler.player.setVolume(vol);
      }
    });

    _indexSub = _handler.player.currentIndexStream.listen((_) async {
      final fadeSec = state.crossfadeSeconds;
      if (fadeSec <= 0 || !_handler.player.playing) {
        _handler.player.setVolume(1.0);
        return;
      }
      _fadingIn = true;
      const steps = 10;
      final stepMs = ((fadeSec * 500) / steps).round().clamp(40, 400);
      for (var i = 1; i <= steps; i++) {
        if (!_handler.player.playing) break;
        await _handler.player.setVolume(i / steps);
        await Future<void>.delayed(Duration(milliseconds: stepMs));
      }
      await _handler.player.setVolume(1.0);
      _fadingIn = false;
    });
  }

  Future<void> setEqEnabled(bool enabled) async {
    state = state.copyWith(eqEnabled: enabled);
    await _prefs.setBool(AppConstants.prefEqEnabled, enabled);
    if (Platform.isAndroid) {
      try {
        await _handler.equalizer.setEnabled(enabled);
      } catch (_) {}
    }
  }

  Future<void> selectPreset(String presetId) async {
    state = state.copyWith(presetId: presetId);
    await _prefs.setString(AppConstants.prefEqPresetId, presetId);
    if (Platform.isAndroid) {
      await _applyPresetToDevice(presetId);
    }
  }

  Future<void> _applyPresetToDevice(String presetId) async {
    try {
      final params = await _handler.equalizer.parameters;
      final gains = presetId == EqPreset.customId &&
              state.customGainsDb.length == params.bands.length
          ? state.customGainsDb
          : EqPreset.byId(presetId).gainsForDevice(
              bandCount: params.bands.length,
              minDb: params.minDecibels,
              maxDb: params.maxDecibels,
            );

      for (var i = 0; i < params.bands.length && i < gains.length; i++) {
        await params.bands[i].setGain(gains[i]);
      }
    } catch (_) {}
  }

  Future<void> setBandGain(int bandIndex, double gainDb) async {
    if (!Platform.isAndroid) return;
    try {
      final params = await _handler.equalizer.parameters;
      if (bandIndex < 0 || bandIndex >= params.bands.length) return;
      final clamped = gainDb.clamp(params.minDecibels, params.maxDecibels);
      await params.bands[bandIndex].setGain(clamped);

      final gains = params.bands.map((b) => b.gain).toList();
      gains[bandIndex] = clamped;
      state = state.copyWith(
        presetId: EqPreset.customId,
        customGainsDb: gains,
      );
      await _prefs.setString(AppConstants.prefEqPresetId, EqPreset.customId);
      await _prefs.setString(AppConstants.prefEqCustomGains, jsonEncode(gains));
    } catch (_) {}
  }

  Future<void> setCrossfadeSeconds(int seconds) async {
    final clamped = seconds.clamp(0, 12);
    state = state.copyWith(crossfadeSeconds: clamped);
    await _prefs.setInt(AppConstants.prefCrossfadeSeconds, clamped);
    if (clamped == 0) {
      await _handler.player.setVolume(1.0);
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.0);
    state = state.copyWith(playbackSpeed: clamped);
    await _prefs.setDouble(AppConstants.prefPlaybackSpeed, clamped);
    await _handler.player.setSpeed(clamped);
  }

  Future<void> resetAll() async {
    state = AudioFxState.defaults;
    await _prefs.remove(AppConstants.prefEqEnabled);
    await _prefs.remove(AppConstants.prefEqPresetId);
    await _prefs.remove(AppConstants.prefEqCustomGains);
    await _prefs.remove(AppConstants.prefCrossfadeSeconds);
    await _prefs.remove(AppConstants.prefPlaybackSpeed);
    await _handler.player.setSpeed(1.0);
    await _handler.player.setVolume(1.0);
    if (Platform.isAndroid) {
      try {
        await _handler.equalizer.setEnabled(false);
        await _applyPresetToDevice('flat');
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _indexSub?.cancel();
    super.dispose();
  }
}

final audioFxControllerProvider =
    StateNotifierProvider<AudioFxController, AudioFxState>((ref) {
  return AudioFxController(
    prefs: ref.watch(sharedPreferencesProvider),
    handler: ref.watch(audioHandlerProvider),
  );
});
