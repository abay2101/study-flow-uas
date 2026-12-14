import 'package:flutter/material.dart';

import 'screens/main_screen.dart';
import 'services/preferences_service.dart';
import 'services/pomodoro_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A relaunched app marks the previous in-memory timer as interrupted.
  await PomodoroNotifications.instance.cancelPending();
  runApp(const StudyFlowApp());
}

class StudyFlowApp extends StatefulWidget {
  const StudyFlowApp({super.key});

  @override
  State<StudyFlowApp> createState() => _StudyFlowAppState();
}

class _StudyFlowAppState extends State<StudyFlowApp> {
  final PreferencesService _preferences = PreferencesService();

  ThemeMode _themeMode = ThemeMode.light;
  int _accentColor = PreferencesService.defaultAccentColor;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final isDark = await _preferences.getDarkMode();
      final accentColor = await _preferences.getAccentColor();

      if (!mounted) return;

      setState(() {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
        _accentColor = accentColor;
      });
    } catch (error, stackTrace) {
      debugPrint('GAGAL MEMUAT PREFERENSI: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _changeTheme(bool isDark) async {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });

    try {
      await _preferences.saveDarkMode(isDark);
    } catch (error) {
      debugPrint('GAGAL MENYIMPAN TEMA: $error');
    }
  }

  Future<void> _changeAccentColor(int colorValue) async {
    setState(() {
      _accentColor = colorValue;
    });

    try {
      await _preferences.saveAccentColor(colorValue);
    } catch (error) {
      debugPrint('GAGAL MENYIMPAN WARNA AKSEN: $error');
    }
  }

  ThemeData _buildTheme(Brightness brightness) {
    final accent = Color(_accentColor);

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
        ).copyWith(
          primary: accent,
          onPrimary: Colors.white,
          secondary: accent,
          onSecondary: Colors.white,
          tertiary: accent,
          onTertiary: Colors.white,
          surfaceTint: accent,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF7F8FC)
          : const Color(0xFF151217),
      appBarTheme: AppBarTheme(
        backgroundColor: brightness == Brightness.light
            ? const Color(0xFFF7F8FC)
            : const Color(0xFF151217),
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: accent,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? Colors.white
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: brightness == Brightness.dark
            ? const Color(0xFF30283A)
            : const Color(0xFF323232),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        actionTextColor: Color(_accentColor),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'StudyFlow',
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: _isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : MainScreen(
              isDarkMode: _themeMode == ThemeMode.dark,
              onThemeChanged: _changeTheme,
              accentColor: _accentColor,
              onAccentColorChanged: _changeAccentColor,
            ),
    );
  }
}
