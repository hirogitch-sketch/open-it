import 'package:path/path.dart' as p;

String formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds.clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final mm = minutes.toString().padLeft(2, '0');
    return '$hours:$mm:$ss';
  }
  return '$minutes:$ss';
}

/// Generates a deterministic, URL/filename-safe ID from a normalized file path
/// so re-scanning the same audio file never creates duplicate library rows.
String stableTrackId(String filePath) {
  final normalized = p.normalize(filePath).toLowerCase();
  // FNV-1a 64-bit style dual 32-bit hash for pure-Dart stability across runs
  var h1 = 0x811c9dc5;
  var h2 = 0x01000193;
  for (final codeUnit in normalized.codeUnits) {
    h1 ^= codeUnit;
    h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
    h2 ^= (codeUnit + 31);
    h2 = (h2 * 0x85ebca6b) & 0xFFFFFFFF;
  }
  return 'trk_${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
}

String fallbackTitleFromPath(String filePath) {
  final base = p.basenameWithoutExtension(filePath).trim();
  if (base.isEmpty) return 'Unknown Title';
  return base.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}
