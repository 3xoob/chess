package main

import (
	"crypto/rand"
	"log"
	"math/big"
	"strings"

	"chess-backend/chess"
)

func logDefault() *log.Logger {
	return log.Default()
}

func opponentName(c *Client, room *Room) string {
	for _, p := range room.players {
		if p.id != c.id {
			if p.name == "" {
				return "Opponent"
			}
			return p.name
		}
	}
	return "Opponent"
}

func serializeGame(g *chess.GameState) map[string]interface{} {
	board := make([][]string, 8)
	for r := 0; r < 8; r++ {
		row := make([]string, 8)
		for f := 0; f < 8; f++ {
			p := g.Board[r][f]
			row[f] = pieceToString(p)
		}
		board[r] = row
	}
	turn := "white"
	if g.Turn == chess.Black {
		turn = "black"
	}
	return map[string]interface{}{
		"board":  board,
		"turn":   turn,
		"over":   g.GameOver,
		"result": g.Result,
	}
}

func pieceToString(p chess.Piece) string {
	if p.Type == chess.Empty {
		return ""
	}
	pieceChar := map[chess.PieceType]string{
		chess.Pawn:   "p",
		chess.Knight: "n",
		chess.Bishop: "b",
		chess.Rook:   "r",
		chess.Queen:  "q",
		chess.King:   "k",
	}[p.Type]
	if p.Color == chess.White {
		return strings.ToUpper(pieceChar)
	}
	return pieceChar
}

func playerCanMove(c *Client, turn chess.Color) bool {
	if turn == chess.White {
		return c.color == "white"
	}
	if turn == chess.Black {
		return c.color == "black"
	}
	return false
}

func randomID(n int) string {
	return randomString(n, "abcdefghijklmnopqrstuvwxyz0123456789")
}

func randomCode(n int) string {
	return randomString(n, "ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
}

func randomString(n int, charset string) string {
	b := make([]byte, n)
	for i := range b {
		num, _ := rand.Int(rand.Reader, big.NewInt(int64(len(charset))))
		b[i] = charset[num.Int64()]
	}
	return string(b)
}

func randomIndex(n int) int {
	if n <= 1 {
		return 0
	}
	num, _ := rand.Int(rand.Reader, big.NewInt(int64(n)))
	return int(num.Int64())
}
