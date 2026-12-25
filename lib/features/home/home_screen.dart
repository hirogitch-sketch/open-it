import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/track_artwork.dart';
import '../../shared/widgets/track_tile.dart';
import '../library/library_controller.dart';
import '../lyrics/lyrics_screen.dart';
import '../player/player_controller.dart';
import '../playlists/add_to_playlist_sheet.dart';
import '../playlists/playlist_controller.dart';
import '../playlists/playlist_detail_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenThemeStudio,
    required this.onOpenSettings,
    required this.onNavigateToLibrary,
    required this.onFeedback,
  });

  final VoidCallback onOpenThemeStudio;
  final VoidCallback onOpenSettings;
  final VoidCallback onNavigateToLibrary;
  final void Function(String message, {bool isError}) onFeedback;

  String _greetingKey() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'greeting_morning';
    if (hour < 18) return 'greeting_afternoon';
    return 'greeting_evening';
  }

  Future<void> _handleScan(
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await ref
        .read(libraryControllerProvider.notifier)
        .scanWatchedAndDefaultFolders();
    if (result == null) return;
    final text = l10n.tr(result.key).replaceAll('{n}', '${result.count}');
    onFeedback(text, isError: result.isError);
  }

  Future<void> _handleImport(
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result =
        await ref.read(libraryControllerProvider.notifier).importAudioFiles();
    if (result == null) return;
    final text = l10n.tr(result.key).replaceAll('{n}', '${result.count}');
    onFeedback(text, isError: result.isError);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final libraryState = ref.watch(libraryControllerProvider);
    final library = ref.read(libraryControllerProvider.notifier);
    final playlists = ref.watch(playlistControllerProvider);
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);

    final recent = libraryState.recentlyPlayed;
    final mostPlayed = libraryState.mostPlayed;
    final recentAdded = libraryState.tracks.take(8).toList();

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 170),
      children: [
        // Top header
        Row(
          children: [
            const BrandLogo(size: 32),
            const Spacer(),
            IconButton.filledTonal(
              onPressed: onOpenThemeStudio,
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceElevated.withAlpha(210),
                foregroundColor: colors.secondaryAccent,
              ),
              tooltip: l10n.tr('theme_title'),
              icon: const Icon(Icons.palette_outlined, size: 20),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: onOpenSettings,
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceElevated.withAlpha(210),
                foregroundColor: colors.textPrimary,
              ),
              tooltip: l10n.tr('settings_title'),
              icon: const Icon(Icons.settings_outlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          l10n.tr(_greetingKey()),
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.tr('tagline'),
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),

        // Modern Blue Hero Banner
        GlassCard(
          padding: const EdgeInsets.all(20),
          borderRadius: 24,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.accent.withAlpha(72),
              colors.surface.withAlpha(235),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent.withAlpha(56),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.secondaryAccent.withAlpha(110),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.offline_bolt_rounded,
                          size: 14,
                          color: colors.secondaryAccent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '100% OFFLINE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: colors.secondaryAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (libraryState.tracks.isNotEmpty)
                    Text(
                      l10n
                          .tr('songs_count')
                          .replaceAll('{n}', '${libraryState.tracks.length}'),
                      style: TextStyle(
                        color: colors.secondaryAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l10n.tr('home_hero_title'),
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tr('home_hero_subtitle'),
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: libraryState.isScanning
                          ? null
                          : () => _handleScan(ref, l10n),
                      icon: libraryState.isScanning
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.folder_open_rounded, size: 18),
                      label: Text(
                        libraryState.isScanning
                            ? (libraryState.scanFoundCount > 0
                                ? l10n.tr('scanning_found').replaceAll(
                                      '{n}',
                                      '${libraryState.scanFoundCount}',
                                    )
                                : l10n.tr('scanning'))
                            : l10n.tr('action_auto_scan'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: libraryState.isScanning
                          ? null
                          : () => _handleImport(ref, l10n),
                      icon: const Icon(Icons.audio_file_outlined, size: 18),
                      label: Text(
                        l10n.tr('action_import_files'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Quick Access 2x2 Grid
        Text(
          l10n.tr('section_quick_access'),
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            _QuickTile(
              icon: Icons.favorite_rounded,
              label: l10n.tr('quick_liked'),
              subtitle: '${libraryState.likedTracks.length}',
              accent: colors.accent,
              onTap: onNavigateToLibrary,
            ),
            _QuickTile(
              icon: Icons.music_note_rounded,
              label: l10n.tr('quick_all_songs'),
              subtitle: '${libraryState.tracks.length}',
              accent: colors.secondaryAccent,
              onTap: onNavigateToLibrary,
            ),
            _QuickTile(
              icon: Icons.folder_rounded,
              label: l10n.tr('quick_folders'),
              subtitle: '${libraryState.tracksByFolder.length}',
              accent: colors.accent,
              onTap: onNavigateToLibrary,
            ),
            _QuickTile(
              icon: Icons.lyrics_rounded,
              label: l10n.tr('quick_lyrics'),
              subtitle: l10n.tr('lyrics_badge_short'),
              accent: colors.secondaryAccent,
              onTap: () {
                if (playerState.currentTrack == null) {
                  onFeedback(l10n.tr('mini_player_idle_title'));
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LyricsScreen(),
                    ),
                  );
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 26),

        // Recently Played
        Text(
          l10n.tr('section_recently_played'),
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (recent.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: colors.accent.withAlpha(32),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.headphones_rounded,
                    color: colors.secondaryAccent,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('empty_recent_title'),
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.tr('empty_recent_subtitle'),
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recent.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final track = recent[index];
                return SizedBox(
                  width: 128,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => player.playQueue(recent, startIndex: index),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TrackArtwork(
                          artworkPath: track.artworkPath,
                          size: 120,
                          borderRadius: 16,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(fontSize: 13.5),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        // Your Playlists carousel
        if (playlists.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(
            l10n.tr('section_playlists'),
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 164,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: playlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return SizedBox(
                  width: 126,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistDetailScreen(
                            playlistId: playlist.id,
                            onFeedback: onFeedback,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TrackArtwork(
                          artworkPath: playlist.coverPath,
                          size: 118,
                          borderRadius: 16,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          playlist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(fontSize: 13.5),
                        ),
                        Text(
                          l10n
                              .tr('songs_count')
                              .replaceAll('{n}', '${playlist.trackCount}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // Most Played section
        if (mostPlayed.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                l10n.tr('section_quick_picks'),
                style: textTheme.titleLarge,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => player.playQueue(mostPlayed),
                child: Text(
                  l10n.tr('play_all'),
                  style: TextStyle(color: colors.secondaryAccent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...mostPlayed.take(5).toList().asMap().entries.map((entry) {
            final idx = entry.key;
            final track = entry.value;
            return TrackTile(
              track: track,
              isCurrent: playerState.currentTrack?.id == track.id,
              onTap: () => player.playQueue(mostPlayed, startIndex: idx),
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
          }),
        ],

        // Recently Added preview
        if (recentAdded.isNotEmpty) ...[
          const SizedBox(height: 26),
          Row(
            children: [
              Text(
                l10n.tr('section_recently_added'),
                style: textTheme.titleLarge,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => player.playQueue(recentAdded),
                child: Text(
                  l10n.tr('play_all'),
                  style: TextStyle(color: colors.secondaryAccent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...recentAdded.asMap().entries.map((entry) {
            final idx = entry.key;
            final track = entry.value;
            return TrackTile(
              track: track,
              isCurrent: playerState.currentTrack?.id == track.id,
              onTap: () => player.playQueue(recentAdded, startIndex: idx),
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
          }),
        ],
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: accent.withAlpha(38),
            ),
            child: Icon(icon, size: 19, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    height: 1.22,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
