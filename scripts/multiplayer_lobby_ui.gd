extends CanvasLayer
## UI do lobby multiplayer - pokazuje listę graczy i kontrolki

var panel: Panel
var players_list: Label
var btn_start: Button
var btn_back: Button
var status_label: Label

var lobby_manager: MultiplayerLobbyManager
var is_host: bool = false

func _ready():
	# Pobranie managera lobbyów
	lobby_manager = get_tree().root.get_node_or_null("MultiplayerLobbyManager")
	if not lobby_manager:
		print("[LOBBY_UI] Błąd: Manager lobbyów nie znaleziony!")
		queue_free()
		return
	
	is_host = lobby_manager.is_hosting
	
	# Ustawienie warstwy
	layer = 100
	
	# Panel tła
	panel = Panel.new()
	panel.custom_minimum_size = Vector2(600, 400)
	panel.position = Vector2(1920/2 - 300, 1080/2 - 200)
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.1, 0.9)
	panel_style.border_color = Color.WHITE
	panel_style.set_border_enabled_all(true)
	panel_style.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", panel_style)
	
	add_child(panel)
	
	# Tytuł
	var title = Label.new()
	title.text = "LOBBY" if is_host else "OCZEKIWANIE NA LOBBY"
	title.add_theme_font_size_override("font_size", 48)
	title.position = Vector2(1920/2 - 250, 1080/2 - 150)
	add_child(title)
	
	# Status
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 24)
	status_label.position = Vector2(1920/2 - 250, 1080/2 - 80)
	update_status()
	add_child(status_label)
	
	# Lista graczy
	players_list = Label.new()
	players_list.add_theme_font_size_override("font_size", 24)
	players_list.position = Vector2(1920/2 - 250, 1080/2 - 20)
	update_players_list()
	add_child(players_list)
	
	# Przycisk Start (tylko dla hosta)
	if is_host:
		btn_start = Button.new()
		btn_start.text = "START"
		btn_start.custom_minimum_size = Vector2(200, 50)
		btn_start.position = Vector2(1920/2 - 250, 1080/2 + 150)
		btn_start.pressed.connect(_on_start_pressed)
		add_child(btn_start)
	
	# Przycisk Back
	btn_back = Button.new()
	btn_back.text = "WRÓĆ"
	btn_back.custom_minimum_size = Vector2(200, 50)
	btn_back.position = Vector2(1920/2 + 50, 1080/2 + 150)
	btn_back.pressed.connect(_on_back_pressed)
	add_child(btn_back)
	
	# Połącz sygnały
	if lobby_manager:
		lobby_manager.player_joined.connect(_on_player_joined)
		lobby_manager.player_left.connect(_on_player_left)

func update_players_list() -> void:
	var count = lobby_manager.get_player_count() if is_host else -1
	if count == -1:
		players_list.text = "Łączenie z hostem...\n"
	else:
		players_list.text = "Gracze w lobby:\n"
		for player_id in lobby_manager.connected_players:
			var role = " (HOST)" if player_id == lobby_manager.host_id else ""
			players_list.text += "- ID: %d%s\n" % [player_id, role]

func update_status() -> void:
	if is_host:
		status_label.text = "Czekaj na graczy... (Gracze: %d)" % lobby_manager.connected_players.size()
	else:
		status_label.text = "Czekam na start od hosta..."

func _on_player_joined(player_id: int) -> void:
	print("[LOBBY_UI] Gracz dołączył: ", player_id)
	update_players_list()
	update_status()

func _on_player_left(player_id: int) -> void:
	print("[LOBBY_UI] Gracz opuścił: ", player_id)
	update_players_list()
	update_status()

func _on_start_pressed() -> void:
	print("[LOBBY_UI] Host startuje grę!")
	lobby_manager.start_lobby()

func _on_back_pressed() -> void:
	print("[LOBBY_UI] Powrót do menu wyboru")
	lobby_manager.reset()
	
	# Zamknij połączenie
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	
	get_tree().change_scene_to_file("res://scenes/multiplayer_wybór.tscn")
