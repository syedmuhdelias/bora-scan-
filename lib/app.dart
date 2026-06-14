import 'package:borascan/screens/app_lock_screen.dart';
import 'package:borascan/screens/splash_screen.dart';
import 'package:borascan/services/security_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:flutter/material.dart';

class BoraScanApp extends StatefulWidget {
  const BoraScanApp({super.key});

  @override
  State<BoraScanApp> createState() => _BoraScanAppState();
}

class _BoraScanAppState extends State<BoraScanApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final SecurityService _security = SecurityService.instance;
  bool _showingLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!_security.isAppLockEnabled || !_security.requireAuthOnOpen) return;
    _presentLockIfNeeded();
  }

  void _presentLockIfNeeded() {
    if (_showingLock) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    final route = ModalRoute.of(navigator.context);
    if (route?.settings.name == AppLockScreen.routeName) return;
    _showingLock = true;
    navigator
        .push(
          MaterialPageRoute(
            settings: const RouteSettings(name: AppLockScreen.routeName),
            builder: (_) => AppLockScreen(
              onUnlocked: () => _showingLock = false,
            ),
          ),
        )
        .then((_) => _showingLock = false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      brightness: Brightness.light,
    );
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF5FAFC),
        cardTheme: const CardThemeData(
          elevation: 0.8,
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
