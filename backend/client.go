package main

import (
	"encoding/json"
	"time"

	"github.com/gorilla/websocket"
)

func newClient(conn *websocket.Conn) *Client {
	return &Client{
		id:   randomID(10),
		name: "Player",
		conn: conn,
		send: make(chan Outgoing, 16),
	}
}

func (h *Hub) handleClient(c *Client) {
	defer func() {
		h.cleanupClient(c)
		_ = c.conn.Close()
		close(c.send)
	}()

	c.conn.SetReadLimit(4096)
	_ = c.conn.SetReadDeadline(time.Now().Add(60 * time.Second))
	c.conn.SetPongHandler(func(string) error {
		_ = c.conn.SetReadDeadline(time.Now().Add(60 * time.Second))
		return nil
	})

	for {
		var msg Message
		if err := c.conn.ReadJSON(&msg); err != nil {
			return
		}
		h.routeMessage(c, msg)
	}
}

func (h *Hub) routeMessage(c *Client, msg Message) {
	switch msg.Type {
	case "join_public":
		var payload struct {
			Name string `json:"name"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		if payload.Name != "" {
			c.name = payload.Name
		}
		h.joinPublic(c)
	case "create_private":
		var payload struct {
			Name string `json:"name"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		if payload.Name != "" {
			c.name = payload.Name
		}
		h.createPrivate(c)
	case "join_private":
		var payload struct {
			Name string `json:"name"`
			Code string `json:"code"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		if payload.Name != "" {
			c.name = payload.Name
		}
		h.joinPrivate(c, payload.Code)
	case "play_bot":
		var payload struct {
			Name string `json:"name"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		if payload.Name != "" {
			c.name = payload.Name
		}
		h.createBotRoom(c)
	case "make_move":
		var payload MovePayload
		_ = json.Unmarshal(msg.Data, &payload)
		h.applyMove(c, payload)
	case "restart":
		var payload struct {
			RoomID string `json:"roomId"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		h.restartGame(c, payload.RoomID)
	case "resign":
		var payload struct {
			RoomID string `json:"roomId"`
		}
		_ = json.Unmarshal(msg.Data, &payload)
		h.resignGame(c, payload.RoomID)
	case "leave":
		h.cleanupClient(c)
	case "ping":
		c.send <- Outgoing{Type: "pong"}
	default:
		c.send <- Outgoing{Type: "error", Data: map[string]string{"message": "unknown message type"}}
	}
}
