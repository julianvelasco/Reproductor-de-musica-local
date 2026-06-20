import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:musi/features/music_player/providers/songs_provider.dart';

class PlayerState {
  final MusiSong? currentSong;
  final bool isPlaying;
  final List<MusiSong> playlist;
  final int? currentIndex;
  final Duration position;
  final Duration duration;
  final bool isShuffle;
  final LoopMode loopMode;

  PlayerState({
    this.currentSong,
    this.isPlaying = false,
    this.playlist = const [],
    this.currentIndex,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isShuffle = false,
    this.loopMode = LoopMode.off,
  });

  PlayerState copyWith({
    MusiSong? currentSong,
    bool? isPlaying,
    List<MusiSong>? playlist,
    int? currentIndex,
    Duration? position,
    Duration? duration,
    bool? isShuffle,
    LoopMode? loopMode,
    bool forceClearSong = false,
  }) {
    return PlayerState(
      currentSong: forceClearSong ? null : (currentSong ?? this.currentSong),
      isPlaying: isPlaying ?? this.isPlaying,
      playlist: playlist ?? this.playlist,
      currentIndex: currentIndex ?? this.currentIndex,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffle: isShuffle ?? this.isShuffle,
      loopMode: loopMode ?? this.loopMode,
    );
  }
}

class PlayerNotifier extends StateNotifier<PlayerState> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _currentIndexSub;

  PlayerNotifier() : super(PlayerState()) {
    _initStreams();
  }

  void _initStreams() {
    _playerStateSub = _audioPlayer.playerStateStream.listen((state) {
      this.state = this.state.copyWith(
            isPlaying: state.playing,
          );
    });

    _positionSub = _audioPlayer.positionStream.listen((pos) {
      this.state = this.state.copyWith(position: pos);
    });

    _durationSub = _audioPlayer.durationStream.listen((dur) {
      this.state = this.state.copyWith(duration: dur ?? Duration.zero);
    });

    _currentIndexSub = _audioPlayer.currentIndexStream.listen((index) {
      if (index != null && index < state.playlist.length) {
        this.state = this.state.copyWith(
              currentIndex: index,
              currentSong: state.playlist[index],
            );
      }
    });
  }

  Future<void> setPlaylist(List<MusiSong> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;

    try {
      state = state.copyWith(playlist: songs, currentIndex: initialIndex);

      final concatenatingSource = ConcatenatingAudioSource(
        children: songs.map((s) {
          return AudioSource.uri(Uri.parse(s.uri));
        }).toList(),
      );

      await _audioPlayer.setAudioSource(
        concatenatingSource,
        initialIndex: initialIndex,
      );
      
      // Sync immediately in case currentIndexStream delays
      state = state.copyWith(
        currentSong: songs[initialIndex],
        currentIndex: initialIndex,
      );
    } catch (_) {}
  }

  Future<void> playSong(List<MusiSong> contextPlaylist, MusiSong song) async {
    final idx = contextPlaylist.indexWhere((s) => s.id == song.id);
    final targetIndex = idx != -1 ? idx : 0;

    // Only rebuild playlist source if it has changed
    final isSamePlaylist = state.playlist.length == contextPlaylist.length &&
        state.playlist.isNotEmpty &&
        state.playlist.first.id == contextPlaylist.first.id &&
        state.playlist.last.id == contextPlaylist.last.id;

    if (!isSamePlaylist) {
      await setPlaylist(contextPlaylist, initialIndex: targetIndex);
    } else {
      await _audioPlayer.seek(Duration.zero, index: targetIndex);
    }

    play();
  }

  void play() => _audioPlayer.play();

  void pause() => _audioPlayer.pause();

  void seek(Duration pos) => _audioPlayer.seek(pos);

  void next() {
    if (_audioPlayer.hasNext) {
      _audioPlayer.seekToNext();
    } else if (state.loopMode == LoopMode.all && state.playlist.isNotEmpty) {
      // Manually wrap to start if at end and repeat all is on
      _audioPlayer.seek(Duration.zero, index: 0);
    }
  }

  void previous() {
    if (_audioPlayer.hasPrevious) {
      _audioPlayer.seekToPrevious();
    }
  }

  Future<void> toggleShuffle() async {
    final newShuffle = !state.isShuffle;
    state = state.copyWith(isShuffle: newShuffle);
    await _audioPlayer.setShuffleModeEnabled(newShuffle);
  }

  Future<void> toggleRepeat() async {
    LoopMode newMode;
    switch (state.loopMode) {
      case LoopMode.off:
        newMode = LoopMode.all;
        break;
      case LoopMode.all:
        newMode = LoopMode.one;
        break;
      case LoopMode.one:
        newMode = LoopMode.off;
        break;
    }
    state = state.copyWith(loopMode: newMode);
    await _audioPlayer.setLoopMode(newMode);
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _currentIndexSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}

final playerProvider = StateNotifierProvider<PlayerNotifier, PlayerState>((ref) {
  return PlayerNotifier();
});
