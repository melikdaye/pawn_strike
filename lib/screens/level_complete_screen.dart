import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/game_engine.dart';
import '../l10n/app_strings.dart';
import '../models/chess_piece.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';
import 'main_menu_screen.dart';

class LevelCompleteScreen extends StatefulWidget {
  const LevelCompleteScreen({super.key, required this.engine});

  final GameEngine engine;

  @override
  State<LevelCompleteScreen> createState() => _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends State<LevelCompleteScreen> {
  bool _bonusClaimed = false;

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<StorageService>();
    final adService = context.watch<AdService>();
    final strings = AppStrings.resolve(
      storage.languageCode,
      Localizations.localeOf(context),
    );

    final engine = widget.engine;
    final nextTier = PieceTier.nextTierAfter(engine.tier);
    final isDaily = engine.mode == GameMode.daily;
    final showBonusAdButton = !isDaily &&
        !_bonusClaimed &&
        engine.movesLeft <= 12 &&
        adService.isRewardedAdReady;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0B1120), Color(0xFF132238)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppTheme.gold,
                        size: 64,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isDaily
                            ? strings.dailyCompleteTitle
                            : strings.levelComplete(engine.level),
                        textAlign: TextAlign.center,
                        style: AppTheme.displayTitle(size: 26),
                      ),
                      const SizedBox(height: 20),

                      // Stats card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _StatColumn(
                              label: strings.moves,
                              value: '${engine.movesLeft}',
                              color: AppTheme.gold,
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: AppTheme.borderSubtle,
                            ),
                            _StatColumn(
                              label: strings.kingsCaptured,
                              value: '${engine.totalKingsFound}',
                              color: AppTheme.emerald,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Progression card (safe at max Queen tier — fixes v1 RangeError)
                      if (!isDaily)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.bgSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: nextTier != null
                              ? _NextPieceProgress(
                                  strings: strings,
                                  currentKings: engine.totalKingsFound,
                                  currentTier: engine.tier,
                                  nextTier: nextTier,
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      engine.tier.assetPath,
                                      width: 28,
                                      height: 28,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      strings.masterRank,
                                      style: const TextStyle(
                                        color: AppTheme.goldLight,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                        ),

                      if (showBonusAdButton) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.goldLight,
                            side: const BorderSide(color: AppTheme.gold),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            AudioService.instance.playButton();
                            adService.showRewardedAd(
                              onRewardEarned: () {
                                if (!mounted) return;
                                setState(() {
                                  engine.grantExtraMoves(5);
                                  _bonusClaimed = true;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(strings.bonusEarned)),
                                );
                              },
                              onUnavailable: () {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(strings.adNotReady)),
                                );
                              },
                            );
                          },
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: Text(
                            strings.watchAdBonus,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),

                      if (!isDaily)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.gold,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            AudioService.instance.playButton();
                            engine.startNextLevel();
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => GameScreen(
                                  mode: GameMode.classic,
                                  existingEngine: engine,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(
                            strings.nextLevel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () {
                          AudioService.instance.playButton();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const MainMenuScreen(),
                            ),
                          );
                        },
                        child: Text(
                          strings.mainMenu,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white60),
        ),
      ],
    );
  }
}

class _NextPieceProgress extends StatelessWidget {
  const _NextPieceProgress({
    required this.strings,
    required this.currentKings,
    required this.currentTier,
    required this.nextTier,
  });

  final AppStrings strings;
  final int currentKings;
  final PieceTier currentTier;
  final PieceTier nextTier;

  @override
  Widget build(BuildContext context) {
    final span = (nextTier.minTotalKings - currentTier.minTotalKings)
        .clamp(1, 999);
    final progress =
        ((currentKings - currentTier.minTotalKings) / span).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Image.asset(nextTier.assetPath, width: 28, height: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${strings.nextUnlock}: ${strings.pieceName(nextTier.piece)} (${nextTier.gridSize}×${nextTier.gridSize})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              '$currentKings / ${nextTier.minTotalKings}',
              style: const TextStyle(
                color: AppTheme.gold,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppTheme.bgDeep,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold),
          ),
        ),
      ],
    );
  }
}
