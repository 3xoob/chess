package main

import (
	"encoding/json"
	"log"
	"net/http"
	"sync"
	"time"

	"chess-backend/chess"

	"github.com/gorilla/websocket"
)

type Message struct {
	Type string          `json:"type"`
	Data json.RawMessage `json:"data,omitempty"`
}

type Outgoing struct {
	Type string      `json:"type"`
	Data interface{} `json:"data,omitempty"`
}

type Client struct {
	id     string
	name   string
	conn   *websocket.Conn
	send   chan Outgoing
	roomID string
	color  string
}

type Room struct {
	id          string
	code        string
	isPublic    bool
	createdAt   time.Time
	players     map[string]*Client
	playerOrder []string
	game        *chess.GameState
	botEnabled  bool
	botColor    chess.Color
}

type Hub struct {
	mu     sync.Mutex
	rooms  map[string]*Room
	queue  []*Client
	logger *log.Logger
}

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true },
}
