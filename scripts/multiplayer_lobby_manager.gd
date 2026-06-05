extends Node
## Global lobby manager dla systemu multiplayer

class_name MultiplayerLobbyManager

signal lobby_created(lobby_id: String)
signal player_joined(player_id: int)
signal player_left(player_id: int)
signal game_started
signal no_active_lobby

var is_hosting: bool = false
var is_joined: bool = false
var current_lobby_id: String = ""
var host_id: int = 0
var connected_players: Array = []
var lobby_started: bool = false

func _ready():
	name = "MultiplayerLobbyManager"
	add_to_group("singleton")

func create_lobby() -> void:
	if multiplayer.is_server():
		is_hosting = true
		host_id = multiplayer.get_unique_id()
		current_lobby_id = str(randi())
		connected_players.clear()
		connected_players.append(host_id)
		lobby_started = false
		print("[LOBBY] Host stworzył lobby: ", current_lobby_id)
		lobby_created.emit(current_lobby_id)
	else:
		print("[LOBBY] Błąd: nie jesteś serverem!")

func join_lobby(host_address: String = "localhost", host_port: int = 8910) -> bool:
	if is_hosting:
		print("[LOBBY] Błąd: Już jesteś hostem!")
		return false
	
	is_joined = true
	return true

func start_lobby() -> void:
	if not is_hosting:
		print("[LOBBY] Błąd: Tylko host może startować lobbyę!")
		return
	
	lobby_started = true
	print("[LOBBY] Host startuje gę! Gracze: ", connected_players.size())
	game_started.emit()

func add_player(player_id: int) -> void:
	if not is_hosting:
		return
	
	if player_id not in connected_players:
		connected_players.append(player_id)
		print("[LOBBY] Gracz dołączył: ", player_id, " (razem: ", connected_players.size(), ")")
		player_joined.emit(player_id)

func remove_player(player_id: int) -> void:
	if not is_hosting:
		return
	
	if player_id in connected_players:
		connected_players.erase(player_id)
		print("[LOBBY] Gracz opuścił: ", player_id, " (razem: ", connected_players.size(), ")")
		player_left.emit(player_id)

func is_lobby_active() -> bool:
	return is_hosting or is_joined

func get_player_count() -> int:
	return connected_players.size() if is_hosting else -1

func reset() -> void:
	is_hosting = false
	is_joined = false
	current_lobby_id = ""
	host_id = 0
	connected_players.clear()
	lobby_started = false
	print("[LOBBY] Resetowanie lobbyu")
