import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../database/playlist_repository.dart';
import '../database/track_repository.dart';

class BackupResult {
  const BackupResult({
    this.cancelled = false,
    this.success = false,
    this.filePath,
    this.playlistsCount = 0,
    this.likedCount = 0,
  });

  final bool cancelled;
  final bool success;
  final String? filePath;
  final int playlistsCount;
  final int likedCount;
}

class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.settings,
    required this.likedTrackPaths,
    required this.playlists,
  });

  final int schemaVersion;
  final String exportedAt;
  final Map<String, Object?> settings;
  final List<String> likedTrackPaths;
  final List<Map<String, Object?>> playlists;

  Map<String, Object?> toJson() => {
        'app': AppConstants.appName,
        'schemaVersion': schemaVersion,
        'exportedAt': exportedAt,
        'settings': settings,
        'likedTrackPaths': likedTrackPaths,
        'playlists': playlists,
      };

  static BackupPayload? tryParse(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['app'] != AppConstants.appName) return null;

      final rawSettings = decoded['settings'];
      final settings = rawSettings is Map<String, dynamic>
          ? Map<String, Object?>.from(rawSettings)
          : <String, Object?>{};

      final rawLiked = decoded['likedTrackPaths'];
      final liked = rawLiked is List
          ? rawLiked.whereType<String>().toList()
          : <String>[];

      final rawPlaylists = decoded['playlists'];
      final playlists = rawPlaylists is List
          ? rawPlaylists
              .whereType<Map<String, dynamic>>()
              .map(Map<String, Object?>.from)
              .toList()
          : <Map<String, Object?>>[];

      return BackupPayload(
        schemaVersion: (decoded['schemaVersion'] as int?) ?? 1,
        exportedAt: (decoded['exportedAt'] as String?) ?? '',
        settings: settings,
        likedTrackPaths: liked,
        playlists: playlists,
      );
    } catch (_) {
      return null;
    }
  }
}

class BackupService {
  BackupService({
    required TrackRepository trackRepository,
    required PlaylistRepository playlistRepository,
    required SharedPreferences prefs,
  })  : _trackRepo = trackRepository,
        _playlistRepo = playlistRepository,
        _prefs = prefs;

  final TrackRepository _trackRepo;
  final PlaylistRepository _playlistRepo;
  final SharedPreferences _prefs;

  Future<BackupPayload> buildPayload() async {
    final likedTracks = await _trackRepo.getLikedTracks();
    final playlists = await _playlistRepo.getAllPlaylists();

    final exportedPlaylists = <Map<String, Object?>>[];
    for (final pl in playlists) {
      final tracks = await _playlistRepo.getPlaylistTracks(pl.id);
      exportedPlaylists.add({
        'name': pl.name,
        'description': pl.description,
        'trackPaths': tracks.map((t) => t.filePath).toList(),
      });
    }

    final settings = <String, Object?>{
      AppConstants.prefThemePresetId:
          _prefs.getString(AppConstants.prefThemePresetId),
      AppConstants.prefCustomAccentHex:
          _prefs.getString(AppConstants.prefCustomAccentHex),
      AppConstants.prefUseCustomAccent:
          _prefs.getBool(AppConstants.prefUseCustomAccent),
      AppConstants.prefAmoledMode:
          _prefs.getBool(AppConstants.prefAmoledMode),
      AppConstants.prefGradientIntensity:
          _prefs.getDouble(AppConstants.prefGradientIntensity),
      AppConstants.prefLocaleCode:
          _prefs.getString(AppConstants.prefLocaleCode),
      AppConstants.prefSkipShortClips:
          _prefs.getBool(AppConstants.prefSkipShortClips),
      AppConstants.prefTrackSortOption:
          _prefs.getString(AppConstants.prefTrackSortOption),
      AppConstants.prefResumeLastSession:
          _prefs.getBool(AppConstants.prefResumeLastSession),
      AppConstants.prefEqEnabled:
          _prefs.getBool(AppConstants.prefEqEnabled),
      AppConstants.prefEqPresetId:
          _prefs.getString(AppConstants.prefEqPresetId),
      AppConstants.prefEqCustomGains:
          _prefs.getString(AppConstants.prefEqCustomGains),
      AppConstants.prefCrossfadeSeconds:
          _prefs.getInt(AppConstants.prefCrossfadeSeconds),
      AppConstants.prefPlaybackSpeed:
          _prefs.getDouble(AppConstants.prefPlaybackSpeed),
    };

    return BackupPayload(
      schemaVersion: 1,
      exportedAt: DateTime.now().toIso8601String(),
      settings: settings,
      likedTrackPaths: likedTracks.map((t) => t.filePath).toList(),
      playlists: exportedPlaylists,
    );
  }

