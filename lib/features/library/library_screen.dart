import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/sort_options.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/track_artwork.dart';
import '../../shared/widgets/track_tile.dart';
import '../player/player_controller.dart';
import '../playlists/add_to_playlist_sheet.dart';
import '../playlists/playlist_controller.dart';
import '../playlists/playlist_detail_screen.dart';
import 'library_controller.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    super.key,
    required this.onFeedback,
  });

  final void Function(String message, {bool isError}) onFeedback;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  int _selectedTab = 0;

  Future<void> _handleScan(AppLocalizations l10n) async {
    final result =
        await ref.read(libraryControllerProvider.notifier).pickAndScanFolder();
    if (result == null) return;
    widget.onFeedback(
      l10n.tr(result.key).replaceAll('{n}', '${result.count}'),
      isError: result.isError,
    );
  }

  Future<void> _handleImport(AppLocalizations l10n) async {
    final result =
        await ref.read(libraryControllerProvider.notifier).importAudioFiles();
    if (result == null) return;
    widget.onFeedback(
      l10n.tr(result.key).replaceAll('{n}', '${result.count}'),
      isError: result.isError,
    );
  }

  void _openTrackCollection(
    BuildContext context, {
    required String title,
    required List<Track> tracks,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _TrackCollectionScreen(
          title: title,
          tracks: tracks,
          onFeedback: widget.onFeedback,
        ),
      ),
    );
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

    final sortedTracks = libraryState.sortedTracks;

    final tabs = [
      l10n.tr('library_tab_songs'),
      l10n.tr('library_tab_playlists'),
      l10n.tr('library_tab_albums'),
      l10n.tr('library_tab_artists'),
      l10n.tr('library_tab_folders'),
    ];

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 170),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.tr('library_title'),
                style: textTheme.headlineMedium,
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => showCreatePlaylistDialog(context, ref),
              style: IconButton.styleFrom(
                backgroundColor: colors.accent.withAlpha(42),
                foregroundColor: colors.secondaryAccent,
              ),
              tooltip: l10n.tr('library_create_playlist'),
              icon: const Icon(Icons.playlist_add_rounded, size: 22),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              onPressed: libraryState.isScanning ? null : () async {
                final result = await library.scanWatchedAndDefaultFolders();
                if (result == null) return;
                widget.onFeedback(
                  l10n.tr(result.key).replaceAll('{n}', '${result.count}'),
                  isError: result.isError,
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceElevated,
                foregroundColor: colors.secondaryAccent,
              ),
              tooltip: l10n.tr('action_auto_scan'),
              icon: const Icon(Icons.sync_rounded, size: 20),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              onPressed: libraryState.isScanning ? null : () => _handleScan(l10n),
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceElevated,
                foregroundColor: colors.textPrimary,
              ),
              tooltip: l10n.tr('action_scan_folder'),
              icon: const Icon(Icons.create_new_folder_rounded, size: 20),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              onPressed:
                  libraryState.isScanning ? null : () => _handleImport(l10n),
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceElevated,
                foregroundColor: colors.textPrimary,
              ),
              tooltip: l10n.tr('action_import_files'),
              icon: const Icon(Icons.audio_file_outlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = _selectedTab == index;
              return ChoiceChip(
                label: Text(tabs[index]),
                selected: selected,
                onSelected: (_) => setState(() => _selectedTab = index),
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
        const SizedBox(height: 16),

        // Liked Songs pinned card
        GlassCard(
          onTap: () => _openTrackCollection(
            context,
            title: l10n.tr('quick_liked'),
            tracks: libraryState.likedTracks,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.accent, colors.secondaryAccent],
                  ),
                ),
                child: const Icon(Icons.favorite_rounded, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tr('quick_liked'), style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      l10n.tr('songs_count').replaceAll(
                          '{n}', '${libraryState.likedTracks.length}'),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tab 1: Playlists (shown even if library has no songs yet!)
        if (_selectedTab == 1) ...[
          if (playlists.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(26),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.accent.withAlpha(30),
                    ),
                    child: Icon(
                      Icons.queue_music_rounded,
                      color: colors.secondaryAccent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('playlists_empty_title'),
                    style: textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.tr('playlists_empty_subtitle'),
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => showCreatePlaylistDialog(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.tr('library_create_playlist')),
                  ),
                ],
              ),
            )
          else
            ...playlists.map((playlist) {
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
                        size: 52,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              playlist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium,
                            ),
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
            padding: const EdgeInsets.all(26),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent.withAlpha(30),
                  ),
                  child: Icon(
                    Icons.library_music_rounded,
                    color: colors.secondaryAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.tr('empty_songs_title'),
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.tr('empty_songs_subtitle'),
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _handleScan(l10n),
                        icon: const Icon(Icons.folder_open_rounded, size: 18),
                        label: Text(l10n.tr('action_scan_folder')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _handleImport(l10n),
                        icon: const Icon(Icons.audio_file_outlined, size: 18),
                        label: Text(l10n.tr('action_import_files')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else if (_selectedTab == 0) ...[
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => player.playQueue(sortedTracks),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l10n.tr('play_all')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      player.playQueue(sortedTracks, shuffle: true),
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: Text(l10n.tr('shuffle_all')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                l10n
                    .tr('songs_count')
                    .replaceAll('{n}', '${sortedTracks.length}'),
                style: textTheme.bodySmall,
              ),
              const Spacer(),
              PopupMenuButton<TrackSortOption>(
                color: colors.surfaceElevated,
                initialValue: libraryState.sortOption,
                onSelected: library.setSortOption,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sort_rounded,
                        size: 18,
                        color: colors.secondaryAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.tr(libraryState.sortOption.labelKey),
                        style: TextStyle(
                          color: colors.secondaryAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                itemBuilder: (context) => TrackSortOption.values
                    .map(
                      (option) => PopupMenuItem<TrackSortOption>(
                        value: option,
                        child: Row(
                          children: [
                            Expanded(child: Text(l10n.tr(option.labelKey))),
                            if (option == libraryState.sortOption)
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: colors.secondaryAccent,
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...sortedTracks.asMap().entries.map((entry) {
            final idx = entry.key;
            final track = entry.value;
            return TrackTile(
              track: track,
              isCurrent: playerState.currentTrack?.id == track.id,
              onTap: () => player.playQueue(sortedTracks, startIndex: idx),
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
        ] else if (_selectedTab == 2) ...[
          ...libraryState.tracksByAlbum.entries.map((entry) {
            final albumTracks = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => _openTrackCollection(
                  context,
                  title: entry.key,
                  tracks: albumTracks,
                ),
                child: Row(
                  children: [
                    TrackArtwork(
                      artworkPath: albumTracks.first.artworkPath,
                      size: 50,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            l10n
                                .tr('songs_count')
                                .replaceAll('{n}', '${albumTracks.length}'),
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
        ] else if (_selectedTab == 3) ...[
          ...libraryState.tracksByArtist.entries.map((entry) {
            final artistTracks = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => _openTrackCollection(
                  context,
                  title: entry.key,
                  tracks: artistTracks,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: colors.accent.withAlpha(48),
                      child: Icon(
                        Icons.person_rounded,
                        color: colors.secondaryAccent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            l10n
                                .tr('songs_count')
                                .replaceAll('{n}', '${artistTracks.length}'),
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
        ] else ...[
          ...libraryState.tracksByFolder.entries.map((entry) {
            final folderTracks = entry.value;
            final folderName = p.basename(entry.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => _openTrackCollection(
                  context,
                  title: folderName,
                  tracks: folderTracks,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: colors.accent.withAlpha(36),
                      ),
                      child: Icon(
                        Icons.folder_rounded,
                        color: colors.secondaryAccent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            folderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            l10n
                                .tr('songs_count')
                                .replaceAll('{n}', '${folderTracks.length}'),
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
        ],
      ],
    );
  }
}

class _TrackCollectionScreen extends ConsumerWidget {
  const _TrackCollectionScreen({
    required this.title,
    required this.tracks,
    required this.onFeedback,
  });

  final String title;
  final List<Track> tracks;
  final void Function(String message, {bool isError}) onFeedback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final library = ref.read(libraryControllerProvider.notifier);
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (tracks.isNotEmpty)
            IconButton(
              onPressed: () => player.playQueue(tracks, shuffle: true),
              icon: const Icon(Icons.shuffle_rounded),
            ),
        ],
      ),
      body: tracks.isEmpty
          ? Center(
              child: Text(
                l10n.tr('empty_songs_title'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                return TrackTile(
                  track: track,
                  isCurrent: playerState.currentTrack?.id == track.id,
                  onTap: () => player.playQueue(tracks, startIndex: index),
                  onPlayNext: () async {
                    await player.playNext(track);
                    onFeedback(l10n.tr('msg_playing_next'));
                  },
                  onAddToQueue: () async {
                    await player.addToQueue(track);
                    onFeedback(l10n.tr('msg_added_queue'));
                  },
                  onAddToPlaylist: () => showAddToPlaylistSheet(
                    context,
                    ref,
                    track: track,
                    onFeedback: onFeedback,
                  ),
                  onToggleLike: () async {
                    final nextLiked = !track.isLiked;
                    await library.toggleLike(track);
                    player.syncTrackLiked(track.id, nextLiked);
                  },
                  onRemove: () => library.removeTrack(track),
                );
              },
            ),
    );
  }
}
