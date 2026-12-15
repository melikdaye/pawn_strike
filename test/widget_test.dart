import 'package:flutter_test/flutter_test.dart';
import 'package:pawn_strike/engine/game_engine.dart';
import 'package:pawn_strike/models/chess_piece.dart';

void main() {
  group('PieceTier progression', () {
    test('progresses from pawn to queen and never resets or crashes at high scores', () {
      expect(PieceTier.forTotalKings(0).piece, ChessPiece.pawn);
      expect(PieceTier.forTotalKings(8).piece, ChessPiece.bishop);
      expect(PieceTier.forTotalKings(18).piece, ChessPiece.knight);
      expect(PieceTier.forTotalKings(30).piece, ChessPiece.rook);
      expect(PieceTier.forTotalKings(44).piece, ChessPiece.queen);
      expect(PieceTier.forTotalKings(80).piece, ChessPiece.queen);
      expect(PieceTier.forTotalKings(500).piece, ChessPiece.queen);

      final queenTier = PieceTier.forTotalKings(100);
      expect(PieceTier.nextTierAfter(queenTier), isNull);
    });
  });

  group('GameEngine movement rules', () {
    test('rook only moves orthogonally (fixes v1 teleport bug)', () {
      final engine = GameEngine(
        mode: GameMode.classic,
        totalKingsFound: 30, // Rook on 5x5
        seed: 42,
      );
      expect(engine.piece, ChessPiece.rook);
      expect(engine.gridSize, 5);

      final pr = engine.playerIndex ~/ 5;
      final pc = engine.playerIndex % 5;
      for (final move in engine.validMoves()) {
        final r = move ~/ 5;
        final c = move % 5;
        expect(r == pr || c == pc, isTrue);
        expect(move != engine.playerIndex, isTrue);
      }
      // On a 5x5 board, a rook always has exactly 4 + 4 = 8 legal moves.
      expect(engine.validMoves().length, 8);
    });

    test('queen only moves orthogonally or diagonally', () {
      final engine = GameEngine(
        mode: GameMode.classic,
        totalKingsFound: 44, // Queen on 6x6
        seed: 7,
      );
      expect(engine.piece, ChessPiece.queen);
      expect(engine.gridSize, 6);

      final pr = engine.playerIndex ~/ 6;
      final pc = engine.playerIndex % 6;
      for (final move in engine.validMoves()) {
        final dr = (move ~/ 6 - pr).abs();
        final dc = (move % 6 - pc).abs();
        expect(dr == 0 || dc == 0 || dr == dc, isTrue);
        expect(dr == 0 && dc == 0, isFalse);
      }
    });

    test('knight only makes authentic L-jumps', () {
      final engine = GameEngine(
        mode: GameMode.classic,
        totalKingsFound: 18, // Knight on 5x5
        seed: 12,
      );
      expect(engine.piece, ChessPiece.knight);

      final pr = engine.playerIndex ~/ 5;
      final pc = engine.playerIndex % 5;
      for (final move in engine.validMoves()) {
        final dr = (move ~/ 5 - pr).abs();
        final dc = (move % 5 - pc).abs();
        expect((dr == 2 && dc == 1) || (dr == 1 && dc == 2), isTrue);
      }
    });

    test('daily challenge is deterministic for the same calendar day', () {
      final day = DateTime(2026, 12, 15);
      final a = GameEngine.daily(day);
      final b = GameEngine.daily(day);

      expect(a.piece, b.piece);
      expect(a.playerIndex, b.playerIndex);
      expect(a.boardKingsTotal, b.boardKingsTotal);
      for (int i = 0; i < a.tiles.length; i++) {
        expect(a.tiles[i].hasKing, b.tiles[i].hasKing);
      }
    });

    test('grantExtraMoves restores playability and marks second chance', () {
      final engine = GameEngine(
        mode: GameMode.classic,
        initialMoves: 1,
        seed: 99,
      );
      expect(engine.secondChanceUsed, isFalse);
      engine.grantExtraMoves(8, markSecondChance: true);
      expect(engine.movesLeft, 9);
      expect(engine.secondChanceUsed, isTrue);
    });
  });
}
