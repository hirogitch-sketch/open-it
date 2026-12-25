import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/track_artwork.dart';
import 'playlist_controller.dart';

Future<void> showCreatePlaylistDialog(
  BuildContext context,
  WidgetRef ref, {
  String? initialName,
  String? initialDescription,
  String? editingId,
}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _CreatePlaylistDialog(
      initialName: initialName,
      initialDescription: initialDescription,
      editingId: editingId,
    ),
  );
}

class _CreatePlaylistDialog extends ConsumerStatefulWidget {
  const _CreatePlaylistDialog({
    this.initialName,
    this.initialDescription,
    this.editingId,
  });

  final String? initialName;
  final String? initialDescription;
  final String? editingId;

  @override
  ConsumerState<_CreatePlaylistDialog> createState() =>
      _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState extends ConsumerState<_CreatePlaylistDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName ?? '');
    _descCtrl = TextEditingController(text: widget.initialDescription ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);

    return AlertDialog(
      backgroundColor: colors.surface,
      title: Text(
        widget.editingId == null
            ? l10n.tr('library_create_playlist')
            : l10n.tr('playlist_edit'),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: l10n.tr('playlist_name_hint'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: l10n.tr('playlist_desc_hint'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.tr('cancel')),
        ),
        FilledButton(
          onPressed: () async {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            final ctrl = ref.read(playlistControllerProvider.notifier);
            if (widget.editingId == null) {
              await ctrl.createPlaylist(
                name: name,
                description: _descCtrl.text.trim(),
              );
            } else {
              await ctrl.renamePlaylist(
                widget.editingId!,
                name: name,
                description: _descCtrl.text.trim(),
              );
            }
            if (mounted) Navigator.of(context).pop();
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

Future<void> showAddToPlaylistSheet(
  BuildContext context,
  WidgetRef ref, {
  required Track track,
  required void Function(String message, {bool isError}) onFeedback,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _AddToPlaylistSheet(track: track, onFeedback: onFeedback),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({
    required this.track,
    required this.onFeedback,
  });

  final Track track;
  final void Function(String message, {bool isError}) onFeedback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final playlists = ref.watch(playlistControllerProvider);
    final controller = ref.read(playlistControllerProvider.notifier);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.tr('menu_add_to_playlist'),
                    style: textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showCreatePlaylistDialog(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.tr('library_create_playlist')),
                ),
              ],
            ),
          ),
          const Divider(),
          if (playlists.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                l10n.tr('playlists_empty_subtitle'),
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: playlists.length,
                itemBuilder: (context, index) {
                  final playlist = playlists[index];
                  return ListTile(
                    leading: TrackArtwork(
                      artworkPath: playlist.coverPath,
                      size: 46,
                      borderRadius: 12,
                    ),
                    title: Text(playlist.name, style: textTheme.titleMedium),
                    subtitle: Text(
                      l10n
                          .tr('songs_count')
                          .replaceAll('{n}', '${playlist.trackCount}'),
                      style: textTheme.bodySmall,
                    ),
                    trailing: Icon(
                      Icons.add_circle_outline_rounded,
                      color: colors.secondaryAccent,
                    ),
                    onTap: () async {
                      final added =
                          await controller.addTrack(playlist.id, track.id);
                      if (context.mounted) Navigator.of(context).pop();
                      onFeedback(
                        added
                            ? l10n
                                .tr('msg_added_to_playlist')
                                .replaceAll('{name}', playlist.name)
                            : l10n.tr('msg_already_in_playlist'),
                      );
                    },
                  );
                },
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
