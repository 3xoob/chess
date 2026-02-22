package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gorilla/websocket"
)

func TestHealthEndpoint(t *testing.T) {
	hub := newHub()
	server := httptest.NewServer(newServer(hub))
	defer server.Close()

	resp, err := http.Get(server.URL + "/health")
	if err != nil {
		t.Fatalf("health request failed: %v", err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200, got %d", resp.StatusCode)
	}
}

func TestPublicMatchmakingFlow(t *testing.T) {
	hub := newHub()
	server := httptest.NewServer(newServer(hub))
	defer server.Close()

	wsURL := "ws" + strings.TrimPrefix(server.URL, "http") + "/ws"

	c1, _, err := websocket.DefaultDialer.Dial(wsURL, nil)
	if err != nil {
		t.Fatalf("dial client1: %v", err)
	}
	defer c1.Close()

	c2, _, err := websocket.DefaultDialer.Dial(wsURL, nil)
	if err != nil {
		t.Fatalf("dial client2: %v", err)
	}
	defer c2.Close()

	joinMsg := func(name string) map[string]interface{} {
		return map[string]interface{}{
			"type": "join_public",
			"data": map[string]string{"name": name},
		}
	}

	_ = c1.WriteJSON(joinMsg("Alice"))
	_ = c2.WriteJSON(joinMsg("Bob"))

	readWithTimeout := func(c *websocket.Conn) (Message, error) {
		_ = c.SetReadDeadline(time.Now().Add(2 * time.Second))
		var msg Message
		err := c.ReadJSON(&msg)
		return msg, err
	}

	expectRoomJoined := func(msg Message) (string, string) {
		if msg.Type != "room_joined" {
			t.Fatalf("expected room_joined, got %s", msg.Type)
		}
		var data struct {
			RoomID string `json:"roomId"`
			Color  string `json:"color"`
		}
		if err := json.Unmarshal(msg.Data, &data); err != nil {
			t.Fatalf("invalid room_joined payload: %v", err)
		}
		if data.RoomID == "" {
			t.Fatalf("roomId empty")
		}
		if data.Color != "white" && data.Color != "black" {
			t.Fatalf("unexpected color %q", data.Color)
		}
		return data.RoomID, data.Color
	}

	// Each client can receive a queue_status followed by room_joined.
	var c1Room, c1Color, c2Room, c2Color string
	for i := 0; i < 2; i++ {
		msg, err := readWithTimeout(c1)
		if err != nil {
			t.Fatalf("read client1: %v", err)
		}
		if msg.Type == "room_joined" {
			c1Room, c1Color = expectRoomJoined(msg)
		}
	}
	for i := 0; i < 2; i++ {
		msg, err := readWithTimeout(c2)
		if err != nil {
			t.Fatalf("read client2: %v", err)
		}
		if msg.Type == "room_joined" {
			c2Room, c2Color = expectRoomJoined(msg)
		}
	}

	if c1Room == "" || c2Room == "" {
		t.Fatalf("missing room_joined messages")
	}
	if c1Room != c2Room {
		t.Fatalf("clients joined different rooms: %s vs %s", c1Room, c2Room)
	}
	if c1Color == c2Color {
		t.Fatalf("expected different colors, got %s and %s", c1Color, c2Color)
	}
}
