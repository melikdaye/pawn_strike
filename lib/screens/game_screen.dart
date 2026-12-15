import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/game_engine.dart';
import '../l10n/app_strings.dart';
import '../models/chess_piece.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tutorial_dialog.dart';
import 'game_over_screen.dart';
import 'level_complete_screen.dart';
import 'main_menu_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.mode,
    this.existingEngine,
  });

  final GameMode mode;
  final GameEngine? existingEngine;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameEngine _engine;
  String? _floatingFeedback;
  Color _feedbackColor = AppTheme.emerald;
  bool _isTransitioning = false;

  @override
  void initState() {
    super.initState();
    _engine = widget.existingEngine ??
        (widget.mode == GameMode.daily
            ? GameEngine.daily(DateTime.now())
            : GameEngine(mode: GameMode.classic));

    AudioService.instance.playStart();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final adService = context.read<AdService>();
      adService.loadInterstitialAd();
      adService.loadRewardedAd();

      final storage = context.read<StorageService>();
      if (!storage.tutorialSeen) {
        storage.markTutorialSeen();
        final strings = AppStrings.resolve(
          storage.languageCode,
          Localizations.localeOf(context),
        );
        showDialog(
          context: context,
          builder: (_) => TutorialDialog(strings: strings),
        );
      }
    });
  }

  void _handleTileTap(int index, AppStrings strings) {
    if (_isTransitioning) return;

    final result = _engine.applyMove(index);
    if (result.outcome == MoveOutcome.invalid) return;

    switch (result.outcome) {
      case MoveOutcome.foundKing:
        AudioService.instance.playFoundKing();
        final comboText = result.combo >= 2
            ? ' • ${strings.comboLabel} x${result.combo}!'
            : '';
        setState(() {
          _floatingFeedback = '+${result.movesDelta} ${strings.moves}$comboText';
          _feedbackColor = AppTheme.emerald;
        });
        break;

      case MoveOutcome.levelCleared:
        AudioService.instance.playNextLevel();
        _isTransitioning = true;
        setState(() {
          _floatingFeedback = '+${result.movesDelta} ${strings.moves}!';
          _feedbackColor = AppTheme.gold;
        });
        _onLevelCleared();
        break;

      case MoveOutcome.missed:
        AudioService.instance.playMove();
        setState(() {
          _floatingFeedback = null;
        });
        break;

      case MoveOutcome.outOfMoves:
        AudioService.instance.playGameOver();
        _isTransitioning = true;
        setState(() {
          _floatingFeedback = null;
        });
        _onOutOfMoves(strings);
        break;

      case MoveOutcome.invalid:
        break;
    }
  }

  Future<void> _onLevelCleared() async {
    final storage = context.read<StorageService>();
    if (_engine.mode == GameMode.classic) {
      await storage.updateHighScore(_engine.totalKingsFound, _engine.level);
    } else {
      final now = DateTime.now();
      final today = GameEngine.formatDateKey(now);
      final yesterday =
          GameEngine.formatDateKey(now.subtract(const Duration(days: 1)));
      await storage.markDailyCompleted(today, yesterday);
    }

    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LevelCompleteScreen(engine: _engine),
      ),
    );
  }

  Future<void> _onOutOfMoves(AppStrings strings) async {
    final adService = context.read<AdService>();
    final canOfferSecondChance = _engine.mode == GameMode.classic &&
        !_engine.secondChanceUsed &&
        adService.isRewardedAdReady;

    if (canOfferSecondChance) {
      final wantsAd = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.bolt_rounded, color: AppTheme.gold),
              const SizedBox(width: 8),
              Expanded(child: Text(strings.outOfMovesTitle)),
            ],
          ),
          content: Text(
            strings.secondChanceBody,
            style: const TextStyle(color: Colors.white70, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(strings.finishRun),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(strings.watchAdContinue),
            ),
          ],
        ),
      );

      if (!mounted) return;

      if (wantsAd == true) {
        adService.showRewardedAd(
          onRewardEarned: () {
            if (!mounted) return;
            setState(() {
              _engine.grantExtraMoves(8, markSecondChance: true);
              _isTransitioning = false;
              _floatingFeedback = '+8 ${strings.moves}!';
              _feedbackColor = AppTheme.gold;
            });
          },
          onClosed: () {
            if (!mounted) return;
            if (_engine.movesLeft <= 0) {
              _goToGameOver();
            }
          },
          onUnavailable: () {
            if (!mounted) return;
            _goToGameOver();
          },
        );
        return;
      }
    }

    await _goToGameOver();
  }

  Future<void> _goToGameOver() async {
    final storage = context.read<StorageService>();
    final previousBest = storage.highScore;
    if (_engine.mode == GameMode.classic) {
      await storage.updateHighScore(_engine.totalKingsFound, _engine.level);
    }
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameOverScreen(
          level: _engine.level,
          totalKings: _engine.totalKingsFound,
          mode: _engine.mode,
          isNewRecord: _engine.mode == GameMode.classic &&
              _engine.totalKingsFound > previousBest &&
              _engine.totalKingsFound > 0,
        ),
      ),
    );
  }

  Future<void> _confirmExit(AppStrings strings) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.exitTitle),
        content: Text(
          strings.exitBody,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirmExit),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainMenuScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<StorageService>();
    final strings = AppStrings.resolve(
      storage.languageCode,
      Localizations.localeOf(context),
    );
    final validMoves = _engine.validMoves();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit(strings);
        }
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0B1120), Color(0xFF131F36)],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight &&
                        constraints.maxWidth > 620;

                if (isLandscape) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 260,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _TopBar(
                                strings: strings,
                                engine: _engine,
                                onBack: () => _confirmExit(strings),
                                onHelp: () => showDialog(
                                  context: context,
                                  builder: (_) =>
                                      TutorialDialog(strings: strings),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _HudStatsPanel(
                                engine: _engine,
                                strings: strings,
                              ),
                              const Spacer(),
                              _PieceInfoCard(
                                engine: _engine,
                                strings: strings,
                                feedback: _floatingFeedback,
                                feedbackColor: _feedbackColor,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Center(
                            child: _ChessBoard(
                              engine: _engine,
                              validMoves: validMoves,
                              onTileTap: (i) => _handleTileTap(i, strings),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Portrait layout
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      _TopBar(
                        strings: strings,
                        engine: _engine,
                        onBack: () => _confirmExit(strings),
                        onHelp: () => showDialog(
                          context: context,
                          builder: (_) => TutorialDialog(strings: strings),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _HudStatsPanel(engine: _engine, strings: strings),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Center(
                          child: _ChessBoard(
                            engine: _engine,
                            validMoves: validMoves,
                            onTileTap: (i) => _handleTileTap(i, strings),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PieceInfoCard(
                        engine: _engine,
                        strings: strings,
                        feedback: _floatingFeedback,
                        feedbackColor: _feedbackColor,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.strings,
    required this.engine,
    required this.onBack,
    required this.onHelp,
  });

  final AppStrings strings;
  final GameEngine engine;
  final VoidCallback onBack;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final title = engine.mode == GameMode.daily
        ? strings.dailyChallenge
        : '${strings.level} ${engine.level}';
    return Row(
      children: [
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: AppTheme.bgCard),
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.displayTitle(size: 18, color: Colors.white),
          ),
        ),
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: AppTheme.bgCard),
          onPressed: onHelp,
          icon: const Icon(Icons.help_outline_rounded, color: AppTheme.gold),
        ),
      ],
    );
  }
}

class _HudStatsPanel extends StatelessWidget {
  const _HudStatsPanel({required this.engine, required this.strings});

  final GameEngine engine;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final isLowMoves = engine.movesLeft <= 3;
    final dist = engine.nearestKingDistance;
    final radarColor = dist == 1
        ? AppTheme.heatHot
        : dist == 2
            ? AppTheme.heatWarm
            : Colors.lightBlueAccent;

    return Row(
      children: [
        Expanded(
          child: _HudChip(
            label: strings.moves,
            value: '${engine.movesLeft}',
            icon: Icons.directions_run_rounded,
            accent: isLowMoves ? AppTheme.crimson : AppTheme.gold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _HudChip(
            label: strings.kings,
            value: '${engine.boardKingsFound}/${engine.boardKingsTotal}',
            icon: Icons.workspace_premium_rounded,
            accent: AppTheme.emerald,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _HudChip(
            label: strings.radar,
            value: '$dist',
            icon: Icons.radar_rounded,
            accent: radarColor,
          ),
        ),
      ],
    );
  }
}

class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white60,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _PieceInfoCard extends StatelessWidget {
  const _PieceInfoCard({
    required this.engine,
    required this.strings,
    required this.feedback,
    required this.feedbackColor,
  });

  final GameEngine engine;
  final AppStrings strings;
  final String? feedback;
  final Color feedbackColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.bgDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.5)),
            ),
            child: Image.asset(engine.tier.assetPath, fit: BoxFit.contain),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      strings.pieceName(engine.piece),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTheme.goldLight,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (feedback != null)
                      Flexible(
                        child: Text(
                          feedback!,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: feedbackColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  strings.pieceRule(engine.piece),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChessBoard extends StatelessWidget {
  const _ChessBoard({
    required this.engine,
    required this.validMoves,
    required this.onTileTap,
  });

  final GameEngine engine;
  final Set<int> validMoves;
  final ValueChanged<int> onTileTap;

  Color _tileBackground(int index, TileData tile, bool isPlayer) {
    if (tile.status == TileStatus.kingFound) {
      return AppTheme.emerald.withValues(alpha: 0.35);
    }
    if (tile.status == TileStatus.visitedEmpty) {
      final d = tile.distanceHint ?? 3;
      if (d == 1) return AppTheme.heatHot.withValues(alpha: 0.34);
      if (d == 2) return AppTheme.heatWarm.withValues(alpha: 0.28);
      return AppTheme.heatCool.withValues(alpha: 0.55);
    }
    final r = index ~/ engine.gridSize;
    final c = index % engine.gridSize;
    return (r + c).isEven ? AppTheme.tileLight : AppTheme.tileDark;
  }

  @override
  Widget build(BuildContext context) {
    final gridSize = engine.gridSize;
    return AspectRatio(
      aspectRatio: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 480),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.bgSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.35),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridSize,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: gridSize * gridSize,
            itemBuilder: (context, index) {
              final tile = engine.tiles[index];
              final isPlayer = index == engine.playerIndex;
              final isValid = validMoves.contains(index);

              return GestureDetector(
                onTap: () => onTileTap(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: _tileBackground(index, tile, isPlayer),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isPlayer
                          ? AppTheme.gold
                          : tile.status == TileStatus.kingFound
                              ? AppTheme.emerald
                              : isValid
                                  ? AppTheme.gold.withValues(alpha: 0.65)
                                  : Colors.white12,
                      width: isPlayer ? 2.5 : (isValid ? 1.8 : 1.0),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Distance badge on visited empty squares
                      if (!isPlayer &&
                          tile.status == TileStatus.visitedEmpty &&
                          tile.distanceHint != null &&
                          tile.distanceHint! > 0)
                        Text(
                          '${tile.distanceHint}',
                          style: TextStyle(
                            fontSize: gridSize >= 6 ? 14 : 18,
                            fontWeight: FontWeight.w800,
                            color: tile.distanceHint == 1
                                ? AppTheme.heatHot
                                : tile.distanceHint == 2
                                    ? AppTheme.goldLight
                                    : Colors.white54,
                          ),
                        ),

                      // Captured king icon
                      if (tile.status == TileStatus.kingFound && !isPlayer)
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Image.asset(
                            'assets/king.png',
                            fit: BoxFit.contain,
                          ),
                        ),

                      // Player piece
                      if (isPlayer)
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 200),
                            scale: 1.0,
                            child: Image.asset(
                              engine.tier.assetPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),

                      // Valid destination subtle gold dot
                      if (isValid && !isPlayer)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.gold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
