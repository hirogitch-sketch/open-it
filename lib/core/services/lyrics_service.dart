import 'dart:convert';
import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../database/lyrics_repository.dart';
import '../models/track.dart';
import '../utils/lrc_parser.dart';

class TrackLyricsData {
  const TrackLyricsData({
    required this.parsed,
    required this.offsetMs,
    this.sourcePath,
  });

  final ParsedLyrics parsed;
  final int offsetMs;
  final String? sourcePath;
}

class LyricsService {
  LyricsService(this._repository);

  final LyricsRepository _repository;

  /// Resolves lyrics in order:
  /// 1) Saved SQLite lyrics (manual import or previously discovered)
  /// 2) Sidecar `.lrc` / `.txt` file beside the audio file
  /// 3) Embedded lyrics metadata tag
  Future<TrackLyricsData?> loadForTrack(Track track) async {
    final stored = await _repository.getLyrics(track.id);
    if (stored != null && stored.content.trim().isNotEmpty) {
      final parsed = LrcParser.parse(stored.content);
      return TrackLyricsData(
        parsed: parsed,
        offsetMs: stored.offsetMs,
        sourcePath: stored.sourcePath,
      );
    }

    // Check sidecar .lrc / .txt file in the same directory
    final dir = p.dirname(track.filePath);
    final base = p.basenameWithoutExtension(track.filePath);
    for (final ext in const ['.lrc', '.LRC', '.txt']) {
      final candidate = File(p.join(dir, '$base$ext'));
      if (await candidate.exists()) {
        try {
          final bytes = await candidate.readAsBytes();
          final content = utf8.decode(bytes, allowMalformed: true);
          final parsed = LrcParser.parse(content);
          if (!parsed.isEmpty) {
            await _repository.saveLyrics(
              StoredLyrics(
                trackId: track.id,
                content: content,
                isSynced: parsed.isSynced,
                offsetMs: parsed.embeddedOffsetMs,
                sourcePath: candidate.path,
              ),
            );
            return TrackLyricsData(
              parsed: parsed,
              offsetMs: parsed.embeddedOffsetMs,
              sourcePath: candidate.path,
            );
          }
        } catch (_) {
          // Ignore unreadable sidecar file
        }
      }
    }

    // Fallback: embedded lyrics tag inside the audio file
    try {
      final file = File(track.filePath);
      if (await file.exists()) {
        final meta = readMetadata(file, getImage: false);
        final rawLyrics = meta.lyrics?.trim();
        if (rawLyrics != null && rawLyrics.isNotEmpty) {
          final parsed = LrcParser.parse(rawLyrics);
          if (!parsed.isEmpty) {
            await _repository.saveLyrics(
              StoredLyrics(
                trackId: track.id,
                content: rawLyrics,
                isSynced: parsed.isSynced,
                offsetMs: parsed.embeddedOffsetMs,
                sourcePath: track.filePath,
              ),
            );
            return TrackLyricsData(
              parsed: parsed,
              offsetMs: parsed.embeddedOffsetMs,
              sourcePath: track.filePath,
            );
          }
        }
      }
    } catch (_) {
      // Ignore metadata errors
    }

    return null;
  }

  Future<TrackLyricsData?> importLrcFile(Track track) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['lrc', 'txt'],
      allowMultiple: false,
    );
    final path = picked?.files.single.path;
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();
    final content = utf8.decode(bytes, allowMalformed: true);
    final parsed = LrcParser.parse(content);
    if (parsed.isEmpty) return null;

    await _repository.saveLyrics(
      StoredLyrics(
        trackId: track.id,
        content: content,
        isSynced: parsed.isSynced,
        offsetMs: parsed.embeddedOffsetMs,
        sourcePath: file.path,
      ),
    );

    return TrackLyricsData(
      parsed: parsed,
      offsetMs: parsed.embeddedOffsetMs,
      sourcePath: file.path,
    );
  }

  Future<void> updateOffset(String trackId, int offsetMs) {
    return _repository.updateOffset(trackId, offsetMs);
  }

  Future<void> clearLyrics(String trackId) {
    return _repository.deleteLyrics(trackId);
  }
}
