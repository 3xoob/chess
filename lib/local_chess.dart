import 'dart:math';

class LocalChessGame {
  LocalChessGame() {
    reset();
  }

  List<List<String>> board = [];
  String turn = 'white';
  bool gameOver = false;
  String result = '';
  int plyCount = 0;

  void reset() {
    board = [
      ['r', 'n', 'b', 'q', 'k', 'b', 'n', 'r'],
      ['p', 'p', 'p', 'p', 'p', 'p', 'p', 'p'],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['P', 'P', 'P', 'P', 'P', 'P', 'P', 'P'],
      ['R', 'N', 'B', 'Q', 'K', 'B', 'N', 'R'],
    ];
    turn = 'white';
    gameOver = false;
    result = '';
    plyCount = 0;
  }

  void loadFromFen(String fen) {
    final parts = fen.trim().split(' ');
    if (parts.isEmpty) {
      reset();
      return;
    }
    final rows = parts[0].split('/');
    if (rows.length != 8) {
      reset();
      return;
    }
    final newBoard = List.generate(8, (_) => List.filled(8, ''));
    for (var r = 0; r < 8; r++) {
      final row = rows[r];
      var file = 0;
      for (var i = 0; i < row.length; i++) {
        final ch = row[i];
        final digit = int.tryParse(ch);
        if (digit != null) {
          file += digit;
        } else {
          if (file >= 0 && file < 8) {
            newBoard[r][file] = ch;
          }
          file += 1;
        }
      }
    }
    board = newBoard;
    if (parts.length > 1) {
      turn = parts[1] == 'b' ? 'black' : 'white';
    } else {
      turn = 'white';
    }
    gameOver = false;
    result = '';
    plyCount = 0;
  }

  bool isWhitePiece(String p) => p.isNotEmpty && p == p.toUpperCase();
  bool isBlackPiece(String p) => p.isNotEmpty && p == p.toLowerCase();

  bool isMyPiece(String p, String color) {
    if (p.isEmpty) return false;
    return color == 'white' ? isWhitePiece(p) : isBlackPiece(p);
  }

  bool isOpponentPiece(String p, String color) {
    if (p.isEmpty) return false;
    return color == 'white' ? isBlackPiece(p) : isWhitePiece(p);
  }

  bool inBounds(int r, int c) => r >= 0 && r < 8 && c >= 0 && c < 8;

  bool applyMove(String from, String to) {
    if (gameOver) return false;
    final fromSq = _parseSquare(from);
    final toSq = _parseSquare(to);
    if (fromSq == null || toSq == null) return false;

    final moves = legalMovesFrom(fromSq.$1, fromSq.$2, turn);
    final allowed = moves.any((m) => m.$1 == toSq.$1 && m.$2 == toSq.$2);
    if (!allowed) return false;

    _makeMove(fromSq.$1, fromSq.$2, toSq.$1, toSq.$2);
    plyCount += 1;
    _updateResult();
    return true;
  }

  List<(int, int)> legalMovesFrom(int r, int c, String color) {
    final p = board[r][c];
    if (!isMyPiece(p, color)) return [];
    final pseudo = _pseudoMoves(r, c, p);
    final legal = <(int, int)>[];
    for (final move in pseudo) {
      final clone = _clone();
      clone._makeMove(r, c, move.$1, move.$2);
      if (!clone.isInCheck(color)) {
        legal.add(move);
      }
    }
    return legal;
  }

