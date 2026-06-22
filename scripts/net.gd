# Autoload "Net" — hosting, joining, and the keyboard/mouse input map.
# The host (peer id 1) is always the referee: damage, zone, and wins
# only ever happen on the host. Clients ask; the host decides.
extends Node

const PORT := 9999
const MAX_PLAYERS := 16
const GAME_SCENE := "res://scenes/game.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"

var bot_count := 0
var player_name := "Player"
var solo_mode := false

signal status_message(text: String, is_error: bool)

var _suppress_net_errors := false

func _ready() -> void:
	_setup_input_actions()
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# --- entry points (called by the main menu) --------------------------------

func solo_match(bots: int) -> void:
	# Offline peer — no port, no LAN. Scene change is deferred (button-safe).
	print("DIAG Net: solo_match enter, bots=", bots)
	_prepare_match(bots, true)
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	print("DIAG Net: peer set, type=", multiplayer.multiplayer_peer.get_class())
	_go_to_game()

func host_match(bots: int) -> void:
	_prepare_match(bots, false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS)
	if err != OK:
		_suppress_net_errors = false
		status_message.emit(
			"Could not host on port %d — close other copies of the game and try again."
			% PORT, true)
		return
	multiplayer.multiplayer_peer = peer
	_go_to_game()

func join_match(ip: String) -> void:
	_prepare_match(0, false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		_suppress_net_errors = false
		status_message.emit("Could not connect to %s:%d." % [ip, PORT], true)
		return
	multiplayer.multiplayer_peer = peer
	status_message.emit("Connecting to %s…" % ip, false)

func _prepare_match(bots: int, solo: bool) -> void:
	_suppress_net_errors = true
	_close_peer()
	solo_mode = solo
	bot_count = bots

func _on_connected() -> void:
	_go_to_game()

func _on_connection_failed() -> void:
	_reset("Connection failed")

func _on_server_disconnected() -> void:
	_reset("Host left")

func back_to_menu() -> void:
	# The menu is removed — restart straight into a fresh solo match instead.
	solo_mode = false
	_suppress_net_errors = true
	_close_peer()
	_suppress_net_errors = false
	bot_count = 0
	get_tree().call_deferred("change_scene_to_file", GAME_SCENE)

func _reset(reason: String) -> void:
	if _suppress_net_errors:
		return
	push_warning(reason)
	status_message.emit(reason, true)
	back_to_menu()

func _go_to_game() -> void:
	# Must be deferred — change_scene during a button callback is ignored.
	get_tree().call_deferred("change_scene_to_file", GAME_SCENE)
	call_deferred("_match_started")

func _match_started() -> void:
	_suppress_net_errors = false

func _close_peer() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null

# --- input map in code (reproducible — no editor clicks needed) -------------

func _setup_input_actions() -> void:
	_key_action("move_forward", KEY_W)
	_key_action("move_back", KEY_S)
	_key_action("move_left", KEY_A)
	_key_action("move_right", KEY_D)
	_key_action("jump", KEY_SPACE)
	_key_action("sprint", KEY_SHIFT)
	_key_action("reload", KEY_R)
	_key_action("toggle_mouse", KEY_ESCAPE)
	_key_action("toggle_camera", KEY_V)
	var shoot := InputEventMouseButton.new()
	shoot.button_index = MOUSE_BUTTON_LEFT
	_event_action("shoot", shoot)

func _key_action(action: String, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	_event_action(action, event)

func _event_action(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_add_event(action, event)
