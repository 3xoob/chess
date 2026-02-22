package main

import (
	"fmt"
	"log"
	"net/http"
)

func main() {
	hub := newHub()
	mux := newServer(hub)

	addr := ":8080"
	fmt.Printf("Chess backend listening on %s\n", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}
