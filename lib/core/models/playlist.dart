class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.coverPath,
    this.trackCount = 0,
  });

  final String id;
  final String name;
  final String? description;
  final String? coverPath;
  final int createdAt;
  final int updatedAt;
  final int trackCount;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'cover_path': coverPath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Playlist.fromMap(Map<String, Object?> map, {int trackCount = 0}) {
    return Playlist(
      id: map['id']! as String,
      name: map['name']! as String,
      description: map['description'] as String?,
      coverPath: map['cover_path'] as String?,
      createdAt: (map['created_at'] as int?) ?? 0,
      updatedAt: (map['updated_at'] as int?) ?? 0,
      trackCount: trackCount,
    );
  }
}
