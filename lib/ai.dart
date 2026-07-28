import 'game_logic.dart';

const _manValue = 100;
const _kingValue = 150;
const _winScore = 1000000;

/// Minimax with alpha-beta pruning over material (kings worth more than
/// men) plus a small advancement bonus for men pushing toward promotion.
/// The mandatory-capture and multi-jump-chain rules need no special
/// handling in the search itself: `legalMoves`/`applyMove` already encode
/// them, and a forced continuation simply doesn't change `state.toMove`,
/// so the maximizing/minimizing side naturally stays the same through a
/// whole chain.
class CheckersAi {
  CheckersAi({this.maxDepth = 5});
  final int maxDepth;

  Move chooseMove(GameState state) {
    final aiSide = state.toMove;
    var best = -1 << 30;
    var alpha = -1 << 30;
    const beta = 1 << 30;
    Move? bestMove;
    for (final move in legalMoves(state)) {
      final next = applyMove(state, move);
      final score = _search(next, maxDepth - 1, alpha, beta, aiSide);
      if (score > best) {
        best = score;
        bestMove = move;
      }
      if (best > alpha) alpha = best;
    }
    return bestMove!;
  }

  int _search(GameState state, int depth, int alpha, int beta, int aiSide) {
    final moves = legalMoves(state);
    if (moves.isEmpty) {
      // No legal moves means the side to move has lost.
      final score = _winScore + depth;
      return state.toMove == aiSide ? -score : score;
    }
    if (depth == 0) return _evaluate(state.board, aiSide);

    final maximizing = state.toMove == aiSide;
    if (maximizing) {
      var best = -1 << 30;
      for (final move in moves) {
        final next = applyMove(state, move);
        final score = _search(next, depth - 1, alpha, beta, aiSide);
        if (score > best) best = score;
        if (best > alpha) alpha = best;
        if (alpha >= beta) break;
      }
      return best;
    } else {
      var best = 1 << 30;
      for (final move in moves) {
        final next = applyMove(state, move);
        final score = _search(next, depth - 1, alpha, beta, aiSide);
        if (score < best) best = score;
        if (best < beta) beta = best;
        if (alpha >= beta) break;
      }
      return best;
    }
  }

  int _evaluate(List<List<int>> board, int aiSide) {
    var score = 0;
    for (var r = 0; r < boardSize; r++) {
      for (var c = 0; c < boardSize; c++) {
        final piece = board[r][c];
        if (piece == empty) continue;
        final pieceSide = isRed(piece) ? red : black;
        var value = isKing(piece) ? _kingValue : _manValue;
        if (!isKing(piece)) {
          value += pieceSide == red ? r : (boardSize - 1 - r);
        }
        score += pieceSide == aiSide ? value : -value;
      }
    }
    return score;
  }
}

/// Top-level so it can run in a separate isolate via `compute`.
Move chooseAiMove((GameState, int) args) {
  final (state, depth) = args;
  return CheckersAi(maxDepth: depth).chooseMove(state);
}
