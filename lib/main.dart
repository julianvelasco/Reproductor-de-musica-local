import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musi/core/router/app_router.dart';
import 'package:musi/core/theme/app_theme.dart';
import 'package:musi/features/music_player/providers/theme_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MusiApp()));
}

class MusiApp extends ConsumerWidget {
  const MusiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeSettings = ref.watch(themeProvider);

    return MaterialApp.router(
      title: 'Musi',
      theme: AppTheme.generate(Brightness.light, themeSettings.palette),
      darkTheme: AppTheme.generate(Brightness.dark, themeSettings.palette),
      themeMode: themeSettings.themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
