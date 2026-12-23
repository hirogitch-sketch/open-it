import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/models/track.dart';

class OpenItAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  OpenItAudioHandler() : _equalizer = AndroidEqualizer() {
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [_equalizer],
      ),
    );
    _init();
  }

  final AndroidEqualizer _equalizer;
  late final AudioPlayer _player;
  ConcatenatingAudioSource? _playlist;
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _resumeAfterInterruption = false;

  AudioPlayer get player => _player;
  AndroidEqualizer get equalizer => _equalizer;

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    _subs.add(
      session.becomingNoisyEventStream.listen((_) {
        pause();
      }),
    );

    _subs.add(
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _player.setVolume(0.38);
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              _resumeAfterInterruption = _player.playing;
              pause();
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _player.setVolume(1.0);
              break;
            case AudioInterruptionType.pause:
              if (_resumeAfterInterruption) {
                _resumeAfterInterruption = false;
                play();
              }
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      }),
    );

    _subs.add(_player.playbackEventStream.listen(_broadcastPlaybackState));
    _subs.add(
      _player.currentIndexStream.listen((index) {
        final items = queue.value;
        if (index != null && index >= 0 && index < items.length) {
          mediaItem.add(items[index]);
        }
      }),
    );
    _subs.add(
      _player.durationStream.listen((duration) {
        final current = mediaItem.value;
        if (current != null && duration != null && duration > Duration.zero) {
          mediaItem.add(current.copyWith(duration: duration));
        }
      }),
    );
  }

  MediaItem toMediaItem(Track track) {
    final artUri = (track.artworkPath != null && track.artworkPath!.isNotEmpty)
        ? Uri.file(track.artworkPath!)
        : null;
    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: track.duration > Duration.zero ? track.duration : null,
      artUri: artUri,
    );
  }

  AudioSource toAudioSource(Track track) {
    return AudioSource.uri(
      Uri.file(track.filePath),
      tag: toMediaItem(track),
    );
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: event.currentIndex,
        repeatMode: const {
          LoopMode.off: AudioServiceRepeatMode.none,
          LoopMode.all: AudioServiceRepeatMode.all,
          LoopMode.one: AudioServiceRepeatMode.one,
        }[_player.loopMode]!,
        shuffleMode: _player.shuffleModeEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  Future<void> loadQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
    bool shuffle = false,
    LoopMode loopMode = LoopMode.off,
  }) async {
    if (tracks.isEmpty) return;
    final items = tracks.map(toMediaItem).toList();
    queue.add(items);
    final safeIdx = initialIndex.clamp(0, tracks.length - 1);
    mediaItem.add(items[safeIdx]);

    _playlist = ConcatenatingAudioSource(
      children: tracks.map(toAudioSource).toList(),
    );

    await _player.setAudioSource(
      _playlist!,
      initialIndex: safeIdx,
      initialPosition: initialPosition,
    );
    await _player.setLoopMode(loopMode);
    await _player.setShuffleModeEnabled(shuffle);
    if (shuffle && tracks.length > 1) {
      await _player.shuffle();
    }
    if (autoPlay) {
      await _player.play();
    }
  }

  Future<void> insertTrack(int index, Track track) async {
    final playlist = _playlist;
    if (playlist == null) {
      await loadQueue([track]);
      return;
    }
    final safeIndex = index.clamp(0, playlist.length);
    final updatedQueue = List<MediaItem>.from(queue.value)
      ..insert(safeIndex, toMediaItem(track));
    queue.add(updatedQueue);
    await playlist.insert(safeIndex, toAudioSource(track));
  }

  Future<void> appendTrack(Track track) async {
    final playlist = _playlist;
    if (playlist == null) {
      await loadQueue([track]);
      return;
    }
    final updatedQueue = List<MediaItem>.from(queue.value)
      ..add(toMediaItem(track));
    queue.add(updatedQueue);
    await playlist.add(toAudioSource(track));
  }

  Future<void> removeTrackAt(int index) async {
    final playlist = _playlist;
    if (playlist == null || index < 0 || index >= playlist.length) return;
    final updatedQueue = List<MediaItem>.from(queue.value)..removeAt(index);
    queue.add(updatedQueue);
    if (updatedQueue.isEmpty) {
      await stop();
      _playlist = null;
      return;
    }
    await playlist.removeAt(index);
  }

  Future<void> moveTrack(int oldIndex, int targetIndex) async {
    final playlist = _playlist;
    if (playlist == null) return;
    final updatedQueue = List<MediaItem>.from(queue.value);
    final moved = updatedQueue.removeAt(oldIndex);
    updatedQueue.insert(targetIndex, moved);
    queue.add(updatedQueue);
    await playlist.move(oldIndex, targetIndex);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= queue.value.length) return;
    await _player.seek(Duration.zero, index: index);
    await _player.play();
  }

  @override
  Future<void> skipToNext() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    } else if (_player.loopMode == LoopMode.all && queue.value.isNotEmpty) {
      await _player.seek(Duration.zero, index: 0);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final mode = switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group =>
        LoopMode.all,
    };
    await _player.setLoopMode(mode);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    await _player.setShuffleModeEnabled(enabled);
    if (enabled && queue.value.length > 1) {
      await _player.shuffle();
    }
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!_player.playing) {
      await stop();
    }
  }

  Future<void> disposeResources() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    await _player.dispose();
  }
}
