package chess

import "errors"

func isOnBoard(s Square) bool {
	return s.File >= 0 && s.File < 8 && s.Rank >= 0 && s.Rank < 8
}

func opposite(c Color) Color {
	if c == White {
		return Black
	}
	if c == Black {
		return White
	}
	return NoColor
}

func abs(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

func parseSquare(text string) (Square, error) {
	if len(text) != 2 {
		return Square{}, errors.New("invalid square format")
	}
	file := int(text[0] - 'a')
	rank := int(text[1] - '1')
	if file < 0 || file > 7 || rank < 0 || rank > 7 {
		return Square{}, errors.New("invalid square")
	}
	return Square{File: file, Rank: 7 - rank}, nil
}

func promotionFromChar(ch byte) PieceType {
	switch ch {
	case 'q':
		return Queen
	case 'r':
		return Rook
	case 'b':
		return Bishop
	case 'n':
		return Knight
	default:
		return Queen
	}
}

func moveInList(m Move, list []Move) bool {
	for _, mv := range list {
		if mv.From == m.From && mv.To == m.To {
			if mv.Promotion == Empty || m.Promotion == Empty || mv.Promotion == m.Promotion {
				return true
			}
		}
	}
	return false
}
