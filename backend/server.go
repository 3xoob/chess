package main

import (
	"net/http"
	"time"

	"github.com/gorilla/websocket"
)

func newServer(hub *Hub) *http.ServeMux {
	mux := http.NewServeMux()

	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok"))
	})

	mux.HandleFunc("/ws", func(w http.ResponseWriter, r *http.Request) {
		conn, err := upgrader.Upgrade(w, r, nil)
		if err != nil {
			return
		}

		client := newClient(conn)
		go writePump(conn, client)
		hub.handleClient(client)
	})

	return mux
}

func writePump(conn *websocket.Conn, client *Client) {
	ticker := time.NewTicker(30 * time.Second)
	defer ticker.Stop()
	for {
		select {
		case msg, ok := <-client.send:
			if !ok {
				return
			}
			_ = conn.WriteJSON(msg)
		case <-ticker.C:
			_ = conn.WriteMessage(websocket.PingMessage, []byte("ping"))
		}
	}
}
