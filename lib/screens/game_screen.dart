import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../ai.dart';
import '../game_logic.dart';
import '../services/stats_service.dart';

enum Difficulty {
  easy(3),
  hard(6);

  const Difficulty(this.depth);
  final int depth;

  String get label => switch (this) {
        Difficulty.easy => 'Easy',
        Difficulty.hard => 'Hard',
      };
}

const _humanSide = red;

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  Difficulty? _difficulty;
  GameState _state = GameState(board: initialBoard(), toMove: red);
  (int, int)? _selected;
  bool _aiThinking = false;
  bool _gameOver = false;
  String? _resultText;
  (int, int) _stats = (0, 0);

  void _startGame(Difficulty difficulty) {
    setState(() {
      _difficulty = difficulty;
      _state = GameState(board: initialBoard(), toMove: red);
      _selected = null;
      _aiThinking = false;
      _gameOver = false;
      _resultText = null;
    });
    _refreshStats();
  }

  void _backToMenu() => setState(() => _difficulty = null);

  Future<void> _refreshStats() async {
    final stats = await StatsService.instance.getStats();
    if (mounted) setState(() => _stats = stats);
  }

  Future<void> _advance() async {
    if (isGameOver(_state)) {
      await _endGame();
      return;
    }
    if (_state.toMove == _humanSide) {
      setState(() => _selected = _state.mustContinueFrom);
      return;
    }
    await _aiMove();
  }

  Future<void> _aiMove() async {
    setState(() => _aiThinking = true);
    final move = await compute(chooseAiMove, (_state, _difficulty!.depth));
    if (!mounted) return;
    setState(() {
      _state = applyMove(_state, move);
      _aiThinking = false;
    });
    await _advance();
  }

  Future<void> _endGame() async {
    // The side to move with no legal moves has lost.
    final humanWon = _state.toMove != _humanSide;
    setState(() {
      _gameOver = true;
      _resultText = humanWon ? '🎉 You win!' : 'The AI wins.';
    });
    if (humanWon) {
      await StatsService.instance.recordWin();
    } else {
      await StatsService.instance.recordLoss();
    }
    _refreshStats();
  }

  void _onTapSquare(int r, int c) {
    if (_gameOver || _aiThinking || _state.toMove != _humanSide) return;
    final allLegal = legalMoves(_state);

    if (_selected == null) {
      if (allLegal.any((m) => m.fromR == r && m.fromC == c)) {
        setState(() => _selected = (r, c));
      }
      return;
    }
    if (_selected == (r, c)) {
      if (_state.mustContinueFrom == null) setState(() => _selected = null);
      return;
    }

    final match = allLegal.where((m) =>
        m.fromR == _selected!.$1 && m.fromC == _selected!.$2 && m.toR == r && m.toC == c);
    if (match.isEmpty) {
      if (_state.mustContinueFrom == null && allLegal.any((m) => m.fromR == r && m.fromC == c)) {
        setState(() => _selected = (r, c));
      }
      return;
    }

    setState(() {
      _state = applyMove(_state, match.first);
      _selected = null;
    });
    _advance();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkers'),
        actions: [
          if (_difficulty != null)
            IconButton(icon: const Icon(Icons.refresh), onPressed: () => _startGame(_difficulty!)),
        ],
      ),
      body: SafeArea(
        child: _difficulty == null ? _buildDifficultyPicker() : _buildGame(),
      ),
    );
  }

  Widget _buildDifficultyPicker() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('You are red. Choose your opponent:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          for (final difficulty in Difficulty.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: SizedBox(
                width: 220,
                child: ElevatedButton(
                  onPressed: () => _startGame(difficulty),
                  child: Text(difficulty.label),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGame() {
    final (wins, losses) = _stats;
    final redCount = countPieces(_state.board, red);
    final blackCount = countPieces(_state.board, black);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text('You: $redCount'),
              Text('AI: $blackCount'),
              Text('W/L: $wins/$losses'),
            ],
          ),
        ),
        Expanded(child: Center(child: AspectRatio(aspectRatio: 1, child: _buildBoard()))),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _resultText ??
                (_aiThinking
                    ? 'AI is thinking…'
                    : (_state.mustContinueFrom != null ? 'Continue the capture!' : 'Your move')),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        if (_gameOver)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(onPressed: () => _startGame(_difficulty!), child: const Text('Play again')),
                const SizedBox(width: 12),
                OutlinedButton(onPressed: _backToMenu, child: const Text('Change opponent')),
              ],
            ),
          )
        else
          const SizedBox(height: 16 + 36 + 16),
      ],
    );
  }

  Widget _buildBoard() {
    final colorScheme = Theme.of(context).colorScheme;
    final movable = legalMoves(_state).map((m) => (m.fromR, m.fromC)).toSet();
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: colorScheme.onSurface, width: 2)),
      child: Column(
        children: [
          for (var r = 0; r < boardSize; r++)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < boardSize; c++) Expanded(child: _buildSquare(r, c, movable)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSquare(int r, int c, Set<(int, int)> movable) {
    final dark = (r + c) % 2 == 1;
    final piece = _state.board[r][c];
    final isSelected = _selected == (r, c);
    final isMovable = movable.contains((r, c)) && _state.toMove == _humanSide;

    Color background = dark ? const Color(0xFF6D4C41) : const Color(0xFFEFEBE9);
    if (isSelected) background = Colors.amber;

    return GestureDetector(
      onTap: () => _onTapSquare(r, c),
      child: Container(
        color: background,
        alignment: Alignment.center,
        child: piece == empty
            ? (isMovable ? _buildHintDot() : null)
            : _buildPiece(piece),
      ),
    );
  }

  Widget _buildHintDot() {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.amber.withValues(alpha: 0.6)),
    );
  }

  Widget _buildPiece(int piece) {
    final color = isRed(piece) ? Colors.red.shade700 : Colors.grey.shade900;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white24, width: 2),
        ),
        alignment: Alignment.center,
        child: isKing(piece) ? const Icon(Icons.star, size: 14, color: Colors.amber) : null,
      ),
    );
  }
}
