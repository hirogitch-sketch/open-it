import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import 'track_artwork.dart';

enum _TrackMenuAction {
  playNext,
  addToQueue,
  addToPlaylist,
  toggleLike,
  remove,
}

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.isCurrent,
    required this.onTap,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.onToggleLike,
    required this.onRemove,
    this.onAddToPlaylist,
  });

  final Track track;
  final bool isCurrent;
  final VoidCallback onTap;
  final VoidCallback onPlayNext;
  final VoidCallback onAddToQueue;
  final VoidCallback onToggleLike;
  final VoidCallback onRemove;
  final VoidCallback? onAddToPlaylist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);

    return Material(
      color: isCurrent ? colors.accent.withAlpha(28) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              TrackArtwork(
                artworkPath: track.artworkPath,
                size: 50,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent
                            ? colors.secondaryAccent
                            : colors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        height: 1.32,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${track.artist} • ${formatDuration(track.duration)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onToggleLike,
                icon: Icon(
                  track.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 20,
                  color: track.isLiked
                      ? colors.secondaryAccent
                      : colors.textSecondary,
                ),
              ),
              PopupMenuButton<_TrackMenuAction>(
                color: colors.surfaceElevated,
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: colors.textSecondary,
                ),
                onSelected: (action) {
                  switch (action) {
                    case _TrackMenuAction.playNext:
                      onPlayNext();
                      break;
                    case _TrackMenuAction.addToQueue:
                      onAddToQueue();
                      break;
                    case _TrackMenuAction.addToPlaylist:
                      onAddToPlaylist?.call();
                      break;
                    case _TrackMenuAction.toggleLike:
                      onToggleLike();
                      break;
                    case _TrackMenuAction.remove:
                      onRemove();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _TrackMenuAction.playNext,
                    child: Text(l10n.tr('menu_play_next')),
                  ),
                  PopupMenuItem(
                    value: _TrackMenuAction.addToQueue,
                    child: Text(l10n.tr('menu_add_to_queue')),
                  ),
                  if (onAddToPlaylist != null)
                    PopupMenuItem(
                      value: _TrackMenuAction.addToPlaylist,
                      child: Text(l10n.tr('menu_add_to_playlist')),
                    ),
                  PopupMenuItem(
                    value: _TrackMenuAction.toggleLike,
                    child: Text(
                      track.isLiked
                          ? l10n.tr('menu_unlike')
                          : l10n.tr('menu_like'),
                    ),
                  ),
                  PopupMenuItem(
                    value: _TrackMenuAction.remove,
                    child: Text(
                      l10n.tr('menu_remove'),
                      style: const TextStyle(color: Color(0xFFF87171)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
