import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/database/track_repository.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/services/audio_scanner_service.dart';
import '../../core/utils/sort_options.dart';

class LibraryActionFeedback {
  const LibraryActionFeedback({
    required this.key,
    this.count = 0,
    this.isError = false,
  });

  final String key;
  final int count;
  final bool isError;
}

class LibraryState {
  const LibraryState({
    required this.tracks,
    required this.likedTracks,
    required this.recentlyPlayed,
    required this.watchedFolders,
    required this.skipShortClips,
    required this.sortOption,
    this.isLoading = false,
    this.isScanning = false,
  });

  final List<Track> tracks;
  final List<Track> likedTracks;
  final List<Track> recentlyPlayed;
  final List<String> watchedFolders;
  final bool skipShortClips;
  final TrackSortOption sortOption;
  final bool isLoading;
  final bool isScanning;

  static const LibraryState initial = LibraryState(
    tracks: [],
    likedTracks: [],
    recentlyPlayed: [],
    watchedFolders: [],
    skipShortClips: true,
    sortOption: TrackSortOption.dateAdded,
    isLoading: true,
  );

  List<Track> get sortedTracks => sortTracks(tracks, sortOption);

  List<Track> get mostPlayed {
    final played = tracks.where((t) => t.playCount > 0).toList();
    played.sort((a, b) => b.playCount.compareTo(a.playCount));
    return played.take(10).toList();
  }

  Map<String, List<Track>> get tracksByAlbum {
    final map = <String, List<Track>>{};
    for (final track in tracks) {
      map.putIfAbsent(track.album, () => []).add(track);
    }
    return map;
  }

  Map<String, List<Track>> get tracksByArtist {
    final map = <String, List<Track>>{};
    for (final track in tracks) {
      map.putIfAbsent(track.artist, () => []).add(track);
    }
    return map;
  }

  Map<String, List<Track>> get tracksByFolder {
    final map = <String, List<Track>>{};
    for (final track in tracks) {
      final dir = p.dirname(track.filePath);
      map.putIfAbsent(dir, () => []).add(track);
    }
    return map;
  }

  LibraryState copyWith({
    List<Track>? tracks,
    List<Track>? likedTracks,
    List<Track>? recentlyPlayed,
    List<String>? watchedFolders,
    bool? skipShortClips,
    TrackSortOption? sortOption,
    bool? isLoading,
    bool? isScanning,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      likedTracks: likedTracks ?? this.likedTracks,
      recentlyPlayed: recentlyPlayed ?? this.recentlyPlayed,
      watchedFolders: watchedFolders ?? this.watchedFolders,
      skipShortClips: skipShortClips ?? this.skipShortClips,
      sortOption: sortOption ?? this.sortOption,
      isLoading: isLoading ?? this.isLoading,
      isScanning: isScanning ?? this.isScanning,
    );
  }
}

class LibraryController extends StateNotifier<LibraryState> {
  LibraryController({
    required TrackRepository repository,
    required AudioScannerService scanner,
    required SharedPreferences prefs,
  })  : _repository = repository,
        _scanner = scanner,
        _prefs = prefs,
        super(LibraryState.initial) {
    _init();
  }

  final TrackRepository _repository;
  final AudioScannerService _scanner;
  final SharedPreferences _prefs;

  Future<void> _init() async {
    final watched =
        _prefs.getStringList(AppConstants.prefWatchedFolders) ?? const [];
    final skipShort =
        _prefs.getBool(AppConstants.prefSkipShortClips) ?? true;
    final sortOption = TrackSortOption.fromId(
      _prefs.getString(AppConstants.prefTrackSortOption),
    );
    state = state.copyWith(
      watchedFolders: watched,
      skipShortClips: skipShort,
      sortOption: sortOption,
    );
    await refresh();
  }

  int get _minDurationMs =>
      state.skipShortClips ? AppConstants.defaultMinTrackDurationMs : 0;

