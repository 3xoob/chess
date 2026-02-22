package chess

type Color int

type PieceType int

const (
	NoColor Color = iota
	White
	Black
)

const (
	Empty PieceType = iota
	Pawn
	Knight
	Bishop
	Rook
	Queen
	King
)

type Piece struct {
	Type  PieceType
	Color Color
}

type Square struct {
	File int
	Rank int
}

type Move struct {
	From      Square
	To        Square
	Promotion PieceType
}

type CastlingRights struct {
	WhiteKingSide  bool
	WhiteQueenSide bool
	BlackKingSide  bool
	BlackQueenSide bool
}

type GameState struct {
	Board     [8][8]Piece
	Turn      Color
	Castling  CastlingRights
	EnPassant *Square
	Halfmove  int
	Fullmove  int
	Result    string
	GameOver  bool
	LastMove  *Move
}
