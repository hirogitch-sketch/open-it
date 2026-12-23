class LyricLine {
  const LyricLine({
    required this.timestamp,
    required this.text,
  });

  final Duration? timestamp;
  final String text;
}

class ParsedLyrics {
  const ParsedLyrics({
    required this.lines,
    required this.isSynced,
    this.embeddedOffsetMs = 0,
  });

  final List<LyricLine> lines;
  final bool isSynced;
  final int embeddedOffsetMs;

  bool get isEmpty => lines.isEmpty;
}

class LrcParser {
  LrcParser._();

  static final RegExp _timeTagRegex = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
  static final RegExp _offsetTagRegex = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
  static final RegExp _metaTagRegex = RegExp(r'^\[[a-zA-Z]{2,}:.*\]$');

  static ParsedLyrics parse(String rawContent) {
    final normalized = rawContent.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rawLines = normalized.split('\n');

    final timedLines = <LyricLine>[];
    final plainLines = <LyricLine>[];
    var embeddedOffset = 0;

    for (final raw in rawLines) {
      final line = raw.trim();
      if (line.isEmpty) continue;

      final offsetMatch = _offsetTagRegex.firstMatch(line);
      if (offsetMatch != null) {
        embeddedOffset = int.tryParse(offsetMatch.group(1)!) ?? 0;
        continue;
      }

      final matches = _timeTagRegex.allMatches(line).toList();
      if (matches.isEmpty) {
        if (_metaTagRegex.hasMatch(line)) continue;
        plainLines.add(LyricLine(timestamp: null, text: line));
        continue;
      }

      final lyricText = line.replaceAll(_timeTagRegex, '').trim();
      if (lyricText.isEmpty) continue;

      for (final m in matches) {
        final minutes = int.parse(m.group(1)!);
        final seconds = int.parse(m.group(2)!);
        final fracStr = m.group(3);
        var millis = 0;
        if (fracStr != null) {
          if (fracStr.length == 1) {
            millis = int.parse(fracStr) * 100;
          } else if (fracStr.length == 2) {
            millis = int.parse(fracStr) * 10;
          } else {
            millis = int.parse(fracStr.substring(0, 3));
          }
        }
        final ts = Duration(
          minutes: minutes,
          seconds: seconds,
          milliseconds: millis,
        );
        timedLines.add(LyricLine(timestamp: ts, text: lyricText));
      }
    }

    if (timedLines.isNotEmpty) {
      timedLines.sort((a, b) => a.timestamp!.compareTo(b.timestamp!));
      return ParsedLyrics(
        lines: timedLines,
        isSynced: true,
        embeddedOffsetMs: embeddedOffset,
      );
    }

    return ParsedLyrics(
      lines: plainLines,
      isSynced: false,
      embeddedOffsetMs: 0,
    );
  }

  /// Returns the index of the active synced lyric line at [position]
  /// adjusted by [offsetMs] (positive offset shows lyrics earlier).
  static int findActiveLineIndex(
    List<LyricLine> lines,
    Duration position, {
    int offsetMs = 0,
  }) {
    if (lines.isEmpty) return -1;
    final adjustedMs = position.inMilliseconds + offsetMs;
    var active = -1;
    for (var i = 0; i < lines.length; i++) {
      final ts = lines[i].timestamp;
      if (ts == null) continue;
      if (ts.inMilliseconds <= adjustedMs) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }
}
