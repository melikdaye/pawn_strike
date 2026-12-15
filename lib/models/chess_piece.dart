enum ChessPiece {
  pawn,
  bishop,
  knight,
  rook,
  queen,
}

enum GameMode {
  classic,
  daily,
}

/// Defines progression tiers based on total kings captured.
class PieceTier {
  const PieceTier({
    required this.piece,
    required this.minTotalKings,
    required this.nextTierKings,
    required this.gridSize,
    required this.minBoardKings,
    required this.maxBoardKings,
    required this.kingBonusMoves,
    required this.clearBonusMoves,
    required this.assetPath,
  });

  final ChessPiece piece;
  final int minTotalKings;

  /// Null for the final (endless) tier so progression never overflows or resets.
  final int? nextTierKings;
  final int gridSize;
  final int minBoardKings;
  final int maxBoardKings;
  final int kingBonusMoves;
  final int clearBonusMoves;
  final String assetPath;

  static const List<PieceTier> tiers = [
    PieceTier(
      piece: ChessPiece.pawn,
      minTotalKings: 0,
      nextTierKings: 8,
      gridSize: 3,
      minBoardKings: 1,
      maxBoardKings: 2,
      kingBonusMoves: 2,
      clearBonusMoves: 4,
      assetPath: 'assets/pawn.png',
    ),
    PieceTier(
      piece: ChessPiece.bishop,
      minTotalKings: 8,
      nextTierKings: 18,
      gridSize: 4,
      minBoardKings: 2,
      maxBoardKings: 3,
      kingBonusMoves: 3,
      clearBonusMoves: 5,
      assetPath: 'assets/bishop.png',
    ),
    PieceTier(
      piece: ChessPiece.knight,
      minTotalKings: 18,
      nextTierKings: 30,
      gridSize: 5,
      minBoardKings: 3,
      maxBoardKings: 4,
      kingBonusMoves: 3,
      clearBonusMoves: 6,
      assetPath: 'assets/knight.png',
    ),
    PieceTier(
      piece: ChessPiece.rook,
      minTotalKings: 30,
      nextTierKings: 44,
      gridSize: 5,
      minBoardKings: 4,
      maxBoardKings: 5,
      kingBonusMoves: 4,
      clearBonusMoves: 6,
      assetPath: 'assets/rook.png',
    ),
    PieceTier(
      piece: ChessPiece.queen,
      minTotalKings: 44,
      nextTierKings: null,
      gridSize: 6,
      minBoardKings: 4,
      maxBoardKings: 6,
      kingBonusMoves: 4,
      clearBonusMoves: 7,
      assetPath: 'assets/queen.png',
    ),
  ];

  static PieceTier forTotalKings(int totalKings) {
    for (int i = tiers.length - 1; i >= 0; i--) {
      if (totalKings >= tiers[i].minTotalKings) {
        return tiers[i];
      }
    }
    return tiers.first;
  }

  static PieceTier? nextTierAfter(PieceTier current) {
    final idx = tiers.indexOf(current);
    if (idx < 0 || idx + 1 >= tiers.length) return null;
    return tiers[idx + 1];
  }
}
