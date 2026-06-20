import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:musi/core/utils/glass_container.dart';
import 'package:musi/features/music_player/presentation/widgets/artwork_widget.dart';
import 'package:musi/features/music_player/presentation/widgets/theme_selector_sheet.dart';
import 'package:musi/features/music_player/providers/player_provider.dart';
import 'package:musi/features/music_player/providers/theme_provider.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(playerProvider);
    final themeSettings = ref.watch(themeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Standard safety fallback if page is opened with no active song
    if (playerState.currentSong == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final song = playerState.currentSong!;
    
    // Background gradient configuration
    final bgGradient = isDark 
        ? themeSettings.palette.darkGradient 
        : themeSettings.palette.lightGradient;

    // Formatted times
    final currentPosStr = _formatDuration(playerState.position);
    final totalDurStr = _formatDuration(playerState.duration);

    // Dynamic scale factor for album art when playing vs paused
    final double artScale = playerState.isPlaying ? 1.0 : 0.92;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Reproduciendo',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => ThemeSelectorSheet.show(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Aura Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: bgGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          // Large blurred glowing aura circle in the center
          Center(
            child: AnimatedContainer(
              duration: const Duration(seconds: 2),
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: themeSettings.palette.primary.withValues(
                  alpha: playerState.isPlaying ? 0.25 : 0.12,
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Hero Album Artwork with dynamic scale animations
                  AnimatedScale(
                    scale: artScale,
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutBack,
                    child: Center(
                      child: Hero(
                        tag: 'artwork_${song.id}',
                        child: ArtworkWidget(
                          song: song,
                          size: MediaQuery.of(context).size.width * 0.72,
                          borderRadius: 32.0,
                          showShadow: true,
                        ),
                      ),
                    ),
                  ),

                  // Metadata & Controls Panel (Glassmorphic Card)
                  GlassContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title & Artist
                        Text(
                          song.title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          song.artist,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Progress Slider
                        if (playerState.duration > Duration.zero) ...[
                          Slider(
                            value: playerState.position.inMilliseconds.toDouble().clamp(
                              0.0,
                              playerState.duration.inMilliseconds.toDouble(),
                            ),
                            min: 0.0,
                            max: playerState.duration.inMilliseconds.toDouble(),
                            onChanged: (double val) {
                              ref.read(playerProvider.notifier).seek(
                                    Duration(milliseconds: val.toInt()),
                                  );
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  currentPosStr,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                                ),
                                Text(
                                  totalDurStr,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),

                        // Playback Controls Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Shuffle Button
                            IconButton(
                              onPressed: () => ref.read(playerProvider.notifier).toggleShuffle(),
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: playerState.isShuffle
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                              ),
                            ),
                            
                            // Previous Button
                            IconButton(
                              onPressed: () => ref.read(playerProvider.notifier).previous(),
                              icon: const Icon(Icons.skip_previous_rounded, size: 32),
                            ),
                            
                            // Play / Pause Circle Button
                            GestureDetector(
                              onTap: () {
                                if (playerState.isPlaying) {
                                  ref.read(playerProvider.notifier).pause();
                                } else {
                                  ref.read(playerProvider.notifier).play();
                                }
                              },
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.colorScheme.primary,
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                      spreadRadius: 2,
                                    )
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    playerState.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 38,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                            
                            // Next Button
                            IconButton(
                              onPressed: () => ref.read(playerProvider.notifier).next(),
                              icon: const Icon(Icons.skip_next_rounded, size: 32),
                            ),
                            
                            // Repeat Button
                            IconButton(
                              onPressed: () => ref.read(playerProvider.notifier).toggleRepeat(),
                              icon: Icon(
                                playerState.loopMode == LoopMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: playerState.loopMode != LoopMode.off
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
