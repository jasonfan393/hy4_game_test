extends Control
class_name MainMenu

signal new_game_requested
signal continue_requested

const SAVE_PATH := "user://blackjack_save.json"

var btn_continue: Button
var rules_panel: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var title := UIHelper.label("BLACKJACK", Vector2(390, 96), Vector2(500, 96), 68,
		Color(0.96, 0.84, 0.42), HORIZONTAL_ALIGNMENT_CENTER)
	add_child(title)

	var subtitle := UIHelper.label("One deck  ·  No insurance  ·  Dealer stands on all 17",
		Vector2(290, 196), Vector2(700, 34), 18, Color(0.78, 0.83, 0.76),
		HORIZONTAL_ALIGNMENT_CENTER)
	add_child(subtitle)

	var new_game := UIHelper.button("NEW GAME", Vector2(490, 292), Vector2(300, 54))
	add_child(new_game)
	new_game.pressed.connect(_on_new_game)

	btn_continue = UIHelper.button("CONTINUE", Vector2(490, 360), Vector2(300, 54))
	add_child(btn_continue)
	btn_continue.pressed.connect(_on_continue)

	var how_to := UIHelper.button("HOW TO PLAY", Vector2(490, 428), Vector2(300, 54),
		Color(0.16, 0.24, 0.32))
	add_child(how_to)
	how_to.pressed.connect(_on_how_to_play)

	var quit := UIHelper.button("QUIT", Vector2(490, 496), Vector2(300, 54),
		Color(0.30, 0.14, 0.14))
	add_child(quit)
	quit.pressed.connect(_on_quit)

	var footer := UIHelper.label("Blackjack pays 3 to 2  ·  Double down  ·  Split up to 4 hands",
		Vector2(290, 660), Vector2(700, 28), 15, Color(0.6, 0.68, 0.6),
		HORIZONTAL_ALIGNMENT_CENTER)
	add_child(footer)

	_build_rules_panel()
	queue_redraw()


func refresh_continue() -> void:
	if btn_continue != null:
		btn_continue.disabled = not FileAccess.file_exists(SAVE_PATH)


func _resized() -> void:
	queue_redraw()


func _draw() -> void:
	var bounds := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, bounds), Color(0.02, 0.05, 0.045))
	var c := bounds / 2.0
	var poly := PackedVector2Array()
	for i in range(64):
		var a := TAU * float(i) / 64.0
		poly.append(c + Vector2(cos(a) * 430.0, sin(a) * 300.0))
	draw_colored_polygon(poly, Color(0.03, 0.13, 0.09))
	poly.append(poly[0])
	draw_polyline(poly, Color(0.5, 0.4, 0.17, 0.5), 3.0, true)


func _build_rules_panel() -> void:
	rules_panel = Control.new()
	rules_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	rules_panel.visible = false
	add_child(rules_panel)

	var shade := UIHelper.panel(Vector2.ZERO, Vector2(1280, 720), Color(0, 0, 0, 0.55))
	rules_panel.add_child(shade)
	var box := UIHelper.panel(Vector2(250, 100), Vector2(780, 520), Color(0.03, 0.11, 0.08, 0.98))
	rules_panel.add_child(box)

	var heading := UIHelper.label("HOW TO PLAY", Vector2(300, 128), Vector2(680, 44), 30,
		UIHelper.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	rules_panel.add_child(heading)

	var rules := """
Goal: get as close to 21 as possible without going over. Beat the dealer's hand.

• Cards 2-10 count as their number. J, Q and K count as 10.
• An Ace counts as 11, or as 1 if 11 would bust you.
• Blackjack (an Ace plus a 10-value card in your first two cards) pays 3 to 2.
• The dealer reveals one card, then draws until reaching 17 or higher.
  The dealer stands on soft 17 too.
• Hit: take another card.        Stand: end your turn.
• Double: double your bet, take one card, then stand.
• Split: if your first two cards have the same value, play two hands.
  Split Aces get only one card each.
• No insurance. Ties push (your bet is returned).
"""
	var body := UIHelper.label(rules, Vector2(300, 190), Vector2(680, 360), 18)
	body.add_theme_color_override("font_color", Color(0.88, 0.9, 0.84))
	rules_panel.add_child(body)

	var close := UIHelper.button("CLOSE", Vector2(540, 560), Vector2(200, 44))
	rules_panel.add_child(close)
	close.pressed.connect(_on_close_rules)


func _on_new_game() -> void:
	new_game_requested.emit()


func _on_continue() -> void:
	continue_requested.emit()


func _on_how_to_play() -> void:
	rules_panel.visible = true


func _on_close_rules() -> void:
	rules_panel.visible = false


func _on_quit() -> void:
	get_tree().quit()
