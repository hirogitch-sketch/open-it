class Album {
  const Album({
    required this.id,
    required this.name,
    this.artist,
    this.artworkPath,
    this.year,
    this.trackCount = 0,
  });

  final String id;
  final String name;
  final String? artist;
  final String? artworkPath;
  final int? year;
  final int trackCount;
}
