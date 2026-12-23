import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

class StoredLyrics {
  const StoredLyrics({
    required this.trackId,
    required this.content,
    required this.isSynced,
    required this.offsetMs,
    this.sourcePath,
  });

  final String trackId;
  final String content;
  final bool isSynced;
  final int offsetMs;
  final String? sourcePath;

  Map<String, Object?> toMap() {
    return {
      'track_id': trackId,
      'content': content,
      'is_synced': isSynced ? 1 : 0,
      'offset_ms': offsetMs,
      'source_path': sourcePath,
    };
  }

  factory StoredLyrics.fromMap(Map<String, Object?> map) {
    return StoredLyrics(
      trackId: map['track_id']! as String,
      content: map['content']! as String,
      isSynced: ((map['is_synced'] as int?) ?? 0) == 1,
      offsetMs: (map['offset_ms'] as int?) ?? 0,
      sourcePath: map['source_path'] as String?,
    );
  }
}

class LyricsRepository {
  LyricsRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<Database> get _db => _appDatabase.database;

  Future<StoredLyrics?> getLyrics(String trackId) async {
    final db = await _db;
    final rows = await db.query(
      'lyrics',
      where: 'track_id = ?',
      whereArgs: [trackId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return StoredLyrics.fromMap(rows.first);
  }

  Future<void> saveLyrics(StoredLyrics lyrics) async {
    final db = await _db;
    await db.insert(
      'lyrics',
      lyrics.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateOffset(String trackId, int offsetMs) async {
    final db = await _db;
    await db.update(
      'lyrics',
      {'offset_ms': offsetMs},
      where: 'track_id = ?',
      whereArgs: [trackId],
    );
  }

  Future<void> deleteLyrics(String trackId) async {
    final db = await _db;
    await db.delete('lyrics', where: 'track_id = ?', whereArgs: [trackId]);
  }
}
