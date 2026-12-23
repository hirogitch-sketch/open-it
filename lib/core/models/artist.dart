class Artist {
  const Artist({
    required this.id,
    required this.name,
    this.artworkPath,
    this.trackCount = 0,
  });

  final String id;
  final String name;
  final String? artworkPath;
  final int trackCount;
}
