import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:musi/core/utils/glass_container.dart';
import 'package:musi/features/music_player/presentation/widgets/artwork_widget.dart';
import 'package:musi/features/music_player/presentation/widgets/theme_selector_sheet.dart';
import 'package:musi/features/music_player/providers/player_provider.dart';
import 'package:musi/features/music_player/providers/songs_provider.dart';
import 'package:musi/features/music_player/providers/theme_provider.dart';

class SongsListScreen extends ConsumerWidget {
  const SongsListScreen({super.key});

  String _formatDuration(int ms) {
    if (ms <= 0) return '0:00';
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsState = ref.watch(songsProvider);
    final playerState = ref.watch(playerProvider);
    final themeSettings = ref.watch(themeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Background gradient configuration based on selected palette
    final bgGradient = isDark 
        ? themeSettings.palette.darkGradient 
        : themeSettings.palette.lightGradient;

    return Scaffold(
      body: Stack(
        children: [
          // Aura Gradient Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: bgGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          // Subtle soft radial overlay for premium visual effect
          Positioned(
            top: -150,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: themeSettings.palette.primary.withValues(alpha: 0.15),
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Musi',
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: theme.colorScheme.onSurface,
                              letterSpacing: -1.5,
                            ),
                          ),
                          Text(
                            'Mi Música Local',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      IconButton.filledTonal(
                        onPressed: () => ThemeSelectorSheet.show(context),
                        icon: const Icon(Icons.palette_outlined),
                        tooltip: 'Personalizar tema',
                      ),
                    ],
                  ),
                ),

                // Search Box
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: TextField(
                    onChanged: (val) => ref.read(songsProvider.notifier).search(val),
                    decoration: InputDecoration(
                      hintText: 'Buscar canciones, artistas...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: isDark 
                          ? Colors.white.withValues(alpha: 0.06) 
                          : Colors.black.withValues(alpha: 0.04),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Permission warning if storage permission is missing
                if (!songsState.hasPermission)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 6.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.amber),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Sin permisos de almacenamiento. Mostrando canciones demo.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark ? Colors.amber[200] : Colors.amber[900],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref.read(songsProvider.notifier).scanSongs(),
                            child: const Text('Permitir'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Songs List
                Expanded(
                  child: songsState.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : songsState.filteredSongs.isEmpty
                          ? Center(
                              child: Text(
                                'No se encontraron canciones',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                            )
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(left: 20, right: 20, top: 8, bottom: 100),
                              itemCount: songsState.filteredSongs.length,
                              itemBuilder: (context, index) {
                                final song = songsState.filteredSongs[index];
                                final isCurrent = playerState.currentSong?.id == song.id;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? theme.colorScheme.primary.withValues(alpha: 0.08)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: ListTile(
                                      onTap: () {
                                        ref.read(playerProvider.notifier).playSong(
                                              songsState.filteredSongs,
                                              song,
                                            );
                                      },
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 4),
                                      leading: ArtworkWidget(
                                        song: song,
                                        size: 48,
                                        borderRadius: 12,
                                        showShadow: false,
                                      ),
                                      title: Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: isCurrent
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      subtitle: Text(
                                        song.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.55),
                                        ),
                                      ),
                                      trailing: Text(
                                        _formatDuration(song.duration),
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.4),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),

          // Glassmorphic Mini Player
          if (playerState.currentSong != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: GestureDetector(
                onTap: () => context.push('/player'),
                child: GlassContainer(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'artwork_${playerState.currentSong!.id}',
                              child: ArtworkWidget(
                                song: playerState.currentSong!,
                                size: 48,
                                borderRadius: 12,
                                showShadow: true,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    playerState.currentSong!.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    playerState.currentSong!.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (playerState.isPlaying) {
                                  ref.read(playerProvider.notifier).pause();
                                } else {
                                  ref.read(playerProvider.notifier).play();
                                }
                              },
                              icon: Icon(
                                playerState.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 28,
                              ),
                            ),
                            IconButton(
                              onPressed: () => ref.read(playerProvider.notifier).next(),
                              icon: const Icon(Icons.skip_next_rounded, size: 28),
                            ),
                          ],
                        ),
                      ),
                      // Play Progress Bar
                      if (playerState.duration > Duration.zero)
                        LinearProgressIndicator(
                          value: playerState.position.inMilliseconds /
                              playerState.duration.inMilliseconds,
                          minHeight: 3,
                          backgroundColor: Colors.transparent,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
