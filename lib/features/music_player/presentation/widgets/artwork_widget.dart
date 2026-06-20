import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:musi/features/music_player/providers/songs_provider.dart';

class ArtworkWidget extends StatelessWidget {
  final MusiSong song;
  final double size;
  final double borderRadius;
  final bool showShadow;

  const ArtworkWidget({
    super.key,
    required this.song,
    required this.size,
    this.borderRadius = 24.0,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Dynamic gradient based on active theme colors
    final fallbackWidget = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: size * 0.15,
                  offset: Offset(0, size * 0.08),
                  spreadRadius: 2,
                )
              ]
            : null,
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          size: size * 0.45,
          color: Colors.white,
        ),
      ),
    );

    // If it's a mock network song, render fallback
    if (song.isNetwork) {
      return fallbackWidget;
    }

    // Attempt to parse ID and query artwork from local metadata
    final songId = int.tryParse(song.id);
    if (songId == null) {
      return fallbackWidget;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                )
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: QueryArtworkWidget(
          id: songId,
          type: ArtworkType.AUDIO,
          artworkBorder: BorderRadius.circular(borderRadius),
          artworkWidth: size,
          artworkHeight: size,
          artworkFit: BoxFit.cover,
          nullArtworkWidget: fallbackWidget,
          keepOldArtwork: true,
        ),
      ),
    );
  }
}
