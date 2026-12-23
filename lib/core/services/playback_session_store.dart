import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

class PlaybackSessionSnapshot {
  const PlaybackSessionSnapshot({
    required this.queueIds,
    required this.currentIndex,
    required this.positionMs,
    required this.shuffleEnabled,
    required this.repeatModeIndex,
  });

  final List<String> queueIds;
  final int currentIndex;
  final int positionMs;
  final bool shuffleEnabled;
  final int repeatModeIndex;
}

class PlaybackSessionStore {
  PlaybackSessionStore(this._prefs);

  final SharedPreferences _prefs;

  bool get isResumeEnabled =>
      _prefs.getBool(AppConstants.prefResumeLastSession) ?? true;

  Future<void> setResumeEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.prefResumeLastSession, enabled);
    if (!enabled) {
      await clear();
    }
  }

  Future<void> save(PlaybackSessionSnapshot snapshot) async {
    if (!isResumeEnabled || snapshot.queueIds.isEmpty) return;
    await _prefs.setStringList(
      AppConstants.prefSessionQueueIds,
      snapshot.queueIds,
    );
    await _prefs.setInt(
      AppConstants.prefSessionTrackIndex,
      snapshot.currentIndex,
    );
    await _prefs.setInt(
      AppConstants.prefSessionPositionMs,
      snapshot.positionMs,
    );
    await _prefs.setBool(
      AppConstants.prefSessionShuffle,
      snapshot.shuffleEnabled,
    );
    await _prefs.setInt(
      AppConstants.prefSessionRepeat,
      snapshot.repeatModeIndex,
    );
  }

  PlaybackSessionSnapshot? load() {
    if (!isResumeEnabled) return null;
    final ids = _prefs.getStringList(AppConstants.prefSessionQueueIds);
    if (ids == null || ids.isEmpty) return null;
    final idx =
        (_prefs.getInt(AppConstants.prefSessionTrackIndex) ?? 0).clamp(
      0,
      ids.length - 1,
    );
    final pos = (_prefs.getInt(AppConstants.prefSessionPositionMs) ?? 0)
        .clamp(0, 86400000);
    final shuffle = _prefs.getBool(AppConstants.prefSessionShuffle) ?? false;
    final repeat =
        (_prefs.getInt(AppConstants.prefSessionRepeat) ?? 0).clamp(0, 2);
    return PlaybackSessionSnapshot(
      queueIds: ids,
      currentIndex: idx,
      positionMs: pos,
      shuffleEnabled: shuffle,
      repeatModeIndex: repeat,
    );
  }

  Future<void> clear() async {
    await _prefs.remove(AppConstants.prefSessionQueueIds);
    await _prefs.remove(AppConstants.prefSessionTrackIndex);
    await _prefs.remove(AppConstants.prefSessionPositionMs);
    await _prefs.remove(AppConstants.prefSessionShuffle);
    await _prefs.remove(AppConstants.prefSessionRepeat);
  }
}
