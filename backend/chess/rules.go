package chess

func (g *GameState) hasAnyLegalMove(color Color) bool {
	for r := 0; r < 8; r++ {
		for f := 0; f < 8; f++ {
			piece := g.Board[r][f]
			if piece.Type == Empty || piece.Color != color {
				continue
			}
			moves := g.legalMovesFrom(Square{f, r})
			if len(moves) > 0 {
				return true
			}
		}
	}
	return false
}

func (g *GameState) isInCheck(color Color) bool {
	kingSq, ok := g.findKing(color)
	if !ok {
		return false
	}
	return g.squareAttacked(kingSq, opposite(color))
}

func (g *GameState) squareAttacked(sq Square, by Color) bool {
	for r := 0; r < 8; r++ {
		for f := 0; f < 8; f++ {
			piece := g.Board[r][f]
			if piece.Type == Empty || piece.Color != by {
				continue
			}
			from := Square{f, r}
			if g.pieceAttacksSquare(from, piece, sq) {
				return true
			}
		}
	}
	return false
}

func (g *GameState) findKing(color Color) (Square, bool) {
	for r := 0; r < 8; r++ {
		for f := 0; f < 8; f++ {
			piece := g.Board[r][f]
			if piece.Type == King && piece.Color == color {
				return Square{f, r}, true
			}
		}
	}
	return Square{}, false
}

func (g *GameState) isEmpty(sq Square) bool {
	return g.Board[sq.Rank][sq.File].Type == Empty
}

func (g *GameState) clone() *GameState {
	copyState := *g
	if g.EnPassant != nil {
		ep := *g.EnPassant
		copyState.EnPassant = &ep
	}
	return &copyState
}

func (g *GameState) pieceAttacksSquare(from Square, piece Piece, target Square) bool {
	switch piece.Type {
	case Pawn:
		dir := -1
		if piece.Color == Black {
			dir = 1
		}
		return target.Rank == from.Rank+dir && (target.File == from.File-1 || target.File == from.File+1)
	case Knight:
		df := abs(from.File - target.File)
		dr := abs(from.Rank - target.Rank)
		return (df == 2 && dr == 1) || (df == 1 && dr == 2)
	case Bishop:
		return g.clearDiagonal(from, target)
	case Rook:
		return g.clearStraight(from, target)
	case Queen:
		return g.clearDiagonal(from, target) || g.clearStraight(from, target)
	case King:
		return abs(from.File-target.File) <= 1 && abs(from.Rank-target.Rank) <= 1
	default:
		return false
	}
}

func (g *GameState) clearDiagonal(from Square, to Square) bool {
	df := to.File - from.File
	dr := to.Rank - from.Rank
	if abs(df) != abs(dr) || df == 0 {
		return false
	}
	stepF := df / abs(df)
	stepR := dr / abs(dr)
	f := from.File + stepF
	r := from.Rank + stepR
	for f != to.File && r != to.Rank {
		if !g.isEmpty(Square{f, r}) {
			return false
		}
		f += stepF
		r += stepR
	}
	return true
}

func (g *GameState) clearStraight(from Square, to Square) bool {
	if from.File != to.File && from.Rank != to.Rank {
		return false
	}
	if from.File == to.File {
		step := 1
		if to.Rank < from.Rank {
			step = -1
		}
		for r := from.Rank + step; r != to.Rank; r += step {
			if !g.isEmpty(Square{from.File, r}) {
				return false
			}
		}
		return true
	}
	step := 1
	if to.File < from.File {
		step = -1
	}
	for f := from.File + step; f != to.File; f += step {
		if !g.isEmpty(Square{f, from.Rank}) {
			return false
		}
	}
	return true
}

func (g *GameState) isInsufficientMaterial() bool {
	pieces := []Piece{}
	for r := 0; r < 8; r++ {
		for f := 0; f < 8; f++ {
			p := g.Board[r][f]
			if p.Type != Empty {
				pieces = append(pieces, p)
			}
		}
	}

	if len(pieces) == 2 {
		return true
	}

	if len(pieces) == 3 {
		for _, p := range pieces {
			if p.Type == Bishop || p.Type == Knight {
				return true
			}
		}
	}

	if len(pieces) == 4 {
		var bishops []Square
		for r := 0; r < 8; r++ {
			for f := 0; f < 8; f++ {
				p := g.Board[r][f]
				if p.Type == Bishop {
					bishops = append(bishops, Square{f, r})
				}
			}
		}
		if len(bishops) == 2 {
			sameColor := (bishops[0].File+bishops[0].Rank)%2 == (bishops[1].File+bishops[1].Rank)%2
			if sameColor {
				return true
			}
		}
	}

	return false
}
