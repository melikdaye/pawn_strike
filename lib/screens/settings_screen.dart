import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static final Uri _privacyPolicyUri = Uri.parse(
    'https://melikdaye.github.io/pawn_strike/privacy-policy.html',
  );

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<StorageService>();
    final adService = context.watch<AdService>();
    final strings = AppStrings.resolve(
      storage.languageCode,
      Localizations.localeOf(context),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(strings.settings, style: AppTheme.displayTitle(size: 22)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Stats summary card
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
                      _MiniStat(
                        label: strings.bestScore,
                        value: '${storage.highScore}',
                        icon: Icons.emoji_events_rounded,
                        color: AppTheme.gold,
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: AppTheme.borderSubtle,
                      ),
                      _MiniStat(
                        label: strings.reachedLevel,
                        value: '${storage.highLevel}',
                        icon: Icons.stairs_rounded,
                        color: AppTheme.emerald,
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: AppTheme.borderSubtle,
                      ),
                      _MiniStat(
                        label: strings.streak,
                        value: '${storage.dailyStreak}',
                        icon: Icons.local_fire_department_rounded,
                        color: AppTheme.heatHot,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Sound & Haptics
                _SettingsCard(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.volume_up_rounded,
                        color: AppTheme.gold,
                      ),
                      title: Text(strings.soundEffects),
                      value: storage.soundEnabled,
                      activeThumbColor: AppTheme.gold,
                      onChanged: (val) {
                        storage.setSoundEnabled(val);
                        if (val) AudioService.instance.playButton();
                      },
                    ),
                    const Divider(height: 1, color: AppTheme.borderSubtle),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.vibration_rounded,
                        color: AppTheme.gold,
                      ),
                      title: Text(strings.haptics),
                      value: storage.hapticsEnabled,
                      activeThumbColor: AppTheme.gold,
                      onChanged: (val) {
                        storage.setHapticsEnabled(val);
                        AudioService.instance.playButton();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Language selector
                _SettingsCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.language_rounded,
                                color: AppTheme.gold,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                strings.language,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<String?>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment<String?>(
                                value: null,
                                label: Text(strings.langSystem),
                              ),
                              const ButtonSegment<String?>(
                                value: 'tr',
                                label: Text('Türkçe'),
                              ),
                              const ButtonSegment<String?>(
                                value: 'en',
                                label: Text('English'),
                              ),
                            ],
                            selected: {storage.languageCode},
                            onSelectionChanged: (selection) {
                              AudioService.instance.playButton();
                              storage.setLanguageCode(selection.first);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Privacy & Policy
                _SettingsCard(
                  children: [
                    if (adService.isPrivacyOptionsRequired) ...[
                      ListTile(
                        leading: const Icon(
                          Icons.privacy_tip_rounded,
                          color: AppTheme.gold,
                        ),
                        title: Text(strings.privacyOptions),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          AudioService.instance.playButton();
                          adService.showPrivacyOptionsForm();
                        },
                      ),
                      const Divider(height: 1, color: AppTheme.borderSubtle),
                    ],
                    ListTile(
                      leading: const Icon(
                        Icons.policy_rounded,
                        color: AppTheme.gold,
                      ),
                      title: Text(strings.privacyPolicy),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        AudioService.instance.playButton();
                        _showPrivacyDialog(context, strings);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'Pawn Strike v2.0.0',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context, AppStrings strings) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.privacyPolicy),
        content: Text(
          strings.privacySummary,
          style: const TextStyle(height: 1.5, color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await launchUrl(
                _privacyPolicyUri,
                mode: LaunchMode.externalApplication,
              );
            },
            child: Text(strings.openOnlinePolicy),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white54),
        ),
      ],
    );
  }
}
