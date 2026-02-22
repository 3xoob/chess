package main

import (
	"time"

	"chess-backend/chess"

	"github.com/google/uuid"
)

func newHub() *Hub {
	return &Hub{
		rooms:  make(map[string]*Room),
		queue:  make([]*Client, 0),
		logger: logDefault(),
	}
}

func (h *Hub) joinPublic(c *Client) {
	h.mu.Lock()
	defer h.mu.Unlock()

	h.removeFromQueue(c)
	if c.roomID != "" {
		h.leaveRoomLocked(c)
	}

	if len(h.queue) > 0 {
		opponent := h.queue[0]
		h.queue = h.queue[1:]

		room := h.createRoomLocked(true)
		h.addPlayerLocked(room, opponent, "white")
		h.addPlayerLocked(room, c, "black")

		h.notifyRoomLocked(room)
		return
	}

	h.queue = append(h.queue, c)
	c.send <- Outgoing{Type: "queue_status", Data: map[string]string{"message": "waiting for opponent"}}
}

func (h *Hub) createPrivate(c *Client) {
	h.mu.Lock()
	defer h.mu.Unlock()

	h.removeFromQueue(c)
	if c.roomID != "" {
		h.leaveRoomLocked(c)
	}

	room := h.createRoomLocked(false)
	h.addPlayerLocked(room, c, "white")

	c.send <- Outgoing{
		Type: "room_created",
		Data: map[string]string{
			"roomId": room.id,
			"code":   room.code,
			"color":  c.color,
		},
	}
}

func (h *Hub) joinPrivate(c *Client, code string) {
	h.mu.Lock()
	defer h.mu.Unlock()

	h.removeFromQueue(c)
	if c.roomID != "" {
		h.leaveRoomLocked(c)
	}

	room := h.findRoomByCodeLocked(code)
	if room == nil {
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "room not found"}}
		return
	}
	if len(room.players) >= 2 {
		c.send <- Outgoing{Type: "room_full"}
		return
	}

	h.addPlayerLocked(room, c, "black")
	h.notifyRoomLocked(room)
}

func (h *Hub) createBotRoom(c *Client) {
	h.mu.Lock()
	defer h.mu.Unlock()

	h.removeFromQueue(c)
	if c.roomID != "" {
		h.leaveRoomLocked(c)
	}

	room := h.createRoomLocked(false)
	room.botEnabled = true
	room.botColor = chess.Black
	h.addPlayerLocked(room, c, "white")

	c.send <- Outgoing{
		Type: "room_joined",
		Data: map[string]string{
			"roomId":       room.id,
			"color":        c.color,
			"opponentName": "Bot",
		},
	}
	h.broadcastGameStateLocked(room)
	h.broadcastTurnLocked(room)
}

func (h *Hub) notifyRoomLocked(room *Room) {
	if len(room.players) < 2 {
		return
	}

	for _, p := range room.players {
		p.send <- Outgoing{
			Type: "room_joined",
			Data: map[string]string{
				"roomId":       room.id,
				"color":        p.color,
				"opponentName": opponentName(p, room),
			},
		}
	}

	if room.game == nil {
		room.game = chess.NewGame()
	}
	h.broadcastGameStateLocked(room)
}

func (h *Hub) createRoomLocked(isPublic bool) *Room {
	id := uuid.NewString()
	code := randomCode(5)
	room := &Room{
		id:        id,
		code:      code,
		isPublic:  isPublic,
		createdAt: time.Now(),
		players:   make(map[string]*Client),
		game:      chess.NewGame(),
	}
	h.rooms[id] = room
	return room
}

func (h *Hub) addPlayerLocked(room *Room, c *Client, color string) {
	room.players[c.id] = c
	room.playerOrder = append(room.playerOrder, c.id)
	c.roomID = room.id
	c.color = color
}

func (h *Hub) findRoomByCodeLocked(code string) *Room {
	for _, r := range h.rooms {
		if r.code == code {
			return r
		}
	}
	return nil
}

func (h *Hub) cleanupClient(c *Client) {
	h.mu.Lock()
	defer h.mu.Unlock()

	h.removeFromQueue(c)
	if c.roomID != "" {
		h.leaveRoomLocked(c)
	}
}

func (h *Hub) removeFromQueue(c *Client) {
	for i, q := range h.queue {
		if q.id == c.id {
			h.queue = append(h.queue[:i], h.queue[i+1:]...)
			return
		}
	}
}

func (h *Hub) leaveRoomLocked(c *Client) {
	room := h.rooms[c.roomID]
	if room == nil {
		c.roomID = ""
		return
	}

	delete(room.players, c.id)
	if len(room.players) == 0 {
		delete(h.rooms, room.id)
		c.roomID = ""
		return
	}

	for _, p := range room.players {
		p.send <- Outgoing{Type: "opponent_left"}
		p.roomID = ""
	}

	delete(h.rooms, room.id)
	c.roomID = ""
}
