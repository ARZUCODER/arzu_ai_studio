package main

import (
	"fmt"
	"log"
	"net/http"
)

func main() {
	http.HandleFunc("/api/status", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		fmt.Fprintf(w, `{"status": "ARZU AI STUDIO Backend is running locally"}`)
	})

	port := ":8080"
	log.Fatal(http.ListenAndServe(port, nil))
}