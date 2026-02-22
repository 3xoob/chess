package chess

func (g *GameState) legalMovesFrom(from Square) []Move {
	piece := g.Board[from.Rank][from.File]
	if piece.Type == Empty {
		return nil
	}

	pseudo := g.pseudoMoves(from)
	legal := make([]Move, 0, len(pseudo))

	for _, mv := range pseudo {
		clone := g.clone()
		clone.applyMoveNoValidation(mv)
		if !clone.isInCheck(piece.Color) {
			legal = append(legal, mv)
		}
	}

	return legal
}

func (g *GameState) pseudoMoves(from Square) []Move {
	piece := g.Board[from.Rank][from.File]
	switch piece.Type {
	case Pawn:
		return g.pawnMoves(from)
	case Knight:
		return g.knightMoves(from)
	case Bishop:
		return g.sliderMoves(from, [][2]int{{1, 1}, {1, -1}, {-1, 1}, {-1, -1}})
	case Rook:
		return g.sliderMoves(from, [][2]int{{1, 0}, {-1, 0}, {0, 1}, {0, -1}})
	case Queen:
		return g.sliderMoves(from, [][2]int{{1, 1}, {1, -1}, {-1, 1}, {-1, -1}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}})
	case King:
		return g.kingMoves(from)
	default:
		return nil
	}
}

func (g *GameState) pawnMoves(from Square) []Move {
	piece := g.Board[from.Rank][from.File]
	dir := -1
	startRank := 6
	enemy := Black
	if piece.Color == Black {
		dir = 1
		startRank = 1
		enemy = White
	}

	moves := []Move{}
	one := Square{from.File, from.Rank + dir}
	if isOnBoard(one) && g.isEmpty(one) {
		moves = append(moves, g.pawnMove(from, one, piece.Color)...)
		two := Square{from.File, from.Rank + 2*dir}
		if from.Rank == startRank && g.isEmpty(two) {
			moves = append(moves, Move{From: from, To: two})
		}
	}

	for _, df := range []int{-1, 1} {
		target := Square{from.File + df, from.Rank + dir}
		if !isOnBoard(target) {
			continue
		}
		targetPiece := g.Board[target.Rank][target.File]
		if targetPiece.Type != Empty && targetPiece.Color == enemy {
			moves = append(moves, g.pawnMove(from, target, piece.Color)...)
		}
		if g.EnPassant != nil && target == *g.EnPassant {
			moves = append(moves, Move{From: from, To: target})
		}
	}

	return moves
}

func (g *GameState) knightMoves(from Square) []Move {
	piece := g.Board[from.Rank][from.File]
	deltas := [][2]int{{2, 1}, {2, -1}, {-2, 1}, {-2, -1}, {1, 2}, {1, -2}, {-1, 2}, {-1, -2}}
	moves := []Move{}
	for _, d := range deltas {
		to := Square{from.File + d[0], from.Rank + d[1]}
		if !isOnBoard(to) {
			continue
		}
		if g.isEmpty(to) || g.Board[to.Rank][to.File].Color != piece.Color {
			moves = append(moves, Move{From: from, To: to})
		}
	}
	return moves
}

func (g *GameState) sliderMoves(from Square, dirs [][2]int) []Move {
	piece := g.Board[from.Rank][from.File]
	moves := []Move{}
	for _, d := range dirs {
		file := from.File + d[0]
		rank := from.Rank + d[1]
		for isOnBoard(Square{file, rank}) {
			to := Square{file, rank}
			if g.isEmpty(to) {
				moves = append(moves, Move{From: from, To: to})
			} else {
				if g.Board[rank][file].Color != piece.Color {
					moves = append(moves, Move{From: from, To: to})
				}
				break
			}
			file += d[0]
			rank += d[1]
		}
	}
	return moves
}

func (g *GameState) kingMoves(from Square) []Move {
	piece := g.Board[from.Rank][from.File]
	moves := []Move{}
	for df := -1; df <= 1; df++ {
		for dr := -1; dr <= 1; dr++ {
			if df == 0 && dr == 0 {
				continue
			}
			to := Square{from.File + df, from.Rank + dr}
			if !isOnBoard(to) {
				continue
			}
			if g.isEmpty(to) || g.Board[to.Rank][to.File].Color != piece.Color {
				moves = append(moves, Move{From: from, To: to})
			}
		}
	}

	if piece.Color == White {
		if g.Castling.WhiteKingSide && g.canCastle(from, Square{6, 7}, []Square{{5, 7}, {6, 7}}, Black) {
			moves = append(moves, Move{From: from, To: Square{6, 7}})
		}
		if g.Castling.WhiteQueenSide && g.canCastle(from, Square{2, 7}, []Square{{3, 7}, {2, 7}}, Black) {
			moves = append(moves, Move{From: from, To: Square{2, 7}})
		}
	} else {
		if g.Castling.BlackKingSide && g.canCastle(from, Square{6, 0}, []Square{{5, 0}, {6, 0}}, White) {
			moves = append(moves, Move{From: from, To: Square{6, 0}})
		}
		if g.Castling.BlackQueenSide && g.canCastle(from, Square{2, 0}, []Square{{3, 0}, {2, 0}}, White) {
			moves = append(moves, Move{From: from, To: Square{2, 0}})
		}
	}

	return moves
}

func (g *GameState) canCastle(from Square, to Square, path []Square, enemy Color) bool {
	if g.isInCheck(g.Turn) {
		return false
	}

	rookFile := 0
	if to.File == 6 {
		rookFile = 7
	}
	rook := g.Board[from.Rank][rookFile]
	if rook.Type != Rook || rook.Color != g.Turn {
		return false
	}

	for _, sq := range path {
		if !g.isEmpty(sq) {
			return false
		}
	}

	if g.squareAttacked(from, enemy) {
		return false
	}
	for _, sq := range path {
		if g.squareAttacked(sq, enemy) {
			return false
		}
	}
	return true
}

