import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/welcome_screen.dart';
import 'services/lessons_repository.dart';
import 'services/progress_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progressService = await ProgressService.create();
  runApp(TarikhGoApp(progressService: progressService));
}

class TarikhGoApp extends StatefulWidget {
  const TarikhGoApp({
    super.key,
    this.repository,
    this.progressService,
  });

  final LessonsRepository? repository;
  final ProgressService? progressService;

  @override
  State<TarikhGoApp> createState() => _TarikhGoAppState();
}

class _TarikhGoAppState extends State<TarikhGoApp> {
  late final ThemeController _themeController;
  ProgressService? _progressService;

  @override
  void initState() {
    super.initState();
    _progressService = widget.progressService;
    _themeController = ThemeController(
      (_progressService?.isDarkMode() ?? false)
          ? ThemeMode.dark
          : ThemeMode.light,
    );
    _themeController.addListener(_onThemeChanged);

    if (_progressService == null) {
      _loadSavedTheme();
    }
  }

  Future<void> _loadSavedTheme() async {
    final progress = await ProgressService.create();
    if (!mounted) return;
    _progressService = progress;
    _themeController.setMode(
      progress.isDarkMode() ? ThemeMode.dark : ThemeMode.light,
    );
  }

  void _onThemeChanged() {
    final isDark = _themeController.isDark;
    _progressService?.setDarkMode(isDark);
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor:
            isDark ? AppColors.darkBackground : AppColors.background,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _themeController,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: _themeController,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'تاريخ غو - TarikhGo',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            locale: AppTheme.locale,
            supportedLocales: const [
              AppTheme.locale,
              Locale('ar'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              return RtlAppWrapper(child: child ?? const SizedBox.shrink());
            },
            home: WelcomeScreen(
              repository: widget.repository,
              progressService: widget.progressService,
            ),
          );
        },
      ),
    );
  }
}
