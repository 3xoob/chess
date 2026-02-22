package chess

func (g *GameState) applyMoveNoValidation(m Move) {
	piece := g.Board[m.From.Rank][m.From.File]
	target := g.Board[m.To.Rank][m.To.File]

	g.EnPassant = nil

	if piece.Type == Pawn && m.From.File != m.To.File && target.Type == Empty {
		dir := -1
		if piece.Color == Black {
			dir = 1
		}
		captureSquare := Square{m.To.File, m.To.Rank - dir}
		g.Board[captureSquare.Rank][captureSquare.File] = Piece{Empty, NoColor}
	}

	if piece.Type == King {
		if piece.Color == White {
			g.Castling.WhiteKingSide = false
			g.Castling.WhiteQueenSide = false
		} else {
			g.Castling.BlackKingSide = false
			g.Castling.BlackQueenSide = false
		}
		if abs(m.To.File-m.From.File) == 2 {
			if m.To.File == 6 {
				rookFrom := Square{7, m.From.Rank}
				rookTo := Square{5, m.From.Rank}
				g.Board[rookTo.Rank][rookTo.File] = g.Board[rookFrom.Rank][rookFrom.File]
				g.Board[rookFrom.Rank][rookFrom.File] = Piece{Empty, NoColor}
			} else if m.To.File == 2 {
				rookFrom := Square{0, m.From.Rank}
				rookTo := Square{3, m.From.Rank}
				g.Board[rookTo.Rank][rookTo.File] = g.Board[rookFrom.Rank][rookFrom.File]
				g.Board[rookFrom.Rank][rookFrom.File] = Piece{Empty, NoColor}
			}
		}
	}

	if piece.Type == Rook {
		if piece.Color == White {
			if m.From.File == 0 && m.From.Rank == 7 {
				g.Castling.WhiteQueenSide = false
			}
			if m.From.File == 7 && m.From.Rank == 7 {
				g.Castling.WhiteKingSide = false
			}
		} else {
			if m.From.File == 0 && m.From.Rank == 0 {
				g.Castling.BlackQueenSide = false
			}
			if m.From.File == 7 && m.From.Rank == 0 {
				g.Castling.BlackKingSide = false
			}
		}
	}

	if target.Type == Rook {
		if target.Color == White {
			if m.To.File == 0 && m.To.Rank == 7 {
				g.Castling.WhiteQueenSide = false
			}
			if m.To.File == 7 && m.To.Rank == 7 {
				g.Castling.WhiteKingSide = false
			}
		} else if target.Color == Black {
			if m.To.File == 0 && m.To.Rank == 0 {
				g.Castling.BlackQueenSide = false
			}
			if m.To.File == 7 && m.To.Rank == 0 {
				g.Castling.BlackKingSide = false
			}
		}
	}

	g.Board[m.To.Rank][m.To.File] = piece
	g.Board[m.From.Rank][m.From.File] = Piece{Empty, NoColor}

	if piece.Type == Pawn {
		if abs(m.To.Rank-m.From.Rank) == 2 {
			pass := Square{m.From.File, (m.From.Rank + m.To.Rank) / 2}
			g.EnPassant = &pass
		}
		promoRank := 0
		if piece.Color == Black {
			promoRank = 7
		}
		if m.To.Rank == promoRank {
			promoteTo := m.Promotion
			if promoteTo == Empty {
				promoteTo = Queen
			}
			g.Board[m.To.Rank][m.To.File] = Piece{promoteTo, piece.Color}
		}
	}

	if target.Type != Empty || piece.Type == Pawn {
		g.Halfmove = 0
	} else {
		g.Halfmove++
	}

	if g.Turn == Black {
		g.Fullmove++
	}
	g.Turn = opposite(g.Turn)
}

func (g *GameState) pawnMove(from Square, to Square, color Color) []Move {
	promoRank := 0
	if color == Black {
		promoRank = 7
	}
	if to.Rank != promoRank {
		return []Move{{From: from, To: to}}
	}
	return []Move{
		{From: from, To: to, Promotion: Queen},
		{From: from, To: to, Promotion: Rook},
		{From: from, To: to, Promotion: Bishop},
		{From: from, To: to, Promotion: Knight},
	}
}
