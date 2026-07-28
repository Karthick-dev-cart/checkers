const boardSize = 8;
const empty = 0;
const redMan = 1;
const redKing = 2;
const blackMan = 3;
const blackKing = 4;

const red = 0; // side identifiers, distinct from piece values above
const black = 1;

bool isRed(int piece) => piece == redMan || piece == redKing;
bool isBlack(int piece) => piece == blackMan || piece == blackKing;
bool isKing(int piece) => piece == redKing || piece == blackKing;
bool isOwnedBy(int piece, int side) => side == red ? isRed(piece) : isBlack(piece);
int opponent(int side) => side == red ? black : red;

List<List<int>> initialBoard() {
  final board = List.generate(boardSize, (_) => List.filled(boardSize, empty));
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < boardSize; c++) {
      if ((r + c) % 2 == 1) board[r][c] = redMan;
    }
  }
  for (var r = 5; r < 8; r++) {
    for (var c = 0; c < boardSize; c++) {
      if ((r + c) % 2 == 1) board[r][c] = blackMan;
    }
  }
  return board;
}

class Move {
  const Move({required this.fromR, required this.fromC, required this.toR, required this.toC, this.captureR, this.captureC});
  final int fromR;
  final int fromC;
  final int toR;
  final int toC;
  final int? captureR;
  final int? captureC;
  bool get isCapture => captureR != null;
}

/// Tracks whose turn it is and, mid multi-jump-chain, which piece must
/// continue capturing (only that piece's further captures are legal —
/// standard mandatory-continuation checkers rule).
class GameState {
  GameState({required this.board, required this.toMove, this.mustContinueFrom});
  final List<List<int>> board;
  final int toMove;
  final (int, int)? mustContinueFrom;
}

bool _onBoard(int r, int c) => r >= 0 && r < boardSize && c >= 0 && c < boardSize;

List<(int, int)> _directionsFor(int piece) {
  if (isKing(piece)) return const [(-1, -1), (-1, 1), (1, -1), (1, 1)];
  if (piece == redMan) return const [(1, -1), (1, 1)]; // red moves down the board
  return const [(-1, -1), (-1, 1)]; // black moves up the board
}

List<Move> _simpleMovesFrom(List<List<int>> board, int r, int c) {
  final piece = board[r][c];
  final moves = <Move>[];
  for (final (dr, dc) in _directionsFor(piece)) {
    final nr = r + dr;
    final nc = c + dc;
    if (_onBoard(nr, nc) && board[nr][nc] == empty) {
      moves.add(Move(fromR: r, fromC: c, toR: nr, toC: nc));
    }
  }
  return moves;
}

List<Move> _captureMovesFrom(List<List<int>> board, int r, int c, int side) {
  final piece = board[r][c];
  final moves = <Move>[];
  for (final (dr, dc) in _directionsFor(piece)) {
    final midR = r + dr;
    final midC = c + dc;
    final landR = r + dr * 2;
    final landC = c + dc * 2;
    if (!_onBoard(landR, landC)) continue;
    final midPiece = board[midR][midC];
    if (midPiece != empty && !isOwnedBy(midPiece, side) && board[landR][landC] == empty) {
      moves.add(Move(fromR: r, fromC: c, toR: landR, toC: landC, captureR: midR, captureC: midC));
    }
  }
  return moves;
}

List<Move> _allCaptureMoves(List<List<int>> board, int side) {
  final moves = <Move>[];
  for (var r = 0; r < boardSize; r++) {
    for (var c = 0; c < boardSize; c++) {
      if (isOwnedBy(board[r][c], side)) {
        moves.addAll(_captureMovesFrom(board, r, c, side));
      }
    }
  }
  return moves;
}

List<Move> _allSimpleMoves(List<List<int>> board, int side) {
  final moves = <Move>[];
  for (var r = 0; r < boardSize; r++) {
    for (var c = 0; c < boardSize; c++) {
      if (isOwnedBy(board[r][c], side)) {
        moves.addAll(_simpleMovesFrom(board, r, c));
      }
    }
  }
  return moves;
}

/// Legal moves for the side to move in [state]. Captures are mandatory
/// whenever one is available (standard checkers rule) — and if the state
/// is mid-chain (`mustContinueFrom` set), only that piece's captures count.
List<Move> legalMoves(GameState state) {
  if (state.mustContinueFrom != null) {
    final (r, c) = state.mustContinueFrom!;
    return _captureMovesFrom(state.board, r, c, state.toMove);
  }
  final captures = _allCaptureMoves(state.board, state.toMove);
  if (captures.isNotEmpty) return captures;
  return _allSimpleMoves(state.board, state.toMove);
}

/// Applies [move], handling capture removal, king promotion, and mandatory
/// multi-jump continuation (a piece that captures again from its landing
/// square must keep going; a piece that promotes on this jump stops here,
/// the common tournament ruling for a mid-chain king).
GameState applyMove(GameState state, Move move) {
  final board = [for (final row in state.board) [...row]];
  final piece = board[move.fromR][move.fromC];
  board[move.fromR][move.fromC] = empty;

  var landedPiece = piece;
  final promotionRow = state.toMove == red ? boardSize - 1 : 0;
  var justPromoted = false;
  if (!isKing(piece) && move.toR == promotionRow) {
    landedPiece = state.toMove == red ? redKing : blackKing;
    justPromoted = true;
  }
  board[move.toR][move.toC] = landedPiece;

  if (move.isCapture) {
    board[move.captureR!][move.captureC!] = empty;
    if (!justPromoted) {
      final continuations = _captureMovesFrom(board, move.toR, move.toC, state.toMove);
      if (continuations.isNotEmpty) {
        return GameState(board: board, toMove: state.toMove, mustContinueFrom: (move.toR, move.toC));
      }
    }
  }

  return GameState(board: board, toMove: opponent(state.toMove), mustContinueFrom: null);
}

int countPieces(List<List<int>> board, int side) =>
    board.expand((row) => row).where((p) => isOwnedBy(p, side)).length;

bool isGameOver(GameState state) => legalMoves(state).isEmpty;
