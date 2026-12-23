import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/models/playlist.dart';
import 'package:open_it/core/models/track.dart';
import 'package:open_it/core/utils/sort_options.dart';

void main() {
  test('Playlist serializes to and from SQLite map', () {
    const playlist = Playlist(
      id: 'pl_1',
      name: 'ညဉ့်အပြာ Favorites',
      description: 'Offline chill mix',
      coverPath: '/docs/cover.jpg',
      createdAt: 1700000000,
      updatedAt: 1700001000,
      trackCount: 7,
    );

    final decoded = Playlist.fromMap(playlist.toMap(), trackCount: 7);
    expect(decoded.id, playlist.id);
    expect(decoded.name, playlist.name);
    expect(decoded.description, playlist.description);
    expect(decoded.coverPath, playlist.coverPath);
    expect(decoded.trackCount, 7);
  });

  test('sortTracks orders by title, duration, and mostPlayed accurately', () {
    const t1 = Track(
      id: '1',
      title: 'Zebra',
      artist: 'Artist B',
      album: 'Album 2',
      filePath: '/a.mp3',
      durationMs: 120000,
      dateAdded: 100,
      playCount: 2,
    );
    const t2 = Track(
      id: '2',
      title: 'Alpha',
      artist: 'Artist A',
      album: 'Album 1',
      filePath: '/b.mp3',
      durationMs: 300000,
      dateAdded: 200,
      playCount: 15,
    );
    const t3 = Track(
      id: '3',
      title: 'Middle',
      artist: 'Artist C',
      album: 'Album 1',
      filePath: '/c.mp3',
      durationMs: 200000,
      dateAdded: 300,
      playCount: 8,
    );

    final byTitle = sortTracks([t1, t2, t3], TrackSortOption.title);
    expect(byTitle.map((t) => t.id).toList(), ['2', '3', '1']);

    final byDuration = sortTracks([t1, t2, t3], TrackSortOption.duration);
    expect(byDuration.map((t) => t.id).toList(), ['2', '3', '1']);

    final byPlayed = sortTracks([t1, t2, t3], TrackSortOption.mostPlayed);
    expect(byPlayed.map((t) => t.id).toList(), ['2', '3', '1']);

    final byDate = sortTracks([t1, t2, t3], TrackSortOption.dateAdded);
    expect(byDate.map((t) => t.id).toList(), ['3', '2', '1']);
  });
}
