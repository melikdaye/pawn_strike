import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/game_engine.dart';
import '../l10n/app_strings.dart';
import '../models/chess_piece.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tutorial_dialog.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<StorageService>();
    final strings = AppStrings.resolve(
      storage.languageCode,
      Localizations.localeOf(context),
    );
    final todayKey = GameEngine.formatDateKey(DateTime.now());
    final dailyDone = storage.isDailyCompletedFor(todayKey);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0B1120),
              Color(0xFF131F36),
              Color(0xFF0F172A),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 680;
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isWide ? 820 : 440,
                    ),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _HeroSection(
                                  strings: strings,
                                  storage: storage,
                                ),
                              ),
                              const SizedBox(width: 36),
                              Expanded(
                                child: _MenuActions(
                                  strings: strings,
                                  dailyDone: dailyDone,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeroSection(
                                strings: strings,
                                storage: storage,
                              ),
                              const SizedBox(height: 28),
                              _MenuActions(
                                strings: strings,
                                dailyDone: dailyDone,
                              ),
                            ],
                          ),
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

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.strings, required this.storage});

  final AppStrings strings;
  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 108,
          height: 108,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppTheme.gold.withValues(alpha: 0.30),
                AppTheme.bgSurface,
              ],
            ),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.7),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.22),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Image.asset('assets/king.png', fit: BoxFit.contain),
        ),
        const SizedBox(height: 18),
        Text(
          strings.appTitle,
          textAlign: TextAlign.center,
          style: AppTheme.displayTitle(size: 36),
        ),
        const SizedBox(height: 6),
        Text(
          strings.subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StatPill(
              icon: Icons.emoji_events_rounded,
              label: strings.bestScore,
              value: '${storage.highScore}',
              color: AppTheme.gold,
            ),
            const SizedBox(width: 12),
            _StatPill(
              icon: Icons.local_fire_department_rounded,
              label: strings.streak,
              value: '${storage.dailyStreak}',
              color: AppTheme.heatHot,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  color: Colors.white54,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuActions extends StatelessWidget {
  const _MenuActions({
    required this.strings,
    required this.dailyDone,
  });

  final AppStrings strings;
  final bool dailyDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PrimaryMenuButton(
          icon: Icons.play_arrow_rounded,
          label: strings.playClassic,
          backgroundColor: AppTheme.gold,
          foregroundColor: Colors.black,
          onTap: () {
            AudioService.instance.playButton();
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => const GameScreen(mode: GameMode.classic),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _PrimaryMenuButton(
          icon: dailyDone
              ? Icons.check_circle_rounded
              : Icons.calendar_today_rounded,
          label: dailyDone ? strings.dailyDone : strings.dailyChallenge,
          backgroundColor: AppTheme.bgCard,
          foregroundColor: dailyDone ? AppTheme.emerald : AppTheme.goldLight,
          borderColor: dailyDone ? AppTheme.emerald : AppTheme.gold.withValues(alpha: 0.5),
          onTap: () {
            AudioService.instance.playButton();
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => const GameScreen(mode: GameMode.daily),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SecondaryButton(
                icon: Icons.help_outline_rounded,
                label: strings.howToPlay,
                onTap: () {
                  AudioService.instance.playButton();
                  showDialog(
                    context: context,
                    builder: (_) => TutorialDialog(strings: strings),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SecondaryButton(
                icon: Icons.settings_rounded,
                label: strings.settings,
                onTap: () {
                  AudioService.instance.playButton();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrimaryMenuButton extends StatelessWidget {
  const _PrimaryMenuButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: borderColor != null ? Border.all(color: borderColor!) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: foregroundColor, size: 24),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.bgSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
