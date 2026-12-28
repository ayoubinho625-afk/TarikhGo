import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/welcome_screen.dart';
import 'services/lessons_repository.dart';
import 'services/progress_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const TarikhGoApp());
}

class TarikhGoApp extends StatelessWidget {
  const TarikhGoApp({super.key, this.repository, this.progressService});

  final LessonsRepository? repository;
  final ProgressService? progressService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تاريخ غو - TarikhGo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: AppTheme.locale,
      supportedLocales: const [AppTheme.locale, Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return RtlAppWrapper(child: child ?? const SizedBox.shrink());
      },
      home: WelcomeScreen(
        repository: repository,
        progressService: progressService,
      ),
    );
  }
}
