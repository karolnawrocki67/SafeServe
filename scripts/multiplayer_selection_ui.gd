extends Control
## UI do wyboru trybu gry: Singleplayer vs Multiplayer

var btn_singleplayer: Button
var btn_host: Button
var btn_join: Button
var title: Label

var lobby_manager: MultiplayerLobbyManager

func _ready():
	# Pobranie lub utworzenie managera lobbyów
	lobby_manager = get_tree().root.get_node_or_null("MultiplayerLobbyManager")
	if not lobby_manager:
		lobby_manager = MultiplayerLobbyManager.new()
		get_tree().root.add_child(lobby_manager)
	
	# Ustawienie rozmiarów
	size = get_viewport_rect().size
	
	# Utworzenie tytułu
	setup_title()
	
	# Utworzenie przycisków
	setup_buttons()
	
	# Połączenie sygnałów
	btn_singleplayer.pressed.connect(_on_singleplayer_pressed)
	btn_host.pressed.connect(_on_host_pressed)
	btn_join.pressed.connect(_on_join_pressed)

func setup_title() -> void:
	title = Label.new()
	title.text = "WYBIERZ TRYB GRY"
	title.add_theme_font_size_override("font_size", 64)
	title.set_anchors_preset(Control.PRESET_TOP_CENTER)
	title.position.y = 100
	title.custom_minimum_size = Vector2(1920, 100)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

func setup_buttons() -> void:
	var button_width = 300
	var button_height = 100
	var center_x = size.x / 2
	var start_y = 300
	var spacing = 150
	
	# Singleplayer
	btn_singleplayer = Button.new()
	btn_singleplayer.text = "SINGLEPLAYER"
	btn_singleplayer.custom_minimum_size = Vector2(button_width, button_height)
	btn_singleplayer.position = Vector2(center_x - button_width / 2, start_y)
	add_child(btn_singleplayer)
	
	# Host
	btn_host = Button.new()
	btn_host.text = "MULTIPLAYER - HOST"
	btn_host.custom_minimum_size = Vector2(button_width, button_height)
	btn_host.position = Vector2(center_x - button_width / 2, start_y + spacing)
	add_child(btn_host)
	
	# Join
	btn_join = Button.new()
	btn_join.text = "MULTIPLAYER - JOIN"
	btn_join.custom_minimum_size = Vector2(button_width, button_height)
	btn_join.position = Vector2(center_x - button_width / 2, start_y + spacing * 2)
	add_child(btn_join)

func _on_singleplayer_pressed() -> void:
	print("[UI] Gracz wybrał: SINGLEPLAYER")
	lobby_manager.reset()
	get_tree().change_scene_to_file("res://scenes/scena_7.tscn")

func _on_host_pressed() -> void:
	print("[UI] Gracz wybrał: HOST")
	
	# Resetuj poprzednie połączenie
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	
	# Utwórz server
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(8910, 32)
	
	if error != OK:
		print("[ERROR] Nie można utworzyć serwera: ", error)
		_show_error("Błąd: Nie można utworzyć serwera")
		return
	
	multiplayer.multiplayer_peer = peer
	lobby_manager.create_lobby()
	
	# Czekaj na załadowanie sceny
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/scena_7_multiplayer_version.tscn")

func _on_join_pressed() -> void:
	print("[UI] Gracz wybrał: JOIN")
	
	# Resetuj poprzednie połączenie
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	
	# Spróbuj połączyć się z serwerem
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client("localhost", 8910)
	
	if error != OK:
		print("[ERROR] Nie można połączyć się z serwerem: ", error)
		_show_error("Błąd: Nie znaleziono serwera na localhost:8910")
		return
	
	multiplayer.multiplayer_peer = peer
	lobby_manager.is_joined = true
	
	# Czekaj na załadowanie sceny
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scenes/scena_7_multiplayer_version.tscn")

func _show_error(message: String) -> void:
	print("[ERROR] ", message)
	var error_label = Label.new()
	error_label.text = message
	error_label.add_theme_font_size_override("font_size", 32)
	error_label.position = Vector2(size.x / 2 - 300, size.y - 150)
	add_child(error_label)
	
	await get_tree().create_timer(3.0).timeout
	error_label.queue_free()
