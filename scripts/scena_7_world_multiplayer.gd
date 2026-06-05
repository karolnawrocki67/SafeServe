extends Node2D

var start_pos_px = Vector2(-40671, 98832)
var cutscene_path = "res://assets/Videos/spin.ogv"

var local_player: CharacterBody2D = null 

@onready var map_manager = $MapManager
@onready var traffic_manager = $"Traffic Manager"

var coords_label: Label
var arrow_sprite: Polygon2D
var fade_rect: ColorRect
var night_overlay: ColorRect
var video_player: VideoStreamPlayer
var is_changing_scene = false

var lobby_manager: MultiplayerLobbyManager
var lobby_ui: CanvasLayer
var game_started: bool = false

func _ready():
	# Pobierz manager lobbyów
	lobby_manager = get_tree().root.get_node_or_null("MultiplayerLobbyManager")
	if not lobby_manager:
		print("[GRYWORLD] Błąd: Manager lobbyów nie znaleziony!")
		return
	
	# Jeśli multiplayer nie jest jeszcze ustawiony, utwórz UI lobbyu
	if not multiplayer.has_multiplayer_peer():
		print("[GRYWORLD] Brak multiplayer peer - mode offline")
		return
	
	setup_ui()
	
	# Połącz sygnały lobbyu
	if lobby_manager.is_hosting:
		run_as_host()
	else:
		run_as_client_lobby()
	
	# Pokaż UI lobbyu
	show_lobby_ui()

# =============================================================================
# LOGIKA SERWERA DEDYKOWANEGO
# =============================================================================
func run_as_dedicated_server():
	print("\n=== [SERWER] URUCHAMIANIE SERWERA DEDYKOWANEGO ===")
	var peer = ENetMultiplayerPeer.new()
	
	# Klasyczne uruchomienie serwera na porcie 10567 na wszystkich kartach sieciowych
	var error = peer.create_server(10567, 32)
	
	if error != OK:
		print("Błąd startu serwera: ", error)
		return
		
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	
	print("[SERWER] Sukces! Serwer działa i nasłuchuje na porcie 10567.")
	
	if traffic_manager:
		traffic_manager.setup_mode(true)

func _on_player_connected(id: int):
	print("Gracz połączony z ID: ", id)
	var police_scene = load("res://scenes/PoliceMultiplayer/police_multiplayer.tscn")
	var car = police_scene.instantiate()
	
	car.name = str(id)
	add_child(car)
	car.global_position = start_pos_px

func _on_player_disconnected(id: int):
	print("Gracz rozłączony: ", id)
	var car = get_node_or_null(str(id))
	if car:
		car.queue_free()

# =============================================================================
# LOGIKA LOBBYU - HOST (SERWER)
# =============================================================================
func run_as_host():
	print("\n=== [LOBBY] HOST USTAWIONY ===")
	
	# Host musi być serverem
	if not multiplayer.is_server():
		print("[LOBBY] Błąd: Host musi być serverem!")
		return
	
	multiplayer.peer_connected.connect(_on_lobby_player_connected)
	multiplayer.peer_disconnected.connect(_on_lobby_player_disconnected)
	
	# Dodaj hosta do lobbyu
	lobby_manager.add_player(multiplayer.get_unique_id())
	
	# Słuchaj sygnału startu lobbyu
	lobby_manager.game_started.connect(_on_lobby_started_signal)
	
	if map_manager:
		map_manager.night_mode = true
	
	print("[LOBBY] Oczekiwanie na graczy... ID hosta: ", multiplayer.get_unique_id())

func run_as_client_lobby():
	print("\n=== [LOBBY] KLIENT ===")
	
	# Czekaj na połączenie z serverem
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	
	if map_manager:
		map_manager.night_mode = true
	
	print("[LOBBY] Łączenie z lobbym...")

func _on_connected_to_server():
	print("[LOBBY] Połączono z serwerem!")
	if coords_label:
		coords_label.text = "POŁĄCZONO Z LOBBYM"
	
	# Poinformuj serwer że jesteś w lobbyu
	lobby_manager.is_joined = true
	_notify_server_player_joined.rpc_id(1, multiplayer.get_unique_id())

func _on_connection_failed():
	print("[LOBBY] BŁĄD: Nie można nawiązać połączenia z lobbym!")
	if coords_label:
		coords_label.text = "BŁĄD: Brak lobbyu na localhost:8910"
	
	# Powróć do wyboru po 3 sekundach
	await get_tree().create_timer(3.0).timeout
	lobby_manager.reset()
	get_tree().change_scene_to_file("res://scenes/multiplayer_wybór.tscn")

@rpc("any_peer", "reliable")
func _notify_server_player_joined(player_id: int):
	if not multiplayer.is_server():
		return
	print("[LOBBY] Gracz dołączył: ", player_id)
	lobby_manager.add_player(player_id)
	_spawn_player_lobby.rpc_id(player_id, player_id)

@rpc("authority", "reliable")
func _spawn_player_lobby(player_id: int):
	print("[LOBBY] Spawnam gracza: ", player_id)
	var police_scene = load("res://scenes/PoliceMultiplayer/police_multiplayer.tscn")
	var car = police_scene.instantiate()
	car.name = str(player_id)
	add_child(car)
	car.global_position = start_pos_px

func _on_lobby_player_connected(id: int):
	print("[LOBBY] Gracz podłączony: ", id)

func _on_lobby_player_disconnected(id: int):
	print("[LOBBY] Gracz odłączony: ", id)
	lobby_manager.remove_player(id)
	var car = get_node_or_null(str(id))
	if car:
		car.queue_free()

