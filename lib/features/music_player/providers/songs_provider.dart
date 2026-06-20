import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

class MusiSong {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String uri; // File path, asset path, or network URL
  final int duration; // In milliseconds
  final bool isNetwork;

  MusiSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.uri,
    required this.duration,
    this.isNetwork = false,
  });

  factory MusiSong.fromSongModel(SongModel song) {
    return MusiSong(
      id: song.id.toString(),
      title: song.title.isEmpty ? 'Canción Desconocida' : song.title,
      artist: (song.artist == '<unknown>' || song.artist == null) ? 'Artista Desconocido' : song.artist!,
      album: (song.album == '<unknown>' || song.album == null) ? 'Álbum Desconocido' : song.album!,
      uri: song.uri ?? '',
      duration: song.duration ?? 0,
      isNetwork: false,
    );
  }
}

class SongsState {
  final List<MusiSong> allSongs;
  final List<MusiSong> filteredSongs;
  final bool isLoading;
  final bool hasPermission;
  final String searchQuery;

  SongsState({
    this.allSongs = const [],
    this.filteredSongs = const [],
    this.isLoading = false,
    this.hasPermission = false,
    this.searchQuery = '',
  });

  SongsState copyWith({
    List<MusiSong>? allSongs,
    List<MusiSong>? filteredSongs,
    bool? isLoading,
    bool? hasPermission,
    String? searchQuery,
  }) {
    return SongsState(
      allSongs: allSongs ?? this.allSongs,
      filteredSongs: filteredSongs ?? this.filteredSongs,
      isLoading: isLoading ?? this.isLoading,
      hasPermission: hasPermission ?? this.hasPermission,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class SongsNotifier extends StateNotifier<SongsState> {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  // Curated royalty-free tracks for demo/fallback purposes
  static final List<MusiSong> _sampleSongs = [
    MusiSong(
      id: 'mock_01',
      title: 'Aura de Cian',
      artist: 'Chill Helix',
      album: 'SoundHelix Vol. 1',
      uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
      duration: 372000,
      isNetwork: true,
    ),
    MusiSong(
      id: 'mock_02',
      title: 'Crepúsculo Violeta',
      artist: 'Master Vibe',
      album: 'SoundHelix Vol. 2',
      uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
      duration: 423000,
      isNetwork: true,
    ),
    MusiSong(
      id: 'mock_03',
      title: 'Bosques Esmeralda',
      artist: 'Forest Dreamer',
      album: 'SoundHelix Vol. 3',
      uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
      duration: 344000,
      isNetwork: true,
    ),
    MusiSong(
      id: 'mock_04',
      title: 'Cresta del Ocaso',
      artist: 'Ocaso Beats',
      album: 'SoundHelix Vol. 4',
      uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
      duration: 302000,
      isNetwork: true,
    ),
  ];

  SongsNotifier() : super(SongsState()) {
    scanSongs();
  }

  Future<void> scanSongs() async {
    state = state.copyWith(isLoading: true);
    
    // Web is always sample-only due to local storage limitations
    if (kIsWeb) {
      state = SongsState(
        allSongs: _sampleSongs,
        filteredSongs: _sampleSongs,
        isLoading: false,
        hasPermission: true,
      );
      return;
    }

    try {
      bool permissionGranted = false;
      
      if (Platform.isAndroid) {
        // Request appropriate permission depending on Android version
        // permission_handler resolves check on Android 13+ automatically if Permission.audio is requested
        final statusAudio = await Permission.audio.status;
        final statusStorage = await Permission.storage.status;
        
        if (statusAudio.isGranted || statusStorage.isGranted) {
          permissionGranted = true;
        } else {
          final reqAudio = await Permission.audio.request();
          if (reqAudio.isGranted) {
            permissionGranted = true;
          } else {
            final reqStorage = await Permission.storage.request();
            permissionGranted = reqStorage.isGranted;
          }
        }
      } else if (Platform.isIOS) {
        permissionGranted = await _audioQuery.permissionsRequest();
      } else {
        // Non-mobile platforms fallback to mock songs without permissions check
        permissionGranted = true;
      }

      if (permissionGranted) {
        // Query device local songs
        final List<SongModel> deviceSongs = await _audioQuery.querySongs(
          sortType: null,
          orderType: OrderType.ASC_OR_SMALLER,
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        );

        if (deviceSongs.isEmpty) {
          // Fallback to sample songs if no files found on device
          state = SongsState(
            allSongs: _sampleSongs,
            filteredSongs: _sampleSongs,
            isLoading: false,
            hasPermission: true,
          );
        } else {
          final musiSongs = deviceSongs.map((s) => MusiSong.fromSongModel(s)).toList();
          state = SongsState(
            allSongs: musiSongs,
            filteredSongs: musiSongs,
            isLoading: false,
            hasPermission: true,
          );
        }
      } else {
        // No permission: load sample songs
        state = SongsState(
          allSongs: _sampleSongs,
          filteredSongs: _sampleSongs,
          isLoading: false,
          hasPermission: false,
        );
      }
    } catch (_) {
      // General error fallback
      state = SongsState(
        allSongs: _sampleSongs,
        filteredSongs: _sampleSongs,
        isLoading: false,
        hasPermission: false,
      );
    }
  }

  void search(String query) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      state = state.copyWith(
        searchQuery: query,
        filteredSongs: state.allSongs,
      );
      return;
    }

    final filtered = state.allSongs.where((song) {
      final titleMatch = song.title.toLowerCase().contains(cleanQuery);
      final artistMatch = song.artist.toLowerCase().contains(cleanQuery);
      final albumMatch = song.album.toLowerCase().contains(cleanQuery);
      return titleMatch || artistMatch || albumMatch;
    }).toList();

    state = state.copyWith(
      searchQuery: query,
      filteredSongs: filtered,
    );
  }
}

final songsProvider = StateNotifierProvider<SongsNotifier, SongsState>((ref) {
  return SongsNotifier();
});
