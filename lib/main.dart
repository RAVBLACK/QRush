import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'screens/home_screen.dart';
import 'services/database_service.dart';
import 'theme/app_palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  await DatabaseService.instance.database;
  runApp(const QrCheckInApp());
}

class QrCheckInApp extends StatelessWidget {
  const QrCheckInApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppPalette.accent,
        onPrimary: AppPalette.textPrimary,
        secondary: AppPalette.accent2,
        onSecondary: AppPalette.textPrimary,
        error: AppPalette.accent,
        onError: AppPalette.textPrimary,
        surface: AppPalette.card,
        onSurface: AppPalette.textPrimary,
      ),
      scaffoldBackgroundColor: AppPalette.bgTop,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppPalette.textPrimary,
        elevation: 0,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: AppPalette.textPrimary),
        titleMedium: TextStyle(color: AppPalette.textPrimary),
        bodyLarge: TextStyle(color: AppPalette.textPrimary),
        bodyMedium: TextStyle(color: AppPalette.textSecondary),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );

    return MaterialApp(
      title: 'QRush',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const HomeScreen(),
    );
  }
}
