import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/playlist.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/track_artwork.dart';
import '../library/library_controller.dart';
import '../player/player_controller.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_controller.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.playlistId,
    required this.onFeedback,
  });

  final String playlistId;
  final void Function(String message, {bool isError}) onFeedback;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  List<Track> _tracks = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    final loaded = await ref
        .read(playlistControllerProvider.notifier)
        .getTracks(widget.playlistId);
    if (!mounted) return;
    setState(() {
      _tracks = loaded;
      _loading = false;
    });
  }

  Future<void> _openAddSongsSheet(
    BuildContext context,
    Playlist playlist,
    AppLocalizations l10n,
  ) async {
    final colors = OpenItColors.of(context);
    final libraryTracks = ref.read(libraryControllerProvider).tracks;
    final existingIds = _tracks.map((t) => t.id).toSet();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.textSecondary.withAlpha(110),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Text(
                      l10n.tr('playlist_add_songs'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: Text(l10n.tr('done')),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: libraryTracks.isEmpty
                    ? Center(child: Text(l10n.tr('empty_songs_title')))
                    : ListView.builder(
                        itemCount: libraryTracks.length,
                        itemBuilder: (context, index) {
                          final track = libraryTracks[index];
                          final alreadyAdded = existingIds.contains(track.id);
                          return ListTile(
                            leading: TrackArtwork(
                              artworkPath: track.artworkPath,
                              size: 46,
                              borderRadius: 10,
                            ),
                            title: Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${track.artist} • ${formatDuration(track.duration)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Icon(
                              alreadyAdded
                                  ? Icons.check_circle_rounded
                                  : Icons.add_circle_outline_rounded,
                              color: alreadyAdded
                                  ? colors.secondaryAccent
                                  : colors.textSecondary,
                            ),
                            onTap: alreadyAdded
                                ? null
                                : () async {
                                    await ref
                                        .read(playlistControllerProvider.notifier)
                                        .addTrack(playlist.id, track.id);
                                    existingIds.add(track.id);
                                    await _loadTracks();
                                    if (sheetCtx.mounted) {
                                      Navigator.of(sheetCtx).pop();
                                    }
                                    widget.onFeedback(
                                      l10n
                                          .tr('msg_added_to_playlist')
                                          .replaceAll('{name}', playlist.name),
                                    );
                                  },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final playlists = ref.watch(playlistControllerProvider);
    final playlist = playlists.cast<Playlist?>().firstWhere(
          (p) => p?.id == widget.playlistId,
          orElse: () => null,
        );
    final controller = ref.read(playlistControllerProvider.notifier);
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);

    if (playlist == null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(),
        body: Center(child: Text(l10n.tr('playlists_empty_title'))),
      );
    }

    final coverPath = playlist.coverPath ??
        (_tracks.isNotEmpty ? _tracks.first.artworkPath : null);

    return Scaffold(
      backgroundColor: colors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: colors.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.accent.withAlpha(
                        (colors.gradientIntensity * 140).round(),
                      ),
                      colors.background,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: () =>
                            controller.pickAndSaveCoverImage(playlist.id),
                        child: Stack(
                          children: [
                            TrackArtwork(
                              artworkPath: coverPath,
                              size: 112,
                              borderRadius: 22,
                              showGlow: true,
                            ),
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: colors.background.withAlpha(210),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  size: 15,
                                  color: colors.secondaryAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          playlist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.headlineMedium,
                        ),
                      ),
                      if (playlist.description != null &&
                          playlist.description!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                          child: Text(
                            playlist.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        l10n
                            .tr('songs_count')
                            .replaceAll('{n}', '${_tracks.length}'),
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.secondaryAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              PopupMenuButton<String>(
                color: colors.surfaceElevated,
                onSelected: (value) async {
                  switch (value) {
                    case 'cover':
                      await controller.pickAndSaveCoverImage(playlist.id);
                      break;
                    case 'edit':
                      await showCreatePlaylistDialog(
                        context,
                        ref,
                        initialName: playlist.name,
                        initialDescription: playlist.description,
                        editingId: playlist.id,
                      );
                      break;
                    case 'delete':
                      await controller.deletePlaylist(playlist.id);
                      if (context.mounted) Navigator.of(context).pop();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'cover',
                    child: Text(l10n.tr('playlist_change_cover')),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(l10n.tr('playlist_edit')),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l10n.tr('playlist_delete'),
                      style: const TextStyle(color: Color(0xFFF87171)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _tracks.isEmpty
                          ? null
                          : () => player.playQueue(_tracks),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.tr('play_all')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _tracks.isEmpty
                          ? null
                          : () => player.playQueue(_tracks, shuffle: true),
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                      label: Text(l10n.tr('shuffle_all')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () => _openAddSongsSheet(context, playlist, l10n),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.accent.withAlpha(42),
                      foregroundColor: colors.secondaryAccent,
                    ),
                    tooltip: l10n.tr('playlist_add_songs'),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_tracks.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: GlassCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(
                        Icons.queue_music_rounded,
                        size: 40,
                        color: colors.secondaryAccent,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.tr('empty_songs_title'),
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () =>
                            _openAddSongsSheet(context, playlist, l10n),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.tr('playlist_add_songs')),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 36),
              sliver: SliverReorderableList(
                itemCount: _tracks.length,
                onReorder: (oldIndex, newIndex) async {
                  final before = List<Track>.from(_tracks);
                  var target = newIndex;
                  if (target > oldIndex) target--;
                  if (target == oldIndex) return;
                  setState(() {
                    final moved = _tracks.removeAt(oldIndex);
                    _tracks.insert(target, moved);
                  });
                  await controller.reorderTracks(
                    playlist.id,
                    before,
                    oldIndex,
                    newIndex,
                  );
                },
                itemBuilder: (context, index) {
                  final track = _tracks[index];
                  final isCurrent = playerState.currentTrack?.id == track.id;
                  return Material(
                    key: ValueKey('${track.id}_$index'),
                    color: Colors.transparent,
                    child: ListTile(
                      leading: TrackArtwork(
                        artworkPath: track.artworkPath,
                        size: 48,
                        borderRadius: 12,
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent
                              ? colors.secondaryAccent
                              : colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${track.artist} • ${formatDuration(track.duration)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      onTap: () => player.playQueue(_tracks, startIndex: index),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                              size: 20,
                            ),
                            color: colors.textSecondary,
                            onPressed: () async {
                              await controller.removeTrack(
                                playlist.id,
                                track.id,
                              );
                              await _loadTracks();
                            },
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            child: Icon(
                              Icons.drag_handle_rounded,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
