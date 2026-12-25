import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constants/app_constants.dart';
import '../models/track.dart';
import '../utils/formatters.dart';

class ScanResult {
  const ScanResult({
    required this.tracks,
    required this.skippedShortCount,
    this.folderPath,
    this.permissionDenied = false,
    this.cancelled = false,
  });

  final List<Track> tracks;
  final int skippedShortCount;
  final String? folderPath;
  final bool permissionDenied;
  final bool cancelled;
}

class AudioScannerService {
  static const List<String> defaultAndroidMusicDirs = [
    '/storage/emulated/0/Music',
    '/storage/emulated/0/Download',
    '/storage/emulated/0/Audio',
    '/storage/emulated/0/Podcasts',
  ];

  Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final audioGranted = await Permission.audio.isGranted ||
        await Permission.audio.isLimited;
    if (audioGranted) return true;
    return await Permission.storage.isGranted ||
        await Permission.storage.isLimited;
  }

  Future<bool> requestAudioPermission() async {
    if (!Platform.isAndroid) return true;

    // Android 13+ uses READ_MEDIA_AUDIO
    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted || audioStatus.isLimited) {
      return true;
    }

    // Android 12 and below fall back to legacy storage permission
    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted || storageStatus.isLimited;
  }

  Future<ScanResult> pickAndScanFolder({
    int minDurationMs = AppConstants.defaultMinTrackDurationMs,
  }) async {
    final granted = await requestAudioPermission();
    if (!granted) {
      return const ScanResult(
        tracks: [],
        skippedShortCount: 0,
        permissionDenied: true,
      );
    }

    final folderPath = await FilePicker.platform.getDirectoryPath();
    if (folderPath == null || folderPath.isEmpty) {
      return const ScanResult(
        tracks: [],
        skippedShortCount: 0,
        cancelled: true,
      );
    }

    return scanFolder(folderPath, minDurationMs: minDurationMs);
  }

  Future<ScanResult> scanFolder(
    String folderPath, {
    int minDurationMs = AppConstants.defaultMinTrackDurationMs,
    void Function(int scanned, int found)? onProgress,
  }) async {
    final dir = Directory(folderPath);
    if (!await dir.exists()) {
      return ScanResult(
        tracks: const [],
        skippedShortCount: 0,
        folderPath: folderPath,
      );
    }

    final artworkDir = await _ensureSubdir('open_it_artwork');
    final foundTracks = <Track>[];
    var skippedShort = 0;
    var scannedCount = 0;

    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        if (!_isSupportedAudio(entity.path)) continue;

        scannedCount++;
        final track = await _buildTrackFromFile(
          entity,
          artworkDir: artworkDir,
          sourceType: 'scan',
        );
        if (track == null) continue;

        if (minDurationMs > 0 &&
            track.durationMs > 0 &&
            track.durationMs < minDurationMs) {
          skippedShort++;
          continue;
        }
        foundTracks.add(track);
        onProgress?.call(scannedCount, foundTracks.length);

        // Yield periodically so the UI stays smooth during large scans
        if (scannedCount % 4 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }
    } on FileSystemException {
      // Skip unreadable protected subdirectories silently
    }

    return ScanResult(
      tracks: foundTracks,
      skippedShortCount: skippedShort,
      folderPath: folderPath,
    );
  }

  Future<ScanResult> importFiles({
    bool copyToAppStorage = true,
  }) async {
    final allowedExts = AppConstants.supportedAudioExtensions
        .map((e) => e.replaceFirst('.', ''))
        .toList();

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExts,
      allowMultiple: true,
    );

    if (picked == null || picked.files.isEmpty) {
      return const ScanResult(
        tracks: [],
        skippedShortCount: 0,
        cancelled: true,
      );
    }

    final artworkDir = await _ensureSubdir('open_it_artwork');
    final importsDir =
        copyToAppStorage ? await _ensureSubdir('open_it_imports') : null;
    final tracks = <Track>[];

    for (final fileItem in picked.files) {
      final path = fileItem.path;
      if (path == null || path.isEmpty) continue;

      var targetFile = File(path);
      if (!await targetFile.exists()) continue;

      if (importsDir != null) {
        final safeName = p.basename(path);
        final destination = File(p.join(importsDir.path, safeName));
        if (p.normalize(destination.path) != p.normalize(targetFile.path)) {
          try {
            if (!await destination.exists()) {
              targetFile = await targetFile.copy(destination.path);
            } else {
              targetFile = destination;
            }
          } catch (_) {
            // Fall back to referencing the original path if copy fails
          }
        }
      }

      final track = await _buildTrackFromFile(
        targetFile,
        artworkDir: artworkDir,
        sourceType: 'import',
      );
      if (track != null) tracks.add(track);
    }

    return ScanResult(tracks: tracks, skippedShortCount: 0);
  }

  Future<Track?> _buildTrackFromFile(
    File file, {
    required Directory artworkDir,
    required String sourceType,
  }) async {
    final trackId = stableTrackId(file.path);
    final now = DateTime.now().millisecondsSinceEpoch;

    String title = fallbackTitleFromPath(file.path);
    String artist = 'Unknown Artist';
    String album = p.basename(p.dirname(file.path));
    if (album.isEmpty || album == '.') album = 'Unknown Album';

    int durationMs = 0;
    int? trackNumber;
    int? year;
    String? artworkPath;

    try {
      final metadata = readMetadata(file, getImage: true);
      final metaTitle = metadata.title?.trim();
      final metaArtist = metadata.artist?.trim();
      final metaAlbum = metadata.album?.trim();

      if (metaTitle != null && metaTitle.isNotEmpty) {
        title = metaTitle;
      }
      if (metaArtist != null && metaArtist.isNotEmpty) {
        artist = metaArtist;
      }
      if (metaAlbum != null && metaAlbum.isNotEmpty) {
        album = metaAlbum;
      }
      if (metadata.duration != null) {
        durationMs = metadata.duration!.inMilliseconds;
      }
      trackNumber = metadata.trackNumber;
      year = metadata.year?.year;

      if (metadata.pictures.isNotEmpty) {
        final pic = metadata.pictures.first;
        final ext = pic.mimetype.toLowerCase().contains('png') ? 'png' : 'jpg';
        final artFile = File(p.join(artworkDir.path, '$trackId.$ext'));
        if (!await artFile.exists() && pic.bytes.isNotEmpty) {
          await artFile.writeAsBytes(pic.bytes, flush: true);
        }
        if (await artFile.exists()) {
          artworkPath = artFile.path;
        }
      }
    } catch (_) {
      // Gracefully keep filename-based fallback metadata for unreadable tags
    }

    final ext = p.extension(file.path).toLowerCase();
    return Track(
      id: trackId,
      title: title,
      artist: artist,
      album: album,
      filePath: file.path,
      sourceType: sourceType,
      durationMs: durationMs,
      trackNumber: trackNumber,
      year: year,
      mimeType: _mimeForExt(ext),
      artworkPath: artworkPath,
      dateAdded: now,
    );
  }

  bool _isSupportedAudio(String path) {
    final ext = p.extension(path).toLowerCase();
    return AppConstants.supportedAudioExtensions.contains(ext);
  }

  String _mimeForExt(String ext) {
    switch (ext) {
      case '.mp3':
        return 'audio/mpeg';
      case '.m4a':
      case '.aac':
        return 'audio/mp4';
      case '.flac':
        return 'audio/flac';
      case '.wav':
        return 'audio/wav';
      case '.ogg':
      case '.opus':
        return 'audio/ogg';
      default:
        return 'audio/*';
    }
  }

  Future<Directory> _ensureSubdir(String name) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
