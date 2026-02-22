package main

import (
	"fmt"
	"time"

	"chess-backend/chess"
)

type MovePayload struct {
	RoomID    string
	From      string
	To        string
	Promotion string
}

func (h *Hub) applyMove(c *Client, payload MovePayload) {
	h.mu.Lock()

	room := h.rooms[c.roomID]
	if room == nil || room.id != payload.RoomID {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "room not found"}}
		h.mu.Unlock()
		return
	}
	if room.game == nil {
		room.game = chess.NewGame()
	}
	if room.game.GameOver {
		c.send <- Outgoing{Type: "game_over", Data: map[string]string{"result": room.game.Result}}
		h.mu.Unlock()
		return
	}
	if !playerCanMove(c, room.game.Turn) {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "not your turn"}}
		h.mu.Unlock()
		return
	}

	moveText := fmt.Sprintf("%s%s", payload.From, payload.To)
	if payload.Promotion != "" {
		moveText = fmt.Sprintf("%s%s", moveText, payload.Promotion)
	}
	move, err := chess.ParseMove(moveText)
	if err != nil {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": err.Error()}}
		h.mu.Unlock()
		return
	}
	if err := room.game.ApplyMove(move); err != nil {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": err.Error()}}
		h.mu.Unlock()
		return
	}

	h.broadcastGameStateLocked(room)
	if room.game.GameOver {
		h.broadcastLocked(room, Outgoing{Type: "game_over", Data: map[string]string{"result": room.game.Result}})
	} else {
		h.broadcastTurnLocked(room)
	}
	shouldBotMove := room.botEnabled && room.game.Turn == room.botColor && !room.game.GameOver
	roomID := room.id
	h.mu.Unlock()

	if shouldBotMove {
		go h.runBotMove(roomID)
	}
}

func (h *Hub) restartGame(c *Client, roomID string) {
	h.mu.Lock()
	defer h.mu.Unlock()

	room := h.rooms[c.roomID]
	if room == nil || room.id != roomID {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "room not found"}}
		return
	}
	room.game = chess.NewGame()
	h.broadcastGameStateLocked(room)
	h.broadcastTurnLocked(room)
	h.broadcastLocked(room, Outgoing{Type: "info", Data: map[string]string{"message": "new game started"}})
}

func (h *Hub) resignGame(c *Client, roomID string) {
	h.mu.Lock()
	defer h.mu.Unlock()

	room := h.rooms[c.roomID]
	if room == nil || room.id != roomID {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "room not found"}}
		return
	}
	if room.game == nil {
		room.game = chess.NewGame()
	}
	if room.game.GameOver {
		return
	}

	winner := "white"
	if c.color == "white" {
		winner = "black"
	}
	room.game.GameOver = true
	room.game.Result = fmt.Sprintf("resignation: %s wins", winner)
	h.broadcastLocked(room, Outgoing{Type: "game_over", Data: map[string]string{"result": room.game.Result}})
}

func (h *Hub) runBotMove(roomID string) {
	time.Sleep(400 * time.Millisecond)
	h.mu.Lock()
	defer h.mu.Unlock()

	room := h.rooms[roomID]
	if room == nil || !room.botEnabled || room.game == nil || room.game.GameOver {
		return
	}
	if room.game.Turn != room.botColor {
		return
	}

	moves := room.game.AllLegalMoves(room.botColor)
	if len(moves) == 0 {
		return
	}

	index := randomIndex(len(moves))
	move := moves[index]
	_ = room.game.ApplyMove(move)

	h.broadcastGameStateLocked(room)
	if room.game.GameOver {
		h.broadcastLocked(room, Outgoing{Type: "game_over", Data: map[string]string{"result": room.game.Result}})
	} else {
		h.broadcastTurnLocked(room)
	}
}

func (h *Hub) broadcastTurnLocked(room *Room) {
	turn := "white"
	if room.game.Turn == chess.Black {
		turn = "black"
	}
	h.broadcastLocked(room, Outgoing{Type: "turn", Data: map[string]string{"turn": turn}})
}

func (h *Hub) broadcastGameStateLocked(room *Room) {
	state := serializeGame(room.game)
	h.broadcastLocked(room, Outgoing{Type: "game_state", Data: state})
}

func (h *Hub) broadcastLocked(room *Room, msg Outgoing) {
	for _, p := range room.players {
		p.send <- msg
	}
}
