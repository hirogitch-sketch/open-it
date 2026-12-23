import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/lyrics_repository.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/services/lyrics_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/lrc_parser.dart';
import '../../shared/widgets/glass_card.dart';
import '../player/player_controller.dart';

final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService(LyricsRepository(AppDatabase.instance));
});

class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key});

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _loadedTrackId;
  TrackLyricsData? _data;
  bool _loading = true;
  int _lastActiveIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadForTrack(Track track) async {
    _loadedTrackId = track.id;
    setState(() {
      _loading = true;
      _lastActiveIndex = -1;
    });
    final data = await ref.read(lyricsServiceProvider).loadForTrack(track);
    if (!mounted || _loadedTrackId != track.id) return;
    setState(() {
      _data = data;
      _loading = false;
    });
  }

  Future<void> _importLrc(Track track) async {
    final data = await ref.read(lyricsServiceProvider).importLrcFile(track);
    if (!mounted || data == null) return;
    setState(() {
      _data = data;
      _lastActiveIndex = -1;
    });
  }

  Future<void> _adjustOffset(Track track, int deltaMs) async {
    final current = _data;
    if (current == null) return;
    final nextOffset = (current.offsetMs + deltaMs).clamp(-15000, 15000);
    await ref.read(lyricsServiceProvider).updateOffset(track.id, nextOffset);
    if (!mounted) return;
    setState(() {
      _data = TrackLyricsData(
        parsed: current.parsed,
        offsetMs: nextOffset,
        sourcePath: current.sourcePath,
      );
    });
  }

  Future<void> _clearLyrics(Track track) async {
    await ref.read(lyricsServiceProvider).clearLyrics(track.id);
    if (!mounted) return;
    setState(() {
      _data = null;
      _lastActiveIndex = -1;
    });
  }

  void _autoScrollTo(int activeIndex) {
    if (!_scrollController.hasClients || activeIndex < 0) return;
    if (activeIndex == _lastActiveIndex) return;
    _lastActiveIndex = activeIndex;
    const itemEstimate = 62.0;
    final viewport = _scrollController.position.viewportDimension;
    final target = (activeIndex * itemEstimate) - (viewport * 0.34);
    final clamped =
        target.clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final playerState = ref.watch(playerControllerProvider);
    final player = ref.read(playerControllerProvider.notifier);
    final track = playerState.currentTrack;

    if (track != null && _loadedTrackId != track.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadForTrack(track);
      });
    }

    final parsed = _data?.parsed;
    final offsetMs = _data?.offsetMs ?? 0;
    final activeIdx = (parsed != null && parsed.isSynced)
        ? LrcParser.findActiveLineIndex(
            parsed.lines,
            playerState.position,
            offsetMs: offsetMs,
          )
        : -1;

    if (activeIdx >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _autoScrollTo(activeIdx);
      });
    }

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
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            l10n.tr('quick_lyrics').toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: colors.secondaryAccent,
                            ),
                          ),
                          if (track != null)
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium,
                            ),
                        ],
                      ),
                    ),
                    if (track != null)
                      PopupMenuButton<String>(
                        color: colors.surfaceElevated,
                        onSelected: (value) {
                          if (value == 'import') _importLrc(track);
                          if (value == 'clear') _clearLyrics(track);
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'import',
                            child: Text(l10n.tr('lyrics_import_lrc')),
                          ),
                          if (_data != null)
                            PopupMenuItem(
                              value: 'clear',
                              child: Text(
                                l10n.tr('lyrics_clear'),
                                style: const TextStyle(color: Color(0xFFF87171)),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: track == null
                    ? Center(
                        child: Text(
                          l10n.tr('mini_player_idle_title'),
                          style: textTheme.titleMedium,
                        ),
                      )
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : (parsed == null || parsed.isEmpty)
                            ? Padding(
                                padding: const EdgeInsets.all(24),
                                child: Center(
                                  child: GlassCard(
                                    padding: const EdgeInsets.all(26),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lyrics_rounded,
                                          size: 46,
                                          color: colors.secondaryAccent,
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          l10n.tr('lyrics_empty_title'),
                                          style: textTheme.titleLarge,
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          l10n.tr('lyrics_empty_subtitle'),
                                          style: textTheme.bodyMedium,
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 18),
                                        FilledButton.icon(
                                          onPressed: () => _importLrc(track),
                                          icon: const Icon(
                                            Icons.upload_file_rounded,
                                          ),
                                          label: Text(
                                            l10n.tr('lyrics_import_lrc'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  48,
                                  24,
                                  120,
                                ),
                                itemCount: parsed.lines.length,
                                itemBuilder: (context, index) {
                                  final line = parsed.lines[index];
                                  final isActive =
                                      parsed.isSynced && index == activeIdx;
                                  final isPast = parsed.isSynced &&
                                      activeIdx >= 0 &&
                                      index < activeIdx;

                                  return GestureDetector(
                                    onTap: line.timestamp == null
                                        ? null
                                        : () => player.seek(line.timestamp!),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 11,
                                      ),
                                      child: AnimatedDefaultTextStyle(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        style: TextStyle(
                                          fontSize: isActive ? 23 : 18.5,
                                          fontWeight: isActive
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          height: 1.48, // safe for Burmese vowels
                                          color: isActive
                                              ? colors.textPrimary
                                              : (isPast
                                                  ? colors.textPrimary
                                                      .withAlpha(115)
                                                  : colors.textSecondary
                                                      .withAlpha(165)),
                                        ),
                                        child: Text(line.text),
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),

              // Bottom sync offset + play bar
              if (track != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: colors.surface.withAlpha(235),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      if (parsed != null && parsed.isSynced) ...[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _adjustOffset(track, -500),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          color: colors.secondaryAccent,
                        ),
                        Text(
                          '${(offsetMs / 1000).toStringAsFixed(1)}s',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _adjustOffset(track, 500),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          color: colors.secondaryAccent,
                        ),
                      ] else
                        Text(
                          l10n.tr('lyrics_plain_badge'),
                          style: textTheme.bodySmall,
                        ),
                      const Spacer(),
                      IconButton(
                        onPressed: player.togglePlayPause,
                        icon: Icon(
                          playerState.isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          size: 38,
                          color: colors.secondaryAccent,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