func _on_lobby_started_signal():
	print("[LOBBY] LOBBY ZOSTAŁO STARTOWANE!")
	game_started = true
	hide_lobby_ui()
	
	# Poinformuj wszystkich graczy aby startowali grę
	_start_game_for_all.rpc()

@rpc("authority", "call_local", "reliable")
func _start_game_for_all():
	print("[GAME] Gra została startowana dla wszystkich!")
	game_started = true
	if traffic_manager:
		traffic_manager.setup_mode(true)

func show_lobby_ui():
	if not lobby_ui:
		var lobby_ui_node = CanvasLayer.new()
		var lobby_script = load("res://scripts/multiplayer_lobby_ui.gd")
		if lobby_script:
			lobby_ui_node.set_script(lobby_script)
			add_child(lobby_ui_node)
			lobby_ui = lobby_ui_node
		else:
			print("[ERROR] Nie można załadować skryptu multiplayer_lobby_ui.gd")

func hide_lobby_ui():
	if lobby_ui:
		lobby_ui.queue_free()
		lobby_ui = null

# =============================================================================
# GŁÓWNA PĘTLA PROCESU
# =============================================================================
func _process(_delta):
	if DisplayServer.get_name() == "headless":
		_process_server()
	else:
		_process_client()

func _process_server():
	if is_changing_scene: return
	if not game_started: return  # Czekaj na start lobbyu
	
	var boss = get_tree().get_first_node_in_group("uciekinier")
	if is_instance_valid(boss):
		var reached_end_of_path = boss.reached_end
		var is_close_and_blocked = false
		
		var police_cars = get_tree().get_nodes_in_group("police")
		for police in police_cars:
			if is_instance_valid(police):
				var dist_m = boss.global_position.distance_to(police.global_position) / 20.0
				if dist_m < 7.0 and boss.real_speed < 30.0:
					is_close_and_blocked = true
					break
		
		if is_close_and_blocked or reached_end_of_path:
			is_changing_scene = true
			print("[SERWER] Koniec gry. Wysyłam RPC.")
			rpc("trigger_end_game")

func _process_client():
	if is_changing_scene: return
	if not game_started: return  # Czekaj na start lobbyu
	
	if not is_instance_valid(local_player):
		var my_id = multiplayer.get_unique_id()
		local_player = get_node_or_null(str(my_id))
		
		if is_instance_valid(local_player) and map_manager:
			map_manager.player = local_player
			map_manager.initialize_map(start_pos_px)
		return

	var boss = get_tree().get_first_node_in_group("uciekinier")
	
	if is_instance_valid(boss):
		var dist_to_boss = local_player.global_position.distance_to(boss.global_position)
		var dist_m = dist_to_boss / 20.0
		
		if get_tree().current_scene.get("map") != null:
			get_tree().current_scene.map.set_player(local_player.global_position, local_player.rotation)
			get_tree().current_scene.map.set_target(boss.global_position)

		var dist_vec = boss.global_position - local_player.global_position
		arrow_sprite.rotation = dist_vec.angle() - local_player.rotation
		coords_label.text = "POŚCIG SIECIOWY\nDYSTANS DO CELU: %d m" % int(dist_m)
	else:
		coords_label.text = "OCZEKIWANIE NA SYGNAŁ..."

# =============================================================================
# ZDALNE WYWOŁANIE (RPC)
# =============================================================================
@rpc("authority", "call_local", "reliable")
func trigger_end_game():
	play_cutscene_sequence()

# =============================================================================
# FUNKCJE UI I CUTSCENKI
# =============================================================================
func setup_ui():
	var canvas = CanvasLayer.new()
	canvas.layer = 100
	add_child(canvas)

	night_overlay = ColorRect.new()
	night_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	night_overlay.color = Color(0.04, 0.10, 0.18, 0.36)
	night_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_overlay.z_index = -5
	canvas.add_child(night_overlay)
	
	coords_label = Label.new()
	coords_label.position = Vector2(20, 20)
	coords_label.add_theme_font_size_override("font_size", 24)
	coords_label.modulate = Color(0.8, 0.95, 1.0, 1.0)
	coords_label.text = "ŁĄCZENIE Z SERWEREM..."
	canvas.add_child(coords_label)
	
	var arrow_container = Marker2D.new()
	arrow_container.position = Vector2(get_viewport_rect().size.x - 100, 100)
	canvas.add_child(arrow_container)
	
	arrow_sprite = Polygon2D.new()
	arrow_sprite.polygon = PackedVector2Array([Vector2(0, -25), Vector2(15, 15), Vector2(0, 5), Vector2(-15, 15)])
	arrow_sprite.color = Color(0.8, 0.9, 1.0, 1.0)
	arrow_container.add_child(arrow_sprite)

	video_player = VideoStreamPlayer.new()
	video_player.stream = load(cutscene_path)
	video_player.expand = true
	video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video_player.modulate.a = 0
	canvas.add_child(video_player)
	
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade_rect)

func play_cutscene_sequence():
	is_changing_scene = true
	var tween = create_tween()
	tween.tween_property(fade_rect, "color", Color(0, 0, 0, 1), 1.0)
	await tween.finished
	
	video_player.modulate.a = 1.0
	video_player.play()
	
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "color", Color(0, 0, 0, 0), 0.5)
	
	await get_tree().create_timer(2.0).timeout
	
	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "color", Color(0, 0, 0, 1), 1.0)
	await tween_out.finished
	get_tree().change_scene_to_file("res://scenes/scena_8.tscn")
