import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Manages game sound effects and haptics lazily without leaking players.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  // Lazily initialized pool so no native audio channels open before runApp().
  List<AudioPlayer>? _pool;
  int _nextIndex = 0;

  List<AudioPlayer> _ensurePool() {
    return _pool ??= List.generate(4, (_) => AudioPlayer());
  }

  Future<void> _play(String assetFile) async {
    if (!soundEnabled) return;
    try {
      final pool = _ensurePool();
      final player = pool[_nextIndex];
      _nextIndex = (_nextIndex + 1) % pool.length;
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
    final pool = _pool;
    if (pool == null) return;
    for (final player in pool) {
      await player.dispose();
    }
    _pool = null;
  }
}
