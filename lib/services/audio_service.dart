import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Manages game sound effects and haptics without leaking AudioPlayer instances.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  // Small fixed pool of reusable players to prevent memory leaks.
  final List<AudioPlayer> _pool = List.generate(4, (_) => AudioPlayer());
  int _nextIndex = 0;

  Future<void> _play(String assetFile) async {
    if (!soundEnabled) return;
    try {
      final player = _pool[_nextIndex];
      _nextIndex = (_nextIndex + 1) % _pool.length;
      await player.stop();
      await player.play(AssetSource(assetFile));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Audio playback error ($assetFile): $e');
      }
    }
  }

  void playMove() {
    if (hapticsEnabled) HapticFeedback.selectionClick();
    _play('move.mp3');
  }

  void playFoundKing() {
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    _play('knockDown.mp3');
  }

  void playStart() {
    _play('gameStart.mp3');
  }

  void playNextLevel() {
    if (hapticsEnabled) HapticFeedback.heavyImpact();
    _play('nextLevel.mp3');
  }

  void playGameOver() {
    if (hapticsEnabled) HapticFeedback.vibrate();
    _play('gameOver.mp3');
  }

  void playButton() {
    if (hapticsEnabled) HapticFeedback.lightImpact();
    _play('buttonClick.mp3');
  }

  Future<void> dispose() async {
    for (final player in _pool) {
      await player.dispose();
    }
  }
}
