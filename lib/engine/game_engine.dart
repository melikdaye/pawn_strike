import 'dart:math';

import '../models/chess_piece.dart';

enum TileStatus {
  unvisited,
  visitedEmpty,
  kingFound,
}

enum MoveOutcome {
  invalid,
  missed,
  foundKing,
  levelCleared,
  outOfMoves,
}

class TileData {
  TileData({
    required this.hasKing,
    this.status = TileStatus.unvisited,
    this.distanceHint,
  });

  final bool hasKing;
  TileStatus status;

  /// Manhattan distance to nearest unfound king when this tile was stepped on.
  int? distanceHint;
}

class MoveResult {
  const MoveResult({
    required this.outcome,
    this.movesDelta = 0,
    this.combo = 0,
  });

  final MoveOutcome outcome;
  final int movesDelta;
  final int combo;
}

/// Pure Dart game engine for Pawn Strike v2.0.
///
/// Fixes all v1.0 movement bugs (Rook/Queen teleporting, 80+ kings crash) and
/// adds proximity heat hints, combo streaks, and deterministic Daily Challenge.
class GameEngine {
  GameEngine({
    required this.mode,
    int level = 1,
    int initialMoves = 10,
    int totalKingsFound = 0,
    int? seed,
  })  : _level = level,
        _movesLeft = initialMoves,
        _totalKingsFound = totalKingsFound,
        _random = seed != null ? Random(seed) : Random() {
    _initBoard();
  }

  /// Creates today's deterministic Daily Challenge board (5x5 Knight or Queen).
  factory GameEngine.daily(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final rng = Random(seed);
    final piecePool = [
      ChessPiece.bishop,
      ChessPiece.knight,
      ChessPiece.rook,
      ChessPiece.queen,
    ];
    final chosenPiece = piecePool[rng.nextInt(piecePool.length)];
    final tier = PieceTier.tiers.firstWhere((t) => t.piece == chosenPiece);
    return GameEngine(
      mode: GameMode.daily,
      level: 1,
      initialMoves: 14,
      totalKingsFound: tier.minTotalKings,
      seed: seed,
    );
  }

  final GameMode mode;
  final Random _random;

  int _level;
  int _movesLeft;
  int _totalKingsFound;
  int _boardKingsTotal = 0;
  int _boardKingsFound = 0;
  int _playerIndex = 0;
  int _turnsTaken = 0;
  int _combo = 0;
  int _maxCombo = 0;
  bool _secondChanceUsed = false;

  late PieceTier _tier;
  late List<TileData> _tiles;

  int get level => _level;
  int get movesLeft => _movesLeft;
  int get totalKingsFound => _totalKingsFound;
  int get boardKingsTotal => _boardKingsTotal;
  int get boardKingsFound => _boardKingsFound;
  int get boardKingsRemaining => _boardKingsTotal - _boardKingsFound;
  int get playerIndex => _playerIndex;
  int get turnsTaken => _turnsTaken;
  int get combo => _combo;
  int get maxCombo => _maxCombo;
  bool get secondChanceUsed => _secondChanceUsed;
  PieceTier get tier => _tier;
  int get gridSize => _tier.gridSize;
  ChessPiece get piece => _tier.piece;
  List<TileData> get tiles => List.unmodifiable(_tiles);

  void _initBoard() {
    _tier = PieceTier.forTotalKings(_totalKingsFound);
    final totalCells = _tier.gridSize * _tier.gridSize;
    final kingRange = _tier.maxBoardKings - _tier.minBoardKings + 1;
    _boardKingsTotal = _tier.minBoardKings + _random.nextInt(kingRange);
    _boardKingsFound = 0;
    _turnsTaken = 0;

    _playerIndex = _random.nextInt(totalCells);

    final kingPositions = <int>{};
    while (kingPositions.length < _boardKingsTotal) {
      final candidate = _random.nextInt(totalCells);
      if (candidate != _playerIndex) {
        kingPositions.add(candidate);
      }
    }

    _tiles = List<TileData>.generate(
      totalCells,
      (i) => TileData(hasKing: kingPositions.contains(i)),
    );
    // Mark starting square as visited with initial proximity hint.
    _tiles[_playerIndex].status = TileStatus.visitedEmpty;
    _tiles[_playerIndex].distanceHint = nearestKingDistanceFrom(_playerIndex);
  }

  /// Advances to the next level in Classic mode.
  void startNextLevel() {
    _level += 1;
    _combo = 0;
    _initBoard();
  }

  /// Grants bonus moves (e.g. from rewarded ad second chance).
  void grantExtraMoves(int amount, {bool markSecondChance = false}) {
    _movesLeft += amount;
    if (markSecondChance) {
      _secondChanceUsed = true;
    }
  }

