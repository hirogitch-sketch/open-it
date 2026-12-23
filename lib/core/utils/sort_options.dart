import '../models/track.dart';

enum TrackSortOption {
  dateAdded('date_added', 'sort_date_added'),
  title('title', 'sort_title'),
  artist('artist', 'sort_artist'),
  album('album', 'sort_album'),
  duration('duration', 'sort_duration'),
  mostPlayed('most_played', 'sort_most_played');

  const TrackSortOption(this.id, this.labelKey);

  final String id;
  final String labelKey;

  static TrackSortOption fromId(String? id) {
    return TrackSortOption.values.firstWhere(
      (opt) => opt.id == id,
      orElse: () => TrackSortOption.dateAdded,
    );
  }
}

List<Track> sortTracks(List<Track> tracks, TrackSortOption option) {
  final copy = List<Track>.from(tracks);
  switch (option) {
    case TrackSortOption.title:
      copy.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      break;
    case TrackSortOption.artist:
      copy.sort((a, b) {
        final cmp = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
        return cmp != 0
            ? cmp
            : a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
      break;
    case TrackSortOption.album:
      copy.sort((a, b) {
        final cmp = a.album.toLowerCase().compareTo(b.album.toLowerCase());
        return cmp != 0
            ? cmp
            : (a.trackNumber ?? 9999).compareTo(b.trackNumber ?? 9999);
      });
      break;
    case TrackSortOption.duration:
      copy.sort((a, b) => b.durationMs.compareTo(a.durationMs));
      break;
    case TrackSortOption.mostPlayed:
      copy.sort((a, b) {
        final cmp = b.playCount.compareTo(a.playCount);
        return cmp != 0 ? cmp : b.dateAdded.compareTo(a.dateAdded);
      });
      break;
    case TrackSortOption.dateAdded:
      copy.sort((a, b) {
        final cmp = b.dateAdded.compareTo(a.dateAdded);
        return cmp != 0
            ? cmp
            : a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
      break;
  }
  return copy;
}
