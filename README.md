# Chess Duel

Full‑stack chess app with a Flutter client and a Go WebSocket backend. Includes real‑time multiplayer (public matchmaking + private invites), offline bot play, story mode challenges, waiting room, turn notifications, and full rules enforcement.

## Highlights
- Real‑time multiplayer over WebSockets
- Public queue + private invite rooms
- Offline bot mode
- Story mode with progression unlocks
- Full legal‑move enforcement (castling, en passant, promotions)

## Tech Stack
- Flutter (mobile client)
- Go (backend + WebSocket)
- Custom chess engine (rules + validation)

## Requirements
- Flutter SDK >= 3.x
- Go >= 1.20

## Project Structure
- `lib/` Flutter app
- `backend/` Go backend
- `backend/chess/` chess engine (Go)
- `test/` Flutter widget tests

## Quick Start
1. Start backend:
   ```bash
   cd backend
   go run .
   ```
2. Run app:
   ```bash
   flutter pub get
   flutter run
   ```

## Configuration (WebSocket URL)
The app connects to the backend via WebSocket. Update `resolveWsUrl()` in `lib/main.dart`:

- Emulator: `ws://10.0.2.2:8080/ws`
- Physical device: `ws://<your-lan-ip>:8080/ws`

## Features
- Main menu, waiting room, and game board
- Public matchmaking and private invites
- Real‑time move sync
- Legal move validation and turn enforcement
- White moves first
- Turn updates and game‑over broadcast
- Offline bot mode
- Story mode challenges with progress unlocks
- Restart (offline/local only)
- Leave + win popup when opponent disconnects

## Testing
Backend:
```bash
cd backend
go test ./...
```

Flutter:
```bash
flutter test
```

## Notes
- Backend assigns unique UUID room IDs and invite codes.
- For device testing, ensure the phone can reach your PC on port `8080`.