  /// Returns true if [targetIndex] is a legal move from [playerIndex].
  bool isValidMove(int targetIndex) {
    final totalCells = gridSize * gridSize;
    if (targetIndex < 0 || targetIndex >= totalCells) return false;
    if (targetIndex == _playerIndex) return false;

    final pr = _playerIndex ~/ gridSize;
    final pc = _playerIndex % gridSize;
    final tr = targetIndex ~/ gridSize;
    final tc = targetIndex % gridSize;
    final dr = (tr - pr).abs();
    final dc = (tc - pc).abs();

    switch (_tier.piece) {
      case ChessPiece.pawn:
        // 1 step orthogonally (keeps 3x3 tactical and never soft-locks).
        return dr + dc == 1;
      case ChessPiece.bishop:
        // Full diagonal + 1 orthogonal step (allows switching square colors).
        return (dr == dc && dr > 0) || (dr + dc == 1);
      case ChessPiece.knight:
        // Authentic chess knight L-jump.
        return (dr == 2 && dc == 1) || (dr == 1 && dc == 2);
      case ChessPiece.rook:
        // Authentic chess rook: horizontal or vertical.
        return dr == 0 || dc == 0;
      case ChessPiece.queen:
        // Authentic chess queen: horizontal, vertical, or diagonal.
        return dr == 0 || dc == 0 || dr == dc;
    }
  }

  /// All valid destination tile indices from the current position.
  Set<int> validMoves() {
    final totalCells = gridSize * gridSize;
    final result = <int>{};
    for (int i = 0; i < totalCells; i++) {
      if (isValidMove(i)) {
        result.add(i);
      }
    }
    return result;
  }

  /// Manhattan distance from [index] to the nearest unfound king, or 0 if none.
  int nearestKingDistanceFrom(int index) {
    final r = index ~/ gridSize;
    final c = index % gridSize;
    int? best;
    for (int i = 0; i < _tiles.length; i++) {
      final tile = _tiles[i];
      if (tile.hasKing && tile.status != TileStatus.kingFound) {
        final kr = i ~/ gridSize;
        final kc = i % gridSize;
        final dist = (kr - r).abs() + (kc - c).abs();
        if (best == null || dist < best) {
          best = dist;
        }
      }
    }
    return best ?? 0;
  }

  int get nearestKingDistance => nearestKingDistanceFrom(_playerIndex);

  /// Executes a move to [targetIndex] and returns the outcome.
  MoveResult applyMove(int targetIndex) {
    if (_movesLeft <= 0 || !isValidMove(targetIndex)) {
      return const MoveResult(outcome: MoveOutcome.invalid);
    }

    _playerIndex = targetIndex;
    _turnsTaken += 1;
    final tile = _tiles[targetIndex];

    if (tile.status == TileStatus.unvisited && tile.hasKing) {
      tile.status = TileStatus.kingFound;
      _boardKingsFound += 1;
      _totalKingsFound += 1;
      _combo += 1;
      if (_combo > _maxCombo) _maxCombo = _combo;

      final comboBonus = _combo >= 2 ? 1 : 0;
      final gain = _tier.kingBonusMoves + comboBonus;
      _movesLeft += gain;

      // Refresh proximity hints on visited tiles since a king was removed.
      _refreshVisitedHints();

      if (_boardKingsFound == _boardKingsTotal) {
        final clearBonus = _tier.clearBonusMoves;
        _movesLeft += clearBonus;
        return MoveResult(
          outcome: MoveOutcome.levelCleared,
          movesDelta: gain + clearBonus,
          combo: _combo,
        );
      }

      return MoveResult(
        outcome: MoveOutcome.foundKing,
        movesDelta: gain,
        combo: _combo,
      );
    }

    // Missed or revisited tile costs 1 move and resets combo.
    _combo = 0;
    _movesLeft -= 1;
    if (tile.status == TileStatus.unvisited) {
      tile.status = TileStatus.visitedEmpty;
    }
    tile.distanceHint = nearestKingDistanceFrom(targetIndex);

    if (_movesLeft <= 0) {
      _movesLeft = 0;
      return const MoveResult(outcome: MoveOutcome.outOfMoves, movesDelta: -1);
    }

    return const MoveResult(outcome: MoveOutcome.missed, movesDelta: -1);
  }

  void _refreshVisitedHints() {
    for (int i = 0; i < _tiles.length; i++) {
      if (_tiles[i].status == TileStatus.visitedEmpty) {
        _tiles[i].distanceHint = nearestKingDistanceFrom(i);
      }
    }
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
