# Konfiguracja Systemu Multiplayer

## Przegląd Systemu

System multiplayer obsługuje:
- **Singleplayer**: Normalna gra (scena_7.tscn)
- **Multiplayer Host**: Gracz tworzy lobby i czeka na innych
- **Multiplayer Join**: Gracz łączy się do istniejącego lobbyu

## Przepływ Gry

### 1. Menu Główne
- Przycisk "NOWA GRA" -> scena `multiplayer_wybór.tscn`

### 2. Ekran Wyboru Trybu (`multiplayer_wybór.tscn`)
- **SINGLEPLAYER**: Przechodzi do `scena_7.tscn`
- **MULTIPLAYER - HOST**: 
  - Tworzy server na `localhost:8910`
  - Przechodzi do `scena_7_multiplayer_version.tscn`
  - Pokazuje UI lobbyu
  - Czeka na graczy
- **MULTIPLAYER - JOIN**:
  - Łączy się do `localhost:8910`
  - Przechodzi do `scena_7_multiplayer_version.tscn`
  - Pokazuje UI lobbyu
  - Czeka na START od hosta

### 3. Lobby (`scena_7_multiplayer_version.tscn`)
- Pokazuje listę graczy
- Host ma przycisk "START"
- Wszyscy mają przycisk "WRÓĆ"

### 4. Gra
- Host klika "START"
- Wszyscy gracze dostają sygnał `game_started`
- Gra się uruchamia dla wszystkich jednocześnie

## Komponenty Systemu

### `MultiplayerLobbyManager` (Singleton)
```gdscript
# Tworzy lobby (host)
lobby_manager.create_lobby()

# Czeka na START
lobby_manager.game_started.connect(_on_game_started)

# Start lobbyu (host only)
lobby_manager.start_lobby()

# Reset
lobby_manager.reset()
```

### Sygnały
- `lobby_created(lobby_id)` - Lobbyu zostało utworzone
- `player_joined(player_id)` - Gracz dołączył
- `player_left(player_id)` - Gracz opuścił
- `game_started` - Gra się startuje

## Testowanie

### Lokalnie (1 komputer, 2 okna)
1. Okno 1: Wybierz HOST
2. Okno 2: Wybierz JOIN
3. Okno 1: Kliknij START
4. Obie okna powinny pokazać grę

### Sieciowo (2 komputery)
1. Zmień "localhost" na IP komputera z hostem
2. W `multiplayer_selection_ui.gd`, linia:
   ```gdscript
   var error = peer.create_client("IP_HOSTA", 8910)
   ```

## Plik Referencyjny Konfiguracji

- Port Lobbyu: `8910`
- Scenki:
  - Wybór: `res://scenes/multiplayer_wybór.tscn`
  - Singleplayer: `res://scenes/scena_7.tscn`
  - Multiplayer: `res://scenes/scena_7_multiplayer_version.tscn`
