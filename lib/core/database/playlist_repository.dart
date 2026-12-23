import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/playlist.dart';
import '../models/track.dart';

class PlaylistRepository {
  PlaylistRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<Database> get _db => _appDatabase.database;

  Future<List<Playlist>> getAllPlaylists() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT p.*, COUNT(pt.track_id) AS track_count
      FROM playlists p
      LEFT JOIN playlist_tracks pt ON pt.playlist_id = p.id
      GROUP BY p.id
      ORDER BY p.updated_at DESC, p.name COLLATE NOCASE ASC
    ''');

    return rows.map((row) {
      final count = (row['track_count'] as int?) ?? 0;
      return Playlist.fromMap(row, trackCount: count);
    }).toList();
  }

  Future<Playlist> createPlaylist({
    required String name,
    String? description,
    String? coverPath,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'pl_$now';
    final playlist = Playlist(
      id: id,
      name: name.trim(),
      description: description?.trim(),
      coverPath: coverPath,
      createdAt: now,
      updatedAt: now,
      trackCount: 0,
    );
    await db.insert('playlists', playlist.toMap());
    return playlist;
  }

  Future<void> updatePlaylist({
    required String id,
    String? name,
    String? description,
    String? coverPath,
    bool clearCover = false,
  }) async {
    final db = await _db;
    final updates = <String, Object?>{
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
    if (name != null) updates['name'] = name.trim();
    if (description != null) updates['description'] = description.trim();
    if (clearCover) {
      updates['cover_path'] = null;
    } else if (coverPath != null) {
      updates['cover_path'] = coverPath;
    }
    await db.update('playlists', updates, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deletePlaylist(String id) async {
    final db = await _db;
    await db.delete('playlists', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Track>> getPlaylistTracks(String playlistId) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT t.*
      FROM playlist_tracks pt
      INNER JOIN tracks t ON t.id = pt.track_id
      WHERE pt.playlist_id = ?
      ORDER BY pt.position ASC, pt.added_at ASC
      ''',
      [playlistId],
    );
    return rows.map(Track.fromMap).toList();
  }

  Future<bool> addTrackToPlaylist(String playlistId, String trackId) async {
    final db = await _db;
    return db.transaction<bool>((txn) async {
      final exists = await txn.query(
        'playlist_tracks',
        columns: ['track_id'],
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
        limit: 1,
      );
      if (exists.isNotEmpty) return false;

      final maxPosRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(position), -1) AS max_pos FROM playlist_tracks WHERE playlist_id = ?',
        [playlistId],
      );
      final nextPos = ((maxPosRows.first['max_pos'] as int?) ?? -1) + 1;
      final now = DateTime.now().millisecondsSinceEpoch;

      await txn.insert('playlist_tracks', {
        'playlist_id': playlistId,
        'track_id': trackId,
        'position': nextPos,
        'added_at': now,
      });
      await txn.update(
        'playlists',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
      return true;
    });
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'playlist_tracks',
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
      );
      final remaining = await txn.query(
        'playlist_tracks',
        columns: ['track_id'],
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC',
      );
      for (var i = 0; i < remaining.length; i++) {
        await txn.update(
          'playlist_tracks',
          {'position': i},
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, remaining[i]['track_id']],
        );
      }
      await txn.update(
        'playlists',
        {'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }

  Future<void> saveTrackOrder(String playlistId, List<String> trackIds) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < trackIds.length; i++) {
        await txn.update(
          'playlist_tracks',
          {'position': i},
          where: 'playlist_id = ? AND track_id = ?',
          whereArgs: [playlistId, trackIds[i]],
        );
      }
      await txn.update(
        'playlists',
        {'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }
}
