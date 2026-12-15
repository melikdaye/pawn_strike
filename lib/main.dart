import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/main_menu_screen.dart';
import 'services/ad_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Support both portrait and landscape orientations on phones & tablets.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  final storageService = StorageService();
  await storageService.init();

  final adService = AdService();
  // Run UMP consent + MobileAds initialization asynchronously so startup stays snappy.
  adService.initialize();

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

class PawnStrikeApp extends StatelessWidget {
  const PawnStrikeApp({super.key});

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
