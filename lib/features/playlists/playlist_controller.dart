import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/playlist_repository.dart';
import '../../core/models/playlist.dart';
import '../../core/models/track.dart';

class PlaylistController extends StateNotifier<List<Playlist>> {
  PlaylistController(this._repository) : super(const []) {
    refresh();
  }

  final PlaylistRepository _repository;

  Future<void> refresh() async {
    try {
      state = await _repository.getAllPlaylists();
    } catch (_) {
      // Keep current state on transient DB errors
    }
  }

  Future<Playlist> createPlaylist({
    required String name,
    String? description,
  }) async {
    final created = await _repository.createPlaylist(
      name: name,
      description: description,
    );
    await refresh();
    return created;
  }

  Future<void> renamePlaylist(
    String id, {
    required String name,
    String? description,
  }) async {
    await _repository.updatePlaylist(
      id: id,
      name: name,
      description: description,
    );
    await refresh();
  }

  Future<String?> pickAndSaveCoverImage(String playlistId) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    final srcPath = picked?.files.single.path;
    if (srcPath == null || srcPath.isEmpty) return null;

    final srcFile = File(srcPath);
    if (!await srcFile.exists()) return null;

    final docs = await getApplicationDocumentsDirectory();
    final coversDir = Directory(p.join(docs.path, 'open_it_covers'));
    if (!await coversDir.exists()) {
      await coversDir.create(recursive: true);
    }
    final ext = p.extension(srcPath).toLowerCase();
    final safeExt = ext.isEmpty ? '.jpg' : ext;
    final dest = File(
      p.join(
        coversDir.path,
        '${playlistId}_${DateTime.now().millisecondsSinceEpoch}$safeExt',
      ),
    );
    await srcFile.copy(dest.path);
    await _repository.updatePlaylist(id: playlistId, coverPath: dest.path);
    await refresh();
    return dest.path;
  }

  Future<void> deletePlaylist(String id) async {
    await _repository.deletePlaylist(id);
    await refresh();
  }

  Future<List<Track>> getTracks(String playlistId) {
    return _repository.getPlaylistTracks(playlistId);
  }

  Future<bool> addTrack(String playlistId, String trackId) async {
    final added = await _repository.addTrackToPlaylist(playlistId, trackId);
    if (added) await refresh();
    return added;
  }

  Future<void> removeTrack(String playlistId, String trackId) async {
    await _repository.removeTrackFromPlaylist(playlistId, trackId);
    await refresh();
  }

  Future<void> reorderTracks(
    String playlistId,
    List<Track> currentTracks,
    int oldIndex,
    int newIndex,
  ) async {
    var target = newIndex;
    if (target > oldIndex) target--;
    if (target == oldIndex) return;
    final copy = List<Track>.from(currentTracks);
    final moved = copy.removeAt(oldIndex);
    copy.insert(target, moved);
    await _repository.saveTrackOrder(
      playlistId,
      copy.map((t) => t.id).toList(),
    );
  }
}

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository(AppDatabase.instance);
});

final playlistControllerProvider =
    StateNotifierProvider<PlaylistController, List<Playlist>>((ref) {
  return PlaylistController(ref.watch(playlistRepositoryProvider));
});
