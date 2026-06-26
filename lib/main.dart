import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/category_provider.dart';
import 'providers/settings_provider.dart';
import 'services/notification_service.dart';
import 'views/auth/splash_screen.dart';
import 'theme/app_theme.dart';

/// Global notification plugin instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Firebase already initialized by a plugin — safe to ignore
  }
  // Initialize timezone data for scheduled notifications
  tzdata.initializeTimeZones();

  // Initialize local notifications
  await NotificationService.initialize(flutterLocalNotificationsPlugin);

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set transparent status bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const SmartExpenseTrackerApp());
}

class SmartExpenseTrackerApp extends StatelessWidget {
  const SmartExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Auth provider - manages user authentication state
        ChangeNotifierProvider(create: (_) => AuthProvider()),

        // Settings provider - manages app settings (currency, theme, etc.)
        ChangeNotifierProvider(create: (_) => SettingsProvider()),

        // Theme provider - manages dark/light mode
        ChangeNotifierProvider(create: (_) => ThemeProvider()),

        // Category provider - manages expense categories
        ChangeNotifierProvider(create: (_) => CategoryProvider()),

        // Expense provider - depends on auth for userId scoping
        ChangeNotifierProxyProvider<AuthProvider, ExpenseProvider>(
          create: (ctx) => ExpenseProvider(),
          update: (ctx, auth, previous) =>
              previous!..updateUser(auth.currentUser?.uid),
        ),

        // Budget provider - depends on auth for userId scoping
        ChangeNotifierProxyProvider<AuthProvider, BudgetProvider>(
          create: (ctx) => BudgetProvider(),
          update: (ctx, auth, previous) =>
              previous!..updateUser(auth.currentUser?.uid),
        ),
      ],
      child: Consumer2<ThemeProvider, SettingsProvider>(
        builder: (context, themeProvider, settingsProvider, _) {
          return MaterialApp(
            title: 'Smart Expense Tracker',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
