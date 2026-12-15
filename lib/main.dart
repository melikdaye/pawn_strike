import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/main_menu_screen.dart';
import 'services/ad_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint('Uncaught platform error: $error\n$stack');
    }
    return true;
  };

  // Support both portrait and landscape orientations on phones & tablets.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  final storageService = StorageService();
  try {
    await storageService.init();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('StorageService init error: $e');
    }
  }

  final adService = AdService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<StorageService>.value(value: storageService),
        ChangeNotifierProvider<AdService>.value(value: adService),
      ],
      child: const PawnStrikeApp(),
    ),
  );
}

class PawnStrikeApp extends StatefulWidget {
  const PawnStrikeApp({super.key});

  @override
  State<PawnStrikeApp> createState() => _PawnStrikeAppState();
}

class _PawnStrikeAppState extends State<PawnStrikeApp> {
  @override
  void initState() {
    super.initState();
    // Initialize UMP consent + MobileAds AFTER the first frame so Android
    // Activity is guaranteed to be attached.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        context.read<AdService>().initialize();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pawn Strike',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: const MainMenuScreen(),
    );
  }
}
