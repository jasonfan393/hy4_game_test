extends Control

const MenuScript = preload("res://scripts/Menu.gd")
const GameScript = preload("res://scripts/BlackjackGame.gd")

var menu: Control = null
var game: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	menu = MenuScript.new()
	add_child(menu)
	menu.new_game_requested.connect(_on_new_game)
	menu.continue_requested.connect(_on_continue)
	menu.refresh_continue()


func _on_new_game() -> void:
	_start_game(false)


func _on_continue() -> void:
	_start_game(true)


func _start_game(load_save: bool) -> void:
	menu.visible = false
	game = GameScript.new()
	add_child(game)
	game.return_to_menu.connect(_on_return_to_menu)
	if load_save and game.load_state():
		return
	game.new_game()


func _on_return_to_menu() -> void:
	if game != null:
		game.queue_free()
		game = null
	menu.visible = true
	menu.refresh_continue()
