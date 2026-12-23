import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/track.dart';
import '../../core/services/playback_session_store.dart';
import '../library/library_controller.dart';
import 'open_it_audio_handler.dart';

enum RepeatModeOption { off, all, one }

final audioHandlerProvider = Provider<OpenItAudioHandler>((ref) {
  throw UnimplementedError(
    'audioHandlerProvider must be overridden in ProviderScope.',
  );
});

final sessionStoreProvider = Provider<PlaybackSessionStore>((ref) {
  return PlaybackSessionStore(ref.watch(sharedPreferencesProvider));
});

class PlayerStateModel {
  const PlayerStateModel({
    required this.queue,
    required this.currentIndex,
    required this.isPlaying,
    required this.isBuffering,
    required this.position,
    required this.duration,
    required this.shuffleEnabled,
    required this.repeatMode,
  });

  final List<Track> queue;
  final int currentIndex;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final bool shuffleEnabled;
  final RepeatModeOption repeatMode;

  Track? get currentTrack {
    if (queue.isEmpty || currentIndex < 0 || currentIndex >= queue.length) {
      return null;
    }
    return queue[currentIndex];
  }

  double get progress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0.0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  static const PlayerStateModel empty = PlayerStateModel(
    queue: [],
    currentIndex: -1,
    isPlaying: false,
    isBuffering: false,
    position: Duration.zero,
    duration: Duration.zero,
    shuffleEnabled: false,
    repeatMode: RepeatModeOption.off,
  );

  PlayerStateModel copyWith({
    List<Track>? queue,
    int? currentIndex,
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    bool? shuffleEnabled,
    RepeatModeOption? repeatMode,
  }) {
    return PlayerStateModel(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
    );
  }
}

class PlayerController extends StateNotifier<PlayerStateModel> {
  PlayerController({
    required Ref ref,
    required OpenItAudioHandler handler,
    required PlaybackSessionStore sessionStore,
  })  : _ref = ref,
        _handler = handler,
        _sessionStore = sessionStore,
        super(PlayerStateModel.empty) {
    _bindStreams();
    _restoreSession();
  }

  final Ref _ref;
  final OpenItAudioHandler _handler;
  final PlaybackSessionStore _sessionStore;
  final List<StreamSubscription<dynamic>> _subs = [];
  String? _lastRecordedTrackId;
  int _lastSavedSecond = -1;
  bool _restored = false;

  AudioPlayer get _player => _handler.player;

  void _bindStreams() {
    _subs.add(
      _player.playerStateStream.listen((ps) {
        final buffering = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        final wasPlaying = state.isPlaying;
        state = state.copyWith(
          isPlaying: ps.playing,
          isBuffering: buffering,
        );
        if (wasPlaying && !ps.playing) {
          _persistSession();
        }
      }),
    );

    _subs.add(
      _player.positionStream.listen((pos) {
        state = state.copyWith(position: pos);
        final sec = pos.inSeconds;
        if (state.isPlaying && sec > 0 && sec % 5 == 0 && sec != _lastSavedSecond) {
          _lastSavedSecond = sec;
          _persistSession();
        }
      }),
    );

    _subs.add(
      _player.durationStream.listen((dur) {
        if (dur != null && dur > Duration.zero) {
          state = state.copyWith(duration: dur);
        } else {
          final trackDur = state.currentTrack?.duration ?? Duration.zero;
          if (trackDur > Duration.zero) {
            state = state.copyWith(duration: trackDur);
          }
        }
      }),
    );

    _subs.add(
      _player.currentIndexStream.listen((index) {
        if (index == null || index < 0 || index >= state.queue.length) return;
        final track = state.queue[index];
        state = state.copyWith(
          currentIndex: index,
          duration: _player.duration ?? track.duration,
        );
        _persistSession();
        if (_lastRecordedTrackId != track.id && _player.playing) {
          _lastRecordedTrackId = track.id;
          _ref.read(libraryControllerProvider.notifier).recordPlay(track.id);
        }
      }),
    );

    _subs.add(
      _player.shuffleModeEnabledStream.listen((enabled) {
        state = state.copyWith(shuffleEnabled: enabled);
      }),
    );

    _subs.add(
      _player.loopModeStream.listen((mode) {
        final mapped = switch (mode) {
          LoopMode.off => RepeatModeOption.off,
          LoopMode.all => RepeatModeOption.all,
          LoopMode.one => RepeatModeOption.one,
        };
        state = state.copyWith(repeatMode: mapped);
      }),
    );
  }

  Future<void> _restoreSession() async {
    if (_restored) return;
    _restored = true;
    final snapshot = _sessionStore.load();
    if (snapshot == null) return;

    try {
      final allTracks = await _ref.read(trackRepositoryProvider).getAllTracks();
      if (allTracks.isEmpty) return;
      final byId = {for (final t in allTracks) t.id: t};
      final restoredQueue = snapshot.queueIds
          .map((id) => byId[id])
          .whereType<Track>()
          .toList();
      if (restoredQueue.isEmpty) return;

      final safeIdx = snapshot.currentIndex.clamp(0, restoredQueue.length - 1);
      final loopMode = switch (snapshot.repeatModeIndex) {
        1 => LoopMode.all,
        2 => LoopMode.one,
        _ => LoopMode.off,
      };
      final pos = Duration(milliseconds: snapshot.positionMs);

      _lastRecordedTrackId = restoredQueue[safeIdx].id;
      state = state.copyWith(
        queue: restoredQueue,
        currentIndex: safeIdx,
        position: pos,
        duration: restoredQueue[safeIdx].duration,
        shuffleEnabled: snapshot.shuffleEnabled,
        repeatMode: RepeatModeOption.values[snapshot.repeatModeIndex],
      );

      await _handler.loadQueue(
        restoredQueue,
        initialIndex: safeIdx,
        initialPosition: pos,
        autoPlay: false,
        shuffle: snapshot.shuffleEnabled,
        loopMode: loopMode,
      );
    } catch (_) {
      // Ignore corrupt or missing file errors during session restore
    }
  }

