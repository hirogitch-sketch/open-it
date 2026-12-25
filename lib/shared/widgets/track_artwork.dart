import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    required this.artworkPath,
    this.size = 48,
    this.borderRadius = 12,
    this.iconSize,
    this.showGlow = false,
  });

  final String? artworkPath;
  final double size;
  final double borderRadius;
  final double? iconSize;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);
    final radius = BorderRadius.circular(borderRadius);
    final path = artworkPath;
    final hasPath = path != null && path.isNotEmpty;
    final decodeSize = (size * 2.5).round().clamp(64, 1024);

    Widget fallback() {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.accent,
              Color.lerp(colors.surfaceElevated, colors.secondaryAccent, 0.35)!,
            ],
          ),
        ),
        child: Icon(
          Icons.music_note_rounded,
          color: Colors.white.withAlpha(235),
          size: iconSize ?? (size * 0.48),
        ),
      );
    }

    // Avoid synchronous File.existsSync() during build/scroll for smooth 60/120fps.
    final art = ClipRRect(
      borderRadius: radius,
      child: hasPath
          ? Image.file(
              File(path),
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: decodeSize,
              cacheHeight: decodeSize,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => fallback(),
            )
          : fallback(),
    );

    if (!showGlow) return art;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: colors.accent.withAlpha(115),
            blurRadius: 34,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: art,
    );
  }
}
