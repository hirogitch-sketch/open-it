import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/models/track.dart';
import 'package:open_it/core/utils/formatters.dart';

void main() {
  test('formatDuration formats seconds, minutes, and hours cleanly', () {
    expect(formatDuration(Duration.zero), '0:00');
    expect(formatDuration(const Duration(seconds: 7)), '0:07');
    expect(formatDuration(const Duration(minutes: 3, seconds: 42)), '3:42');
    expect(
      formatDuration(const Duration(hours: 1, minutes: 5, seconds: 9)),
      '1:05:09',
    );
  });

  test('stableTrackId is deterministic and fallbackTitleFromPath cleans name',
      () {
    final id1 = stableTrackId('/storage/emulated/0/Music/Song.mp3');
    final id2 = stableTrackId('/storage/emulated/0/Music/song.mp3');
    expect(id1, equals(id2));
    expect(id1.startsWith('trk_'), isTrue);

    expect(
      fallbackTitleFromPath('/music/my_favorite__track.flac'),
      'my favorite track',
    );
  });

  test('Track serializes to and from SQLite map', () {
    const track = Track(
      id: 'trk_1',
      title: 'ညချမ်းတေး',
      artist: 'OPEN IT Artist',
      album: 'Night Blue',
      filePath: '/music/test.mp3',
      durationMs: 215000,
      dateAdded: 1700000000,
      isLiked: true,
      playCount: 4,
    );

    final decoded = Track.fromMap(track.toMap());
    expect(decoded.id, track.id);
    expect(decoded.title, track.title);
    expect(decoded.isLiked, isTrue);
    expect(decoded.playCount, 4);
    expect(decoded.duration, const Duration(milliseconds: 215000));
  });
}
