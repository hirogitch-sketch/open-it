class DbSchema {
  DbSchema._();

  static const String createTracksTable = '''
    CREATE TABLE IF NOT EXISTS tracks (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      artist TEXT NOT NULL,
      album TEXT NOT NULL,
      album_artist TEXT,
      file_path TEXT NOT NULL UNIQUE,
      source_type TEXT NOT NULL DEFAULT 'scan',
      duration_ms INTEGER NOT NULL DEFAULT 0,
      track_number INTEGER,
      year INTEGER,
      mime_type TEXT,
      artwork_path TEXT,
      lyrics_path TEXT,
      is_liked INTEGER NOT NULL DEFAULT 0,
      play_count INTEGER NOT NULL DEFAULT 0,
      last_played_at INTEGER,
      date_added INTEGER NOT NULL
    );
  ''';

  static const String createAlbumsTable = '''
    CREATE TABLE IF NOT EXISTS albums (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      artist TEXT,
      artwork_path TEXT,
      year INTEGER,
      track_count INTEGER NOT NULL DEFAULT 0
    );
  ''';

  static const String createArtistsTable = '''
    CREATE TABLE IF NOT EXISTS artists (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
      artwork_path TEXT,
      track_count INTEGER NOT NULL DEFAULT 0
    );
  ''';

  static const String createPlaylistsTable = '''
    CREATE TABLE IF NOT EXISTS playlists (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      cover_path TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
  ''';

  static const String createPlaylistTracksTable = '''
    CREATE TABLE IF NOT EXISTS playlist_tracks (
      playlist_id TEXT NOT NULL,
      track_id TEXT NOT NULL,
      position INTEGER NOT NULL,
      added_at INTEGER NOT NULL,
      PRIMARY KEY (playlist_id, track_id),
      FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
      FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
    );
  ''';

  static const String createPlayHistoryTable = '''
    CREATE TABLE IF NOT EXISTS play_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      track_id TEXT NOT NULL,
      played_at INTEGER NOT NULL,
      FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
    );
  ''';

  static const String createLyricsTable = '''
    CREATE TABLE IF NOT EXISTS lyrics (
      track_id TEXT PRIMARY KEY,
      content TEXT NOT NULL,
      is_synced INTEGER NOT NULL DEFAULT 0,
      offset_ms INTEGER NOT NULL DEFAULT 0,
      source_path TEXT,
      FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
    );
  ''';

  static const String createSettingsTable = '''
    CREATE TABLE IF NOT EXISTS settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
  ''';

  static const String createIndexes = '''
    CREATE INDEX IF NOT EXISTS idx_tracks_title ON tracks(title);
    CREATE INDEX IF NOT EXISTS idx_tracks_artist ON tracks(artist);
    CREATE INDEX IF NOT EXISTS idx_tracks_album ON tracks(album);
    CREATE INDEX IF NOT EXISTS idx_tracks_liked ON tracks(is_liked);
    CREATE INDEX IF NOT EXISTS idx_play_history_played_at ON play_history(played_at DESC);
  ''';

  static const List<String> allStatements = [
    createTracksTable,
    createAlbumsTable,
    createArtistsTable,
    createPlaylistsTable,
    createPlaylistTracksTable,
    createPlayHistoryTable,
    createLyricsTable,
    createSettingsTable,
  ];
}
