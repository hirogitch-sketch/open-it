class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.filePath,
    required this.durationMs,
    required this.dateAdded,
    this.albumArtist,
    this.sourceType = 'scan',
    this.trackNumber,
    this.year,
    this.mimeType,
    this.artworkPath,
    this.lyricsPath,
    this.isLiked = false,
    this.playCount = 0,
    this.lastPlayedAt,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String? albumArtist;
  final String filePath;
  final String sourceType;
  final int durationMs;
  final int? trackNumber;
  final int? year;
  final String? mimeType;
  final String? artworkPath;
  final String? lyricsPath;
  final bool isLiked;
  final int playCount;
  final int? lastPlayedAt;
  final int dateAdded;

  Duration get duration => Duration(milliseconds: durationMs);

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    String? artworkPath,
    String? lyricsPath,
    bool? isLiked,
    int? playCount,
    int? lastPlayedAt,
  }) {
    return Track(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist,
      filePath: filePath,
      sourceType: sourceType,
      durationMs: durationMs,
      trackNumber: trackNumber,
      year: year,
      mimeType: mimeType,
      artworkPath: artworkPath ?? this.artworkPath,
      lyricsPath: lyricsPath ?? this.lyricsPath,
      isLiked: isLiked ?? this.isLiked,
      playCount: playCount ?? this.playCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      dateAdded: dateAdded,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'album_artist': albumArtist,
      'file_path': filePath,
      'source_type': sourceType,
      'duration_ms': durationMs,
      'track_number': trackNumber,
      'year': year,
      'mime_type': mimeType,
      'artwork_path': artworkPath,
      'lyrics_path': lyricsPath,
      'is_liked': isLiked ? 1 : 0,
      'play_count': playCount,
      'last_played_at': lastPlayedAt,
      'date_added': dateAdded,
    };
  }

  factory Track.fromMap(Map<String, Object?> map) {
    return Track(
      id: map['id']! as String,
      title: map['title']! as String,
      artist: map['artist']! as String,
      album: map['album']! as String,
      albumArtist: map['album_artist'] as String?,
      filePath: map['file_path']! as String,
      sourceType: (map['source_type'] as String?) ?? 'scan',
      durationMs: (map['duration_ms'] as int?) ?? 0,
      trackNumber: map['track_number'] as int?,
      year: map['year'] as int?,
      mimeType: map['mime_type'] as String?,
      artworkPath: map['artwork_path'] as String?,
      lyricsPath: map['lyrics_path'] as String?,
      isLiked: ((map['is_liked'] as int?) ?? 0) == 1,
      playCount: (map['play_count'] as int?) ?? 0,
      lastPlayedAt: map['last_played_at'] as int?,
      dateAdded: (map['date_added'] as int?) ?? 0,
    );
  }
}
