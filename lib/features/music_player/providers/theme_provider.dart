import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppPalette {
  neonPurple(
    name: 'Púrpura Neón',
    primary: Color(0xFF7C3AED),
    secondary: Color(0xFFD946EF),
    darkGradient: [Color(0xFF0F0B26), Color(0xFF2E1065), Color(0xFF4C1D95)],
    lightGradient: [Color(0xFFFAF5FF), Color(0xFFF3E8FF), Color(0xFFE9D5FF)],
  ),
  cyanAura(
    name: 'Cian Aura',
    primary: Color(0xFF06B6D4),
    secondary: Color(0xFF0EA5E9),
    darkGradient: [Color(0xFF081C24), Color(0xFF083344), Color(0xFF0F766E)],
    lightGradient: [Color(0xFFECFEFF), Color(0xFFCFFAFE), Color(0xFF95F2F9)],
  ),
  emerald(
    name: 'Esmeralda',
    primary: Color(0xFF10B981),
    secondary: Color(0xFF059669),
    darkGradient: [Color(0xFF022C22), Color(0xFF064E3B), Color(0xFF065F46)],
    lightGradient: [Color(0xFFECFDF5), Color(0xFFD1FAE5), Color(0xFFA7F3D0)],
  ),
  ocaso(
    name: 'Ocaso',
    primary: Color(0xFFF43F5E),
    secondary: Color(0xFFF97316),
    darkGradient: [Color(0xFF270510), Color(0xFF4C0519), Color(0xFF881337)],
    lightGradient: [Color(0xFFFFF1F2), Color(0xFFFFE4E6), Color(0xFFFECDD3)],
  );

  final String name;
  final Color primary;
  final Color secondary;
  final List<Color> darkGradient;
  final List<Color> lightGradient;

  const AppPalette({
    required this.name,
    required this.primary,
    required this.secondary,
    required this.darkGradient,
    required this.lightGradient,
  });
}

class ThemeSettings {
  final ThemeMode themeMode;
  final AppPalette palette;

  const ThemeSettings({
    required this.themeMode,
    required this.palette,
  });

  ThemeSettings copyWith({
    ThemeMode? themeMode,
    AppPalette? palette,
  }) {
    return ThemeSettings(
      themeMode: themeMode ?? this.themeMode,
      palette: palette ?? this.palette,
    );
  }
}

class ThemeNotifier extends StateNotifier<ThemeSettings> {
  static const _themeModeKey = 'musi_theme_mode';
  static const _paletteKey = 'musi_theme_palette';

  ThemeNotifier()
      : super(const ThemeSettings(
          themeMode: ThemeMode.dark,
          palette: AppPalette.neonPurple,
        )) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeIndex = prefs.getInt(_themeModeKey);
      final paletteIndex = prefs.getInt(_paletteKey);

      ThemeMode mode = ThemeMode.dark;
      if (modeIndex != null) {
        mode = ThemeMode.values[modeIndex];
      }

      AppPalette palette = AppPalette.neonPurple;
      if (paletteIndex != null && paletteIndex < AppPalette.values.length) {
        palette = AppPalette.values[paletteIndex];
      }

      state = ThemeSettings(themeMode: mode, palette: palette);
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeModeKey, mode.index);
  }

  Future<void> setPalette(AppPalette palette) async {
    state = state.copyWith(palette: palette);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_paletteKey, palette.index);
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeSettings>((ref) {
  return ThemeNotifier();
});