  void _persistSession() {
    if (state.queue.isEmpty || state.currentIndex < 0) return;
    _sessionStore.save(
      PlaybackSessionSnapshot(
        queueIds: state.queue.map((t) => t.id).toList(),
        currentIndex: state.currentIndex,
        positionMs: state.position.inMilliseconds,
        shuffleEnabled: state.shuffleEnabled,
        repeatModeIndex: state.repeatMode.index,
      ),
    );
  }

  Future<void> playQueue(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    final clampedIndex = startIndex.clamp(0, tracks.length - 1);
    final queueCopy = List<Track>.from(tracks);
    final loopMode = switch (state.repeatMode) {
      RepeatModeOption.off => LoopMode.off,
      RepeatModeOption.all => LoopMode.all,
      RepeatModeOption.one => LoopMode.one,
    };

    _lastRecordedTrackId = null;
    state = state.copyWith(
      queue: queueCopy,
      currentIndex: clampedIndex,
      position: Duration.zero,
      duration: queueCopy[clampedIndex].duration,
    );

    await _handler.loadQueue(
      queueCopy,
      initialIndex: clampedIndex,
      initialPosition: Duration.zero,
      autoPlay: true,
      shuffle: shuffle,
      loopMode: loopMode,
    );
    _persistSession();
  }

  Future<void> playTrackAtIndex(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    await _handler.skipToQueueItem(index);
    _persistSession();
  }

  Future<void> togglePlayPause() async {
    if (state.currentTrack == null) return;
    if (_player.playing) {
      await _handler.pause();
      _persistSession();
    } else {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero, index: 0);
      }
      await _handler.play();
    }
  }

  Future<void> next() async {
    if (state.queue.isEmpty) return;
    await _handler.skipToNext();
    _persistSession();
  }

  Future<void> previous() async {
    if (state.queue.isEmpty) return;
    await _handler.skipToPrevious();
    _persistSession();
  }

  Future<void> seek(Duration position) async {
    await _handler.seek(position);
    _persistSession();
  }

  Future<void> toggleShuffle() async {
    final next = !state.shuffleEnabled;
    await _handler.setShuffleMode(
      next ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    _persistSession();
  }

  Future<void> cycleRepeatMode() async {
    final nextServiceMode = switch (state.repeatMode) {
      RepeatModeOption.off => AudioServiceRepeatMode.all,
      RepeatModeOption.all => AudioServiceRepeatMode.one,
      RepeatModeOption.one => AudioServiceRepeatMode.none,
    };
    await _handler.setRepeatMode(nextServiceMode);
    _persistSession();
  }

  Future<void> playNext(Track track) async {
    if (state.queue.isEmpty) {
      await playQueue([track]);
      return;
    }
    final insertAt = (state.currentIndex + 1).clamp(0, state.queue.length);
    final updated = List<Track>.from(state.queue)..insert(insertAt, track);
    state = state.copyWith(queue: updated);
    await _handler.insertTrack(insertAt, track);
    _persistSession();
  }

  Future<void> addToQueue(Track track) async {
    if (state.queue.isEmpty) {
      await playQueue([track]);
      return;
    }
    final updated = List<Track>.from(state.queue)..add(track);
    state = state.copyWith(queue: updated);
    await _handler.appendTrack(track);
    _persistSession();
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    final updated = List<Track>.from(state.queue)..removeAt(index);
    var nextIndex = state.currentIndex;
    if (updated.isEmpty) {
      await _handler.stop();
      await _sessionStore.clear();
      state = PlayerStateModel.empty;
      return;
    }
    if (index < nextIndex) {
      nextIndex--;
    } else if (nextIndex >= updated.length) {
      nextIndex = updated.length - 1;
    }
    state = state.copyWith(queue: updated, currentIndex: nextIndex);
    await _handler.removeTrackAt(index);
    _persistSession();
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= state.queue.length) return;
    var targetIndex = newIndex;
    if (targetIndex > oldIndex) targetIndex--;
    if (targetIndex == oldIndex) return;

    final updated = List<Track>.from(state.queue);
    final moved = updated.removeAt(oldIndex);
    updated.insert(targetIndex, moved);

    var current = state.currentIndex;
    if (current == oldIndex) {
      current = targetIndex;
    } else if (oldIndex < current && targetIndex >= current) {
      current--;
    } else if (oldIndex > current && targetIndex <= current) {
      current++;
    }

    state = state.copyWith(queue: updated, currentIndex: current);
    await _handler.moveTrack(oldIndex, targetIndex);
    _persistSession();
  }

  void syncTrackLiked(String trackId, bool isLiked) {
    final idx = state.queue.indexWhere((t) => t.id == trackId);
    if (idx == -1) return;
    final updated = List<Track>.from(state.queue);
    updated[idx] = updated[idx].copyWith(isLiked: isLiked);
    state = state.copyWith(queue: updated);
  }

  @override
  void dispose() {
    _persistSession();
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }
}

final playerControllerProvider =
    StateNotifierProvider<PlayerController, PlayerStateModel>((ref) {
  return PlayerController(
    ref: ref,
    handler: ref.watch(audioHandlerProvider),
    sessionStore: ref.watch(sessionStoreProvider),
  );
});
