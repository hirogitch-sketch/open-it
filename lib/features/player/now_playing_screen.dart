import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/track_artwork.dart';
import '../audio_fx/equalizer_screen.dart';
import '../library/library_controller.dart';
import '../lyrics/lyrics_screen.dart';
import '../playlists/add_to_playlist_sheet.dart';
import 'player_controller.dart';
import 'sleep_timer_controller.dart';

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  void _openQueueSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _QueueBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);
    final sleepTimer = ref.watch(sleepTimerProvider);
    final library = ref.read(libraryControllerProvider.notifier);
    final track = playerState.currentTrack;

    if (track == null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(),
        body: Center(
          child: Text(
            l10n.tr('mini_player_idle_title'),
            style: textTheme.titleLarge,
          ),
        ),
      );
    }

    final durationMs = playerState.duration.inMilliseconds;
    final positionMs = playerState.position.inMilliseconds.clamp(
      0,
      durationMs > 0 ? durationMs : 1,
    );
    final sliderMax = durationMs > 0 ? durationMs.toDouble() : 1.0;

    return Scaffold(
      backgroundColor: colors.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.accent.withAlpha((colors.gradientIntensity * 145).round()),
              colors.surface,
              colors.background,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
            child: Column(
              children: [
                // Top bar
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 32,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            l10n.tr('now_playing_header').toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: colors.secondaryAccent,
                            ),
                          ),
                          Text(
                            track.album,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        showAddToPlaylistSheet(
                          context,
                          ref,
                          track: track,
                          onFeedback: (msg, {bool isError = false}) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: isError
                                      ? const Color(0xFF7F1D1D)
                                      : colors.surfaceElevated,
                                  content: Text(
                                    msg,
                                    style: TextStyle(color: colors.textPrimary),
                                  ),
                                ),
                              );
                          },
                        );
                      },
                      tooltip: l10n.tr('menu_add_to_playlist'),
                      icon: const Icon(Icons.playlist_add_rounded, size: 26),
                    ),
                    IconButton(
                      onPressed: () => _openQueueSheet(context, ref),
                      tooltip: l10n.tr('queue_title'),
                      icon: const Icon(Icons.queue_music_rounded, size: 26),
                    ),
                  ],
                ),
                const Spacer(),

                // Large Album Art with Blue Glow
                LayoutBuilder(
                  builder: (context, constraints) {
                    final size = (constraints.maxWidth - 16).clamp(200.0, 320.0);
                    return TrackArtwork(
                      artworkPath: track.artworkPath,
                      size: size,
                      borderRadius: 28,
                      iconSize: size * 0.34,
                      showGlow: true,
                    );
                  },
                ),
                const Spacer(),

                // Track title / artist / like button
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: 23,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        final nextLiked = !track.isLiked;
                        await library.toggleLike(track);
                        player.syncTrackLiked(track.id, nextLiked);
                      },
                      icon: Icon(
                        track.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 28,
                        color: track.isLiked
                            ? colors.secondaryAccent
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Seek bar
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 7,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 16,
                    ),
                  ),
                  child: Slider(
                    value: positionMs.toDouble(),
                    min: 0.0,
                    max: sliderMax,
                    onChanged: (value) {
                      player.seek(Duration(milliseconds: value.round()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatDuration(playerState.position),
                        style: textTheme.bodySmall,
                      ),
                      Text(
                        formatDuration(playerState.duration),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Playback controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: player.toggleShuffle,
                      icon: Icon(
                        Icons.shuffle_rounded,
                        size: 24,
                        color: playerState.shuffleEnabled
                            ? colors.secondaryAccent
                            : colors.textSecondary,
                      ),
                    ),
                    IconButton(
                      onPressed: player.previous,
                      icon: Icon(
                        Icons.skip_previous_rounded,
                        size: 40,
                        color: colors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: player.togglePlayPause,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [colors.secondaryAccent, colors.accent],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.accent.withAlpha(130),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Icon(
                          playerState.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: player.next,
                      icon: Icon(
                        Icons.skip_next_rounded,
                        size: 40,
                        color: colors.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: player.cycleRepeatMode,
                      icon: Icon(
                        playerState.repeatMode == RepeatModeOption.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                        size: 24,
                        color: playerState.repeatMode != RepeatModeOption.off
                            ? colors.secondaryAccent
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Secondary actions row: Lyrics + Sleep Timer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LyricsScreen(),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.lyrics_rounded,
                        size: 20,
                        color: colors.secondaryAccent,
                      ),
                      label: Text(
                        l10n.tr('quick_lyrics'),
                        style: TextStyle(color: colors.textPrimary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const EqualizerScreen(),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.equalizer_rounded,
                        size: 20,
                        color: colors.textSecondary,
                      ),
                      label: Text(
                        'EQ',
                        style: TextStyle(color: colors.textSecondary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showSleepTimerSheet(context, ref),
                      icon: Icon(
                        Icons.bedtime_rounded,
                        size: 20,
                        color: sleepTimer.isActive
                            ? colors.secondaryAccent
                            : colors.textSecondary,
                      ),
                      label: Text(
                        sleepTimer.isActive
                            ? (sleepTimer.endOfTrack
                                ? l10n.tr('sleep_end_short')
                                : formatDuration(sleepTimer.remaining!))
                            : l10n.tr('settings_sleep_timer'),
                        style: TextStyle(
                          color: sleepTimer.isActive
                              ? colors.secondaryAccent
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QueueBottomSheet extends ConsumerWidget {
  const _QueueBottomSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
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
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    Text(l10n.tr('queue_title'), style: textTheme.titleLarge),
                    const Spacer(),
                    Text(
                      '${playerState.queue.length}',
                      style: TextStyle(
                        color: colors.secondaryAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ReorderableListView.builder(
                  scrollController: scrollController,
                  itemCount: playerState.queue.length,
                  onReorder: player.reorderQueue,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  itemBuilder: (context, index) {
                    final item = playerState.queue[index];
                    final isCurrent = index == playerState.currentIndex;
                    return ListTile(
                      key: ValueKey('${item.id}_$index'),
                      leading: TrackArtwork(
                        artworkPath: item.artworkPath,
                        size: 44,
                        borderRadius: 10,
                      ),
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent
                              ? colors.secondaryAccent
                              : colors.textPrimary,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        item.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      onTap: () => player.playTrackAtIndex(index),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 19),
                            color: colors.textSecondary,
                            onPressed: () => player.removeFromQueue(index),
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
}
