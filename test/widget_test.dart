import 'package:flutter_test/flutter_test.dart';

import 'package:checkers/ai.dart';
import 'package:checkers/game_logic.dart';
import 'package:checkers/main.dart';

List<List<int>> _emptyBoard() => List.generate(boardSize, (_) => List.filled(boardSize, empty));

void main() {
  test('the standard opening has exactly 7 legal moves for red', () {
    final state = GameState(board: initialBoard(), toMove: red);
    expect(legalMoves(state).length, equals(7));
  });

  test('a capture is mandatory even when a simple move is also available', () {
    final board = _emptyBoard();
    board[2][3] = redMan; // can capture: jumps (3,4) landing (4,5)
    board[3][4] = blackMan;
    board[2][1] = redMan; // could otherwise move simply to (3,0) or (3,2)
    final state = GameState(board: board, toMove: red);

    final moves = legalMoves(state);
    expect(moves.every((m) => m.isCapture), isTrue);
    expect(moves.any((m) => m.fromR == 2 && m.fromC == 1), isFalse);
  });

  test('a multi-jump chain forces the same piece to continue capturing', () {
    final board = _emptyBoard();
    board[2][1] = redMan;
    board[3][2] = blackMan; // first jump target, landing (4,3)
    board[5][4] = blackMan; // second jump target from (4,3), landing (6,5)
    final state = GameState(board: board, toMove: red);

    final firstMoves = legalMoves(state);
    expect(firstMoves.length, equals(1));
    final afterFirst = applyMove(state, firstMoves.first);

    expect(afterFirst.toMove, equals(red));
    expect(afterFirst.mustContinueFrom, equals((4, 3)));

    final continuations = legalMoves(afterFirst);
    expect(continuations.length, equals(1));
    expect(continuations.first.fromR, equals(4));
    expect(continuations.first.fromC, equals(3));

    final afterSecond = applyMove(afterFirst, continuations.first);
    expect(afterSecond.toMove, equals(black));
    expect(afterSecond.mustContinueFrom, isNull);
    expect(countPieces(afterSecond.board, black), equals(0));
  });

  test('a man promotes to a king on reaching the far row', () {
    final board = _emptyBoard();
    board[6][1] = redMan;
    final state = GameState(board: board, toMove: red);
    final move = legalMoves(state).firstWhere((m) => m.toR == 7);
    final next = applyMove(state, move);
    expect(next.board[move.toR][move.toC], equals(redKing));
  });

  test('AI always chooses a move that is actually legal', () {
    final state = GameState(board: initialBoard(), toMove: black);
    final move = CheckersAi(maxDepth: 3).chooseMove(state);
    final legal = legalMoves(state);
    expect(
      legal.any((m) => m.fromR == move.fromR && m.fromC == move.fromC && m.toR == move.toR && m.toC == move.toC),
      isTrue,
    );
  });

  testWidgets('Shows the opponent picker with Easy and Hard options',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CheckersApp());
    await tester.pumpAndSettle();

    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
  });
}
