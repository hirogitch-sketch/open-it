import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/track_artwork.dart';
import 'now_playing_screen.dart';
import 'player_controller.dart';

class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({
    super.key,
    required this.onEmptyTap,
  });

  final VoidCallback onEmptyTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);
    final track = playerState.currentTrack;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (track == null) {
              onEmptyTap();
            } else {
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  pageBuilder: (_, __, ___) => const NowPlayingScreen(),
                  transitionsBuilder: (_, animation, __, child) {
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 1),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: child,
                    );
                  },
                ),
              );
            }
          },
          child: Ink(
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  colors.surfaceElevated.withAlpha(246),
                  Color.lerp(colors.surface, colors.accent, 0.25)!
                      .withAlpha(244),
                ],
              ),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(115),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          if (track != null)
                            TrackArtwork(
                              artworkPath: track.artworkPath,
                              size: 44,
                              borderRadius: 12,
                            )
                          else
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                  colors: [
                                    colors.accent,
                                    colors.secondaryAccent,
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.graphic_eq_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track?.title ??
                                      l10n.tr('mini_player_idle_title'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  track?.artist ??
                                      l10n.tr('mini_player_idle_subtitle'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 11.5,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (track != null) ...[
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.togglePlayPause,
                              icon: Icon(
                                playerState.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: colors.secondaryAccent,
                                size: 34,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.next,
                              icon: Icon(
                                Icons.skip_next_rounded,
                                color: colors.textPrimary,
                                size: 26,
                              ),
                            ),
                          ] else
                            IconButton(
                              onPressed: onEmptyTap,
                              icon: Icon(
                                Icons.play_circle_fill_rounded,
                                color: colors.secondaryAccent,
                                size: 32,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  LinearProgressIndicator(
                    value: track != null ? playerState.progress : 0.0,
                    minHeight: 2.5,
                    backgroundColor: colors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colors.secondaryAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
