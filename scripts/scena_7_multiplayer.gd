extends "res://scripts/radio.gd"

# Gdy węzeł trafi do drzewa sceny.
func _ready() -> void:
	GameConfig.save_level("res://scenes/scena_7_multiplayer_version.tscn")
	
	# Nie pokazuj wiadomości radiowej dopóki gra się nie startuje
	var lobby_manager = get_tree().root.get_node_or_null("MultiplayerLobbyManager")
	if lobby_manager and not lobby_manager.lobby_started:
		print("[RADIO] Czekam na start lobbyu...")
		return
	
	var sekundy_przed_wiadmoscia = randi_range(5, 10)
	await get_tree().create_timer(sekundy_przed_wiadmoscia).timeout
	radio.show_radio_message("Szybciej, szybciej, bo nam skurczybyk ucieknie!", "res://assets/Sounds/scena_6_krotkofalowka.wav")