  Future<BackupResult> exportToFile() async {
    final payload = await buildPayload();
    final jsonString = const JsonEncoder.withIndent('  ').convert(payload.toJson());
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final fileName = 'open_it_backup_$stamp.json';

    final dirPath = await FilePicker.platform.getDirectoryPath();
    if (dirPath == null || dirPath.isEmpty) {
      return const BackupResult(cancelled: true);
    }

    try {
      final file = File(p.join(dirPath, fileName));
      await file.writeAsString(jsonString, flush: true);
      return BackupResult(
        success: true,
        filePath: file.path,
        playlistsCount: payload.playlists.length,
        likedCount: payload.likedTrackPaths.length,
      );
    } catch (_) {
      return const BackupResult(success: false);
    }
  }

  Future<BackupResult> importFromFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      allowMultiple: false,
    );
    final filePath = picked?.files.single.path;
    if (filePath == null || filePath.isEmpty) {
      return const BackupResult(cancelled: true);
    }

    try {
      final raw = await File(filePath).readAsString();
      final payload = BackupPayload.tryParse(raw);
      if (payload == null) {
        return const BackupResult(success: false);
      }

      // Restore preferences safely by type
      for (final entry in payload.settings.entries) {
        final v = entry.value;
        if (v is String) {
          await _prefs.setString(entry.key, v);
        } else if (v is bool) {
          await _prefs.setBool(entry.key, v);
        } else if (v is int) {
          await _prefs.setInt(entry.key, v);
        } else if (v is double) {
          await _prefs.setDouble(entry.key, v);
        }
      }

      // Map existing tracks by normalized file path
      final allTracks = await _trackRepo.getAllTracks();
      final trackByPath = {
        for (final t in allTracks) p.normalize(t.filePath).toLowerCase(): t,
      };

      var likedRestored = 0;
      for (final likedPath in payload.likedTrackPaths) {
        final track = trackByPath[p.normalize(likedPath).toLowerCase()];
        if (track != null && !track.isLiked) {
          await _trackRepo.setLiked(track.id, true);
          likedRestored++;
        }
      }

      final existingPlaylists = await _playlistRepo.getAllPlaylists();
      final existingNames =
          existingPlaylists.map((pl) => pl.name.toLowerCase()).toSet();

      var playlistsRestored = 0;
      for (final plMap in payload.playlists) {
        final name = (plMap['name'] as String?)?.trim();
        if (name == null || name.isEmpty) continue;
        if (existingNames.contains(name.toLowerCase())) continue;

        final description = plMap['description'] as String?;
        final created = await _playlistRepo.createPlaylist(
          name: name,
          description: description,
        );
        existingNames.add(name.toLowerCase());
        playlistsRestored++;

        final rawPaths = plMap['trackPaths'];
        if (rawPaths is List) {
          for (final pathItem in rawPaths.whereType<String>()) {
            final track = trackByPath[p.normalize(pathItem).toLowerCase()];
            if (track != null) {
              await _playlistRepo.addTrackToPlaylist(created.id, track.id);
            }
          }
        }
      }

      return BackupResult(
        success: true,
        filePath: filePath,
        playlistsCount: playlistsRestored,
        likedCount: likedRestored,
      );
    } catch (_) {
      return const BackupResult(success: false);
    }
  }
}
