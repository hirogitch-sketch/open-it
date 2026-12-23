import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/services/backup_service.dart';

void main() {
  test('BackupPayload round-trips JSON cleanly and rejects invalid data', () {
    const payload = BackupPayload(
      schemaVersion: 1,
      exportedAt: '2026-12-23T18:00:00Z',
      settings: {
        'theme_preset_id': 'midnight_blue',
        'amoled_mode': true,
        'crossfade_seconds': 4,
      },
      likedTrackPaths: ['/music/a.mp3', '/music/b.flac'],
      playlists: [
        {
          'name': 'Chill Night',
          'description': 'Offline mix',
          'trackPaths': ['/music/a.mp3'],
        },
      ],
    );

    final encoded = jsonEncode(payload.toJson());
    final decoded = BackupPayload.tryParse(encoded);

    expect(decoded, isNotNull);
    expect(decoded!.schemaVersion, 1);
    expect(decoded.settings['theme_preset_id'], 'midnight_blue');
    expect(decoded.settings['amoled_mode'], isTrue);
    expect(decoded.likedTrackPaths.length, 2);
    expect(decoded.playlists.first['name'], 'Chill Night');

    expect(BackupPayload.tryParse('not json'), isNull);
    expect(BackupPayload.tryParse('{"app":"OTHER_APP"}'), isNull);
  });
}
