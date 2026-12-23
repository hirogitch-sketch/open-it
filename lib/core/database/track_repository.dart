import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/track.dart';

class TrackRepository {
  TrackRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<Database> get _db => _appDatabase.database;

  Future<List<Track>> getAllTracks() async {
    final db = await _db;
    final rows = await db.query(
      'tracks',
      orderBy: 'date_added DESC, title COLLATE NOCASE ASC',
    );
    return rows.map(Track.fromMap).toList();
  }

  Future<List<Track>> getLikedTracks() async {
    final db = await _db;
    final rows = await db.query(
      'tracks',
      where: 'is_liked = 1',
      orderBy: 'title COLLATE NOCASE ASC',
    );
    return rows.map(Track.fromMap).toList();
  }

  Future<List<Track>> getRecentlyPlayed({int limit = 20}) async {
    final db = await _db;
    final rows = await db.query(
      'tracks',
      where: 'last_played_at IS NOT NULL',
      orderBy: 'last_played_at DESC',
      limit: limit,
    );
    return rows.map(Track.fromMap).toList();
  }

  Future<void> upsertTracks(List<Track> tracks) async {
    if (tracks.isEmpty) return;
    final db = await _db;
    await db.transaction((txn) async {
      for (final track in tracks) {
        final existing = await txn.query(
          'tracks',
          columns: ['id', 'is_liked', 'play_count', 'last_played_at', 'date_added'],
          where: 'file_path = ? OR id = ?',
          whereArgs: [track.filePath, track.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert(
            'tracks',
            track.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        } else {
          final prev = existing.first;
          await txn.update(
            'tracks',
            {
              'title': track.title,
              'artist': track.artist,
              'album': track.album,
              'album_artist': track.albumArtist,
              'duration_ms': track.durationMs,
              'track_number': track.trackNumber,
              'year': track.year,
              'mime_type': track.mimeType,
              'artwork_path': track.artworkPath,
              'is_liked': prev['is_liked'],
              'play_count': prev['play_count'],
              'last_played_at': prev['last_played_at'],
              'date_added': prev['date_added'],
            },
            where: 'id = ?',
            whereArgs: [prev['id']],
          );
        }
      }
    });
  }

  Future<void> setLiked(String trackId, bool isLiked) async {
    final db = await _db;
    await db.update(
      'tracks',
      {'is_liked': isLiked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [trackId],
    );
  }

  Future<void> recordPlay(String trackId) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.rawUpdate(
        '''
        UPDATE tracks
        SET play_count = play_count + 1,
            last_played_at = ?
        WHERE id = ?
        ''',
        [now, trackId],
      );
      await txn.insert('play_history', {
        'track_id': trackId,
        'played_at': now,
      });
    });
  }

  Future<void> deleteTrack(String trackId) async {
    final db = await _db;
    await db.delete('tracks', where: 'id = ?', whereArgs: [trackId]);
  }

  Future<int> removeMissingTracks() async {
    final tracks = await getAllTracks();
    var removed = 0;
    for (final track in tracks) {
      final exists = await File(track.filePath).exists();
      if (!exists) {
        await deleteTrack(track.id);
        removed++;
      }
    }
    return removed;
  }
}
