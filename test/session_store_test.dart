import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_it/core/services/playback_session_store.dart';

void main() {
  test('PlaybackSessionStore saves, restores, and clears playback state',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = PlaybackSessionStore(prefs);

    expect(store.isResumeEnabled, isTrue);
    expect(store.load(), isNull);

    await store.save(
      const PlaybackSessionSnapshot(
        queueIds: ['trk_1', 'trk_2', 'trk_3'],
        currentIndex: 1,
        positionMs: 42500,
        shuffleEnabled: true,
        repeatModeIndex: 2,
      ),
    );

    final loaded = store.load();
    expect(loaded, isNotNull);
    expect(loaded!.queueIds, ['trk_1', 'trk_2', 'trk_3']);
    expect(loaded.currentIndex, 1);
    expect(loaded.positionMs, 42500);
    expect(loaded.shuffleEnabled, isTrue);
    expect(loaded.repeatModeIndex, 2);

    await store.setResumeEnabled(false);
    expect(store.isResumeEnabled, isFalse);
    expect(store.load(), isNull);
  });
}