  bool hasAnyLegalMove(String color) {
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (!isMyPiece(board[r][c], color)) continue;
        if (legalMovesFrom(r, c, color).isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  bool isInCheck(String color) {
    final king = _findKing(color);
    if (king == null) return false;
    final opponent = color == 'white' ? 'black' : 'white';
    return _squareAttacked(king.$1, king.$2, opponent);
  }

  void _updateResult() {
    if (hasAnyLegalMove(turn)) {
      return;
    }
    if (isInCheck(turn)) {
      final winner = turn == 'white' ? 'black' : 'white';
      gameOver = true;
      result = 'checkmate: $winner wins';
    } else {
      gameOver = true;
      result = 'draw: stalemate';
    }
  }

  void _makeMove(int fr, int fc, int tr, int tc) {
    final piece = board[fr][fc];
    board[fr][fc] = '';
    board[tr][tc] = piece;

    if (piece.toLowerCase() == 'p') {
      final promoRank = isWhitePiece(piece) ? 0 : 7;
      if (tr == promoRank) {
        board[tr][tc] = isWhitePiece(piece) ? 'Q' : 'q';
      }
    }

    turn = turn == 'white' ? 'black' : 'white';
  }

  List<(int, int)> _pseudoMoves(int r, int c, String piece) {
    final p = piece.toLowerCase();
    switch (p) {
      case 'p':
        return _pawnMoves(r, c, piece);
      case 'n':
        return _knightMoves(r, c, piece);
      case 'b':
        return _sliderMoves(r, c, piece, const [
          (1, 1),
          (1, -1),
          (-1, 1),
          (-1, -1),
        ]);
      case 'r':
        return _sliderMoves(r, c, piece, const [
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ]);
      case 'q':
        return _sliderMoves(r, c, piece, const [
          (1, 1),
          (1, -1),
          (-1, 1),
          (-1, -1),
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ]);
      case 'k':
        return _kingMoves(r, c, piece);
      default:
        return [];
    }
  }

  List<(int, int)> _pawnMoves(int r, int c, String piece) {
    final moves = <(int, int)>[];
    final dir = isWhitePiece(piece) ? -1 : 1;
    final startRank = isWhitePiece(piece) ? 6 : 1;
    final color = isWhitePiece(piece) ? 'white' : 'black';

    final oneR = r + dir;
    if (inBounds(oneR, c) && board[oneR][c].isEmpty) {
      moves.add((oneR, c));
      final twoR = r + 2 * dir;
      if (r == startRank && board[twoR][c].isEmpty) {
        moves.add((twoR, c));
      }
    }

    for (final dc in const [-1, 1]) {
      final nr = r + dir;
      final nc = c + dc;
      if (inBounds(nr, nc) && isOpponentPiece(board[nr][nc], color)) {
        moves.add((nr, nc));
      }
    }

    return moves;
  }

  List<(int, int)> _knightMoves(int r, int c, String piece) {
    const deltas = [
      (2, 1),
      (2, -1),
      (-2, 1),
      (-2, -1),
      (1, 2),
      (1, -2),
      (-1, 2),
      (-1, -2),
    ];
    final moves = <(int, int)>[];
    final color = isWhitePiece(piece) ? 'white' : 'black';
    for (final d in deltas) {
      final nr = r + d.$1;
      final nc = c + d.$2;
      if (!inBounds(nr, nc)) continue;
      if (board[nr][nc].isEmpty || isOpponentPiece(board[nr][nc], color)) {
        moves.add((nr, nc));
      }
    }
    return moves;
  }

  List<(int, int)> _kingMoves(int r, int c, String piece) {
    final moves = <(int, int)>[];
    final color = isWhitePiece(piece) ? 'white' : 'black';
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final nr = r + dr;
        final nc = c + dc;
        if (!inBounds(nr, nc)) continue;
        if (board[nr][nc].isEmpty || isOpponentPiece(board[nr][nc], color)) {
          moves.add((nr, nc));
        }
      }
    }
    return moves;
  }

  List<(int, int)> _sliderMoves(
    int r,
    int c,
    String piece,
    List<(int, int)> deltas,
  ) {
    final moves = <(int, int)>[];
    final color = isWhitePiece(piece) ? 'white' : 'black';
    for (final d in deltas) {
      var nr = r + d.$1;
      var nc = c + d.$2;
      while (inBounds(nr, nc)) {
        if (board[nr][nc].isEmpty) {
          moves.add((nr, nc));
        } else {
          if (isOpponentPiece(board[nr][nc], color)) {
            moves.add((nr, nc));
          }
          break;
        }
        nr += d.$1;
        nc += d.$2;
      }
    }
    return moves;
  }

  (int, int)? _findKing(String color) {
    final target = color == 'white' ? 'K' : 'k';
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (board[r][c] == target) {
          return (r, c);
        }
      }
    }
    return null;
  }

  bool _squareAttacked(int r, int c, String byColor) {
    for (var i = 0; i < 8; i++) {
      for (var j = 0; j < 8; j++) {
        if (!isMyPiece(board[i][j], byColor)) continue;
        final piece = board[i][j];
        final attacks = _pseudoMoves(i, j, piece);
        if (attacks.any((m) => m.$1 == r && m.$2 == c)) {
          return true;
        }
      }
    }
    return false;
  }

  (int, int)? _parseSquare(String square) {
    if (square.length != 2) return null;
    final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = int.tryParse(square[1]);
    if (rank == null) return null;
    final r = 8 - rank;
    if (!inBounds(r, file)) return null;
    return (r, file);
  }

  LocalChessGame _clone() {
    final clone = LocalChessGame();
    clone.board = board.map((row) => row.toList()).toList();
    clone.turn = turn;
    clone.gameOver = gameOver;
    clone.result = result;
    return clone;
  }
}

class LocalBot {
  LocalBot({required this.color, Random? random}) : _random = random ?? Random();

  final String color;
  final Random _random;

  (String, String)? pickMove(LocalChessGame game) {
    final moves = <(int, int, int, int)>[];
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (!game.isMyPiece(game.board[r][c], color)) continue;
        for (final m in game.legalMovesFrom(r, c, color)) {
          moves.add((r, c, m.$1, m.$2));
        }
      }
    }
    if (moves.isEmpty) return null;
    final choice = moves[_random.nextInt(moves.length)];
    return (_toSquare(choice.$1, choice.$2), _toSquare(choice.$3, choice.$4));
  }

  String _toSquare(int r, int c) {
    final file = String.fromCharCode('a'.codeUnitAt(0) + c);
    final rank = (8 - r).toString();
    return '$file$rank';
  }
}