  Future<void> refresh() async {
    try {
      final all = await _repository.getAllTracks();
      final liked = await _repository.getLikedTracks();
      final recent = await _repository.getRecentlyPlayed(limit: 15);
      state = state.copyWith(
        tracks: all,
        likedTracks: liked,
        recentlyPlayed: recent,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<LibraryActionFeedback?> pickAndScanFolder() async {
    if (state.isScanning) return null;
    state = state.copyWith(isScanning: true);
    try {
      final result = await _scanner.pickAndScanFolder(
        minDurationMs: _minDurationMs,
      );
      if (result.cancelled) {
        return null;
      }
      if (result.permissionDenied) {
        return const LibraryActionFeedback(
          key: 'msg_permission_denied',
          isError: true,
        );
      }

      if (result.folderPath != null &&
          !state.watchedFolders.contains(result.folderPath)) {
        final updated = [...state.watchedFolders, result.folderPath!];
        await _prefs.setStringList(AppConstants.prefWatchedFolders, updated);
        state = state.copyWith(watchedFolders: updated);
      }

      if (result.tracks.isEmpty) {
        return const LibraryActionFeedback(key: 'msg_no_audio_found');
      }

      await _repository.upsertTracks(result.tracks);
      await refresh();
      return LibraryActionFeedback(
        key: 'msg_scan_complete',
        count: result.tracks.length,
      );
    } catch (_) {
      return const LibraryActionFeedback(
        key: 'msg_scan_error',
        isError: true,
      );
    } finally {
      state = state.copyWith(isScanning: false);
    }
  }

  Future<LibraryActionFeedback?> scanWatchedAndDefaultFolders() async {
    if (state.isScanning) return null;
    state = state.copyWith(isScanning: true);
    try {
      final granted = await _scanner.requestAudioPermission();
      if (!granted) {
        return const LibraryActionFeedback(
          key: 'msg_permission_denied',
          isError: true,
        );
      }

      final foldersToScan = <String>{...state.watchedFolders};
      if (Platform.isAndroid && foldersToScan.isEmpty) {
        for (final dir in AudioScannerService.defaultAndroidMusicDirs) {
          if (await Directory(dir).exists()) {
            foldersToScan.add(dir);
          }
        }
      }

      if (foldersToScan.isEmpty) {
        return const LibraryActionFeedback(key: 'msg_no_folders_selected');
      }

      final allFound = <Track>[];
      for (final folder in foldersToScan) {
        final result = await _scanner.scanFolder(
          folder,
          minDurationMs: _minDurationMs,
        );
        allFound.addAll(result.tracks);
      }

      await _repository.upsertTracks(allFound);
      await _repository.removeMissingTracks();
      await refresh();

      return LibraryActionFeedback(
        key: allFound.isEmpty ? 'msg_no_audio_found' : 'msg_scan_complete',
        count: allFound.length,
      );
    } catch (_) {
      return const LibraryActionFeedback(
        key: 'msg_scan_error',
        isError: true,
      );
    } finally {
      state = state.copyWith(isScanning: false);
    }
  }

  Future<LibraryActionFeedback?> importAudioFiles() async {
    if (state.isScanning) return null;
    state = state.copyWith(isScanning: true);
    try {
      final result = await _scanner.importFiles(copyToAppStorage: true);
      if (result.cancelled) return null;
      if (result.tracks.isEmpty) {
        return const LibraryActionFeedback(key: 'msg_no_audio_found');
      }
      await _repository.upsertTracks(result.tracks);
      await refresh();
      return LibraryActionFeedback(
        key: 'msg_import_complete',
        count: result.tracks.length,
      );
    } catch (_) {
      return const LibraryActionFeedback(
        key: 'msg_import_error',
        isError: true,
      );
    } finally {
      state = state.copyWith(isScanning: false);
    }
  }

  Future<void> removeWatchedFolder(String folderPath) async {
    final updated = state.watchedFolders.where((f) => f != folderPath).toList();
    state = state.copyWith(watchedFolders: updated);
    await _prefs.setStringList(AppConstants.prefWatchedFolders, updated);
  }

  Future<void> toggleSkipShortClips(bool value) async {
    state = state.copyWith(skipShortClips: value);
    await _prefs.setBool(AppConstants.prefSkipShortClips, value);
  }

  Future<void> setSortOption(TrackSortOption option) async {
    state = state.copyWith(sortOption: option);
    await _prefs.setString(AppConstants.prefTrackSortOption, option.id);
  }

  Future<void> toggleLike(Track track) async {
    final nextLiked = !track.isLiked;
    await _repository.setLiked(track.id, nextLiked);
    await refresh();
  }

  Future<void> removeTrack(Track track) async {
    await _repository.deleteTrack(track.id);
    await refresh();
  }

  Future<void> recordPlay(String trackId) async {
    await _repository.recordPlay(trackId);
    await refresh();
  }
}

final trackRepositoryProvider = Provider<TrackRepository>((ref) {
  return TrackRepository(AppDatabase.instance);
});

final audioScannerServiceProvider = Provider<AudioScannerService>((ref) {
  return AudioScannerService();
});

final libraryControllerProvider =
    StateNotifierProvider<LibraryController, LibraryState>((ref) {
  return LibraryController(
    repository: ref.watch(trackRepositoryProvider),
    scanner: ref.watch(audioScannerServiceProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});
