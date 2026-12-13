import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/timetable/schedule_page.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Older versions required a fixed brightness. Start with the system setting.
  static const _themeKey = 'campus_theme_mode';
  static final _light = campusTheme(Brightness.light);
  static final _dark = campusTheme(Brightness.dark);
  ThemeMode? _mode;

  @override
  void initState() {
    super.initState();
    _restoreTheme();
  }

  Future<void> _restoreTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (mounted && _mode == null) {
      setState(
        () => _mode = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system,
      );
    }
  }

  Future<void> _setTheme(ThemeMode next) async {
    setState(() => _mode = next);
    final prefs = await SharedPreferences.getInstance();
    if (_mode == next) await prefs.setString(_themeKey, next.name);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '课程助手',
      theme: _light,
      darkTheme: _dark,
      themeMode: _mode ?? ThemeMode.system,
      home: SchedulePage(onThemeChanged: _setTheme),
    );
  }
}
