import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/track_artwork.dart';
import '../../shared/widgets/track_tile.dart';
import '../library/library_controller.dart';
import '../player/player_controller.dart';
import '../playlists/add_to_playlist_sheet.dart';
import '../playlists/playlist_controller.dart';
import '../playlists/playlist_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    required this.onFeedback,
  });

  final void Function(String message, {bool isError}) onFeedback;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  int _selectedFilter = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final libraryState = ref.watch(libraryControllerProvider);
    final library = ref.read(libraryControllerProvider.notifier);
    final playlists = ref.watch(playlistControllerProvider);
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);

    final filters = [
      l10n.tr('search_filter_all'),
      l10n.tr('search_filter_songs'),
      l10n.tr('search_filter_artists'),
      l10n.tr('search_filter_albums'),
      l10n.tr('search_filter_playlists'),
    ];

    final query = _controller.text.trim().toLowerCase();
    final baseTracks = libraryState.sortedTracks;
    final matchingPlaylists = query.isEmpty
        ? playlists
        : playlists
            .where((pl) => pl.name.toLowerCase().contains(query))
            .toList();

    final List<Track> matches = _selectedFilter == 4
        ? const <Track>[]
        : (query.isEmpty
            ? baseTracks
            : baseTracks.where((track) {
                final title = track.title.toLowerCase();
                final artist = track.artist.toLowerCase();
                final album = track.album.toLowerCase();
                switch (_selectedFilter) {
                  case 1:
                    return title.contains(query);
                  case 2:
                    return artist.contains(query);
                  case 3:
                    return album.contains(query);
                  case 0:
                  default:
                    return title.contains(query) ||
                        artist.contains(query) ||
                        album.contains(query);
                }
              }).toList());

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 170),
      children: [
        Text(
          l10n.tr('nav_search'),
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: l10n.tr('search_hint'),
            prefixIcon:
                Icon(Icons.search_rounded, color: colors.secondaryAccent),
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = index == _selectedFilter;
              return ChoiceChip(
                label: Text(filters[index]),
                selected: selected,
                onSelected: (_) => setState(() => _selectedFilter = index),
                selectedColor: colors.accent.withAlpha(64),
                backgroundColor: colors.surface,
                side: BorderSide(
                  color: selected
                      ? colors.secondaryAccent.withAlpha(140)
                      : colors.border,
                ),
                labelStyle: TextStyle(
                  color: selected ? colors.textPrimary : colors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                showCheckmark: false,
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        if (_selectedFilter == 4) ...[
          if (matchingPlaylists.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.queue_music_rounded,
                    size: 40,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.tr('playlists_empty_title'),
                    style: textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...matchingPlaylists.map((playlist) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistDetailScreen(
                          playlistId: playlist.id,
                          onFeedback: widget.onFeedback,
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      TrackArtwork(
                        artworkPath: playlist.coverPath,
                        size: 50,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(playlist.name, style: textTheme.titleMedium),
                            Text(
                              l10n
                                  .tr('songs_count')
                                  .replaceAll('{n}', '${playlist.trackCount}'),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              );
            }),
        ] else if (libraryState.tracks.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent.withAlpha(32),
                  ),
                  child: Icon(
                    Icons.travel_explore_rounded,
                    size: 30,
                    color: colors.secondaryAccent,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.tr('search_empty_title'),
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.tr('search_empty_subtitle'),
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else if (matches.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.tr('search_no_results'),
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...matches.asMap().entries.map((entry) {
            final idx = entry.key;
            final track = entry.value;
            return TrackTile(
              track: track,
              isCurrent: playerState.currentTrack?.id == track.id,
              onTap: () => player.playQueue(matches, startIndex: idx),
              onPlayNext: () async {
                await player.playNext(track);
                widget.onFeedback(l10n.tr('msg_playing_next'));
              },
              onAddToQueue: () async {
                await player.addToQueue(track);
                widget.onFeedback(l10n.tr('msg_added_queue'));
              },
              onAddToPlaylist: () => showAddToPlaylistSheet(
                context,
                ref,
                track: track,
                onFeedback: widget.onFeedback,
              ),
              onToggleLike: () async {
                final nextLiked = !track.isLiked;
                await library.toggleLike(track);
                player.syncTrackLiked(track.id, nextLiked);
              },
              onRemove: () => library.removeTrack(track),
            );
          }),
      ],
    );
  }
}
