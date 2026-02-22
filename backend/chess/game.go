package chess

import (
	"errors"
	"fmt"
	"strings"
)

func NewGame() *GameState {
	g := &GameState{
		Turn:     White,
		Halfmove: 0,
		Fullmove: 1,
		Castling: CastlingRights{
			WhiteKingSide:  true,
			WhiteQueenSide: true,
			BlackKingSide:  true,
			BlackQueenSide: true,
		},
	}

	g.Board[0] = [8]Piece{
		{Rook, Black}, {Knight, Black}, {Bishop, Black}, {Queen, Black}, {King, Black}, {Bishop, Black}, {Knight, Black}, {Rook, Black},
	}
	g.Board[1] = [8]Piece{
		{Pawn, Black}, {Pawn, Black}, {Pawn, Black}, {Pawn, Black}, {Pawn, Black}, {Pawn, Black}, {Pawn, Black}, {Pawn, Black},
	}
	for r := 2; r <= 5; r++ {
		for f := 0; f < 8; f++ {
			g.Board[r][f] = Piece{Empty, NoColor}
		}
	}
	g.Board[6] = [8]Piece{
		{Pawn, White}, {Pawn, White}, {Pawn, White}, {Pawn, White}, {Pawn, White}, {Pawn, White}, {Pawn, White}, {Pawn, White},
	}
	g.Board[7] = [8]Piece{
		{Rook, White}, {Knight, White}, {Bishop, White}, {Queen, White}, {King, White}, {Bishop, White}, {Knight, White}, {Rook, White},
	}

	return g
}

func (g *GameState) AllLegalMoves(color Color) []Move {
	moves := []Move{}
	for r := 0; r < 8; r++ {
		for f := 0; f < 8; f++ {
			piece := g.Board[r][f]
			if piece.Type == Empty || piece.Color != color {
				continue
			}
			from := Square{f, r}
			moves = append(moves, g.legalMovesFrom(from)...)
		}
	}
	return moves
}

func ParseMove(input string) (Move, error) {
	cleaned := strings.TrimSpace(strings.ToLower(input))
	if len(cleaned) < 4 {
		return Move{}, errors.New("invalid move format")
	}
	from, err := parseSquare(cleaned[0:2])
	if err != nil {
		return Move{}, err
	}
	to, err := parseSquare(cleaned[2:4])
	if err != nil {
		return Move{}, err
	}
	move := Move{From: from, To: to}
	if len(cleaned) >= 5 {
		move.Promotion = promotionFromChar(cleaned[4])
	}
	return move, nil
}

func (g *GameState) ApplyMove(m Move) error {
	if g.GameOver {
		return errors.New("game is already over")
	}
	if !isOnBoard(m.From) || !isOnBoard(m.To) {
		return errors.New("move out of bounds")
	}

	piece := g.Board[m.From.Rank][m.From.File]
	if piece.Type == Empty {
		return errors.New("no piece on source square")
	}
	if piece.Color != g.Turn {
		return errors.New("not your turn")
	}

	legalMoves := g.legalMovesFrom(m.From)
	if !moveInList(m, legalMoves) {
		return errors.New("illegal move")
	}

	g.applyMoveNoValidation(m)
	g.LastMove = &m
	g.updateResult()
	return nil
}

func (g *GameState) updateResult() {
	if g.isInsufficientMaterial() {
		g.GameOver = true
		g.Result = "draw: insufficient material"
		return
	}

	if g.hasAnyLegalMove(g.Turn) {
		return
	}

	if g.isInCheck(g.Turn) {
		g.GameOver = true
		winner := "white"
		if g.Turn == White {
			winner = "black"
		}
		g.Result = fmt.Sprintf("checkmate: %s wins", winner)
	} else {
		g.GameOver = true
		g.Result = "draw: stalemate"
	}
}
