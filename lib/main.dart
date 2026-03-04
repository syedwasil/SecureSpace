import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'dart:async';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/lock_screen.dart';
import 'services/app_lock_service.dart';

List<CameraDescription> cameras = [];
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    cameras = await availableCameras();
  } catch (e) {
    debugPrint('Camera initialization error: $e');
  }

  // Enforce portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // System UI styling
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0A0F),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const SecureSpaceApp());
}

class SecureSpaceApp extends StatefulWidget {
  const SecureSpaceApp({super.key});

  @override
  State<SecureSpaceApp> createState() => _SecureSpaceAppState();
}

class _SecureSpaceAppState extends State<SecureSpaceApp>
    with WidgetsBindingObserver {
  final AppLockService _appLock = AppLockService();
  Timer? _monitorTimer;
  String? _lastLockedPackage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startAppLockMonitor();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _monitorTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAppLockMonitor();
    } else {
      _monitorTimer?.cancel();
    }
  }

  void _startAppLockMonitor() {
    _monitorTimer?.cancel();
    // Check every 2 seconds for locked apps in foreground
    _monitorTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      final hasPerm = await _appLock.checkPermission();
      if (!hasPerm) return;

      final currentPackage = await _appLock.getActiveAppPackage();
      if (currentPackage == null) return;

      final lockedApps = await _appLock.getLockedApps();
      if (lockedApps.contains(currentPackage)) {
        // If it's a different locked app or we just detected it
        if (_lastLockedPackage != currentPackage) {
          _lastLockedPackage = currentPackage;
          _showLockOverlay();
        }
      } else {
        _lastLockedPackage = null;
      }
    });
  }

  void _showLockOverlay() {
    // Navigate to lock screen if we're not already there
    // This assumes the app can bring itself to foreground or host the lock screen
    // Note: On Android, this usually requires "Display over other apps" permission
    // For this implementation, we ensure the SecureSpace lock screen is ready.
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const LockScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SecureSpace',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
