import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ui/themes/app_themes.dart';

export '../ui/themes/app_themes.dart';

final themeProvider =
    StateNotifierProvider<ThemeNotifier, AppThemeMode>((ref) {
  return ThemeNotifier();
});

final currentThemeProvider = Provider<AppThemeColors>((ref) {
  return AppThemes.get(ref.watch(themeProvider));
});

class ThemeNotifier extends StateNotifier<AppThemeMode> {
  ThemeNotifier() : super(AppThemeMode.dark) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('app_theme_id') ?? 'dark';
    state = AppThemes.modeFromId(id);
  }

  Future<void> setTheme(AppThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme_id', AppThemes.get(mode).id);
    state = mode;
  }
}
