extends Control
class_name BlackjackGame

signal return_to_menu

const SAVE_PATH := "user://blackjack_save.json"
const CARD_W := 92.0
const CARD_H := 132.0
const OVERLAP := 38.0
const DECK_POS := Vector2(1124.0, 128.0)
const DEALER_Y := 128.0
const PLAYER_Y := 364.0

var rng := RandomNumberGenerator.new()
var deck: Array = []
var dealer_cards: Array = []
var player_hands: Array = []
var active_hand := 0
var bankroll := 1000.0
var current_bet := 25
var phase := "BETTING"
var message := ""
var stats := {"wins": 0, "losses": 0, "pushes": 0, "blackjacks": 0}
var input_locked := false

var cards_layer: Control
var deck_card: Card
var dealer_nodes: Array[Card] = []
var hand_labels: Array[Label] = []
var label_bankroll: Label
var label_bet: Label
var label_stats: Label
var label_message: Label
var label_dealer_total: Label
var btn_hit: Button
var btn_stand: Button
var btn_double: Button
var btn_split: Button
var btn_deal: Button
var btn_menu: Button
var chip_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rng.randomize()
	_build_ui()


func _build_ui() -> void:
	var cloth := TableCloth.new()
	cloth.set_anchors_preset(Control.PRESET_FULL_RECT)
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cloth)

	var info := UIHelper.panel(Vector2(16, 14), Vector2(430, 84))
	add_child(info)

	label_bankroll = UIHelper.label("", Vector2(30, 20), Vector2(400, 26), 19)
	add_child(label_bankroll)
	label_bet = UIHelper.label("", Vector2(30, 51), Vector2(180, 26), 16,
		Color(0.76, 0.83, 0.76))
	add_child(label_bet)
	label_stats = UIHelper.label("", Vector2(190, 52), Vector2(240, 24), 13,
		Color(0.70, 0.76, 0.70))
	add_child(label_stats)

	deck_card = Card.new()
	deck_card.setup(0, 2, true)
	deck_card.size = Vector2(CARD_W, CARD_H)
	deck_card.position = DECK_POS + Vector2(0, 0)
	deck_card.z_index = 1
	add_child(deck_card)

	var dealer_name := UIHelper.label("DEALER", Vector2(520, 74), Vector2(150, 28), 17,
		Color(0.86, 0.88, 0.82), HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(dealer_name)
	label_dealer_total = UIHelper.label("", Vector2(682, 74), Vector2(100, 28), 21,
		UIHelper.GOLD)
	add_child(label_dealer_total)

	label_message = UIHelper.label("", Vector2(290, 282), Vector2(700, 44), 23,
		UIHelper.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(label_message)

	cards_layer = Control.new()
	cards_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	cards_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards_layer)

	btn_hit = UIHelper.button("HIT", Vector2(366, 556), Vector2(124, 46))
	add_child(btn_hit)
	btn_hit.pressed.connect(on_hit)

	btn_stand = UIHelper.button("STAND", Vector2(498, 556), Vector2(124, 46))
	add_child(btn_stand)
	btn_stand.pressed.connect(on_stand)

	btn_double = UIHelper.button("DOUBLE", Vector2(630, 556), Vector2(124, 46))
	add_child(btn_double)
	btn_double.pressed.connect(on_double)

	btn_split = UIHelper.button("SPLIT", Vector2(762, 556), Vector2(124, 46))
	add_child(btn_split)
	btn_split.pressed.connect(on_split)

	btn_deal = UIHelper.button("DEAL", Vector2(560, 556), Vector2(160, 46))
	add_child(btn_deal)
	btn_deal.pressed.connect(start_round)

	var amounts := [5, 10, 25, 50, 100, 250]
	for i in range(amounts.size()):
		var chip := UIHelper.button("$%d" % amounts[i],
			Vector2(340 + i * 102, 624), Vector2(94, 42), Color(0.18, 0.25, 0.34), 15)
		add_child(chip)
		chip.pressed.connect(_on_chip_pressed.bind(amounts[i]))
		chip_buttons.append(chip)

	btn_menu = UIHelper.button("MENU", Vector2(1170, 20), Vector2(92, 40),
		Color(0.24, 0.20, 0.13), 15)
	add_child(btn_menu)
	btn_menu.pressed.connect(_on_menu_pressed)


func _on_chip_pressed(amount: int) -> void:
	if input_locked or phase == "DEALING" or phase == "DEALER_TURN" or phase == "RESOLVING":
		return
	current_bet = int(min(amount, bankroll))
	if current_bet < 1:
		current_bet = 1
	phase = "BETTING"
	message = "Bet set. Press DEAL."
	_update_ui()
	save_state()


func _on_menu_pressed() -> void:
	if input_locked:
		return
	save_state()
	return_to_menu.emit()


# ---------------------------------------------------------------- round flow

func new_game() -> void:
	_clear_table()
	rng.randomize()
	bankroll = 1000.0
	current_bet = 25
	stats = {"wins": 0, "losses": 0, "pushes": 0, "blackjacks": 0}
	player_hands = []
	dealer_cards = []
	deck = DeckUtil.make_deck()
	DeckUtil.shuffle(deck, rng)
	active_hand = 0
	phase = "BETTING"
	message = "Choose your bet, then deal."
	input_locked = false
	_update_ui()
	save_state()


func start_round() -> void:
	if input_locked or (phase != "BETTING" and phase != "ROUND_OVER"):
		return
	if current_bet > bankroll:
		message = "Not enough chips — pick a smaller bet."
		_update_ui()
		return

	input_locked = true
	bankroll -= current_bet
	phase = "DEALING"
	message = "Shuffling the deck..."
	_update_ui()

	_clear_table()
	dealer_cards = []
	player_hands = [_new_hand(current_bet)]
	active_hand = 0
	deck = DeckUtil.make_deck()
	DeckUtil.shuffle(deck, rng)

	await _shuffle_animation()
	message = "Dealing..."
	_update_ui()
	await _deal_to_hand(0, false)
	await _deal_to_dealer(true)
	await _deal_to_hand(0, false)
	await _deal_to_dealer(false)
	_layout_all(true, 0.14)
	await _wait(0.18)
	_check_naturals()


func _check_naturals() -> void:
	var player_blackjack := DeckUtil.is_blackjack(player_hands[0]["cards"])
	var dealer_blackjack := DeckUtil.is_blackjack(dealer_cards)
	if player_blackjack or dealer_blackjack:
		phase = "RESOLVING"
		if dealer_blackjack:
			await _flip_hole()
		await _wait(0.3)
		if player_blackjack and dealer_blackjack:
			_settle_hand(player_hands[0], "push")
			message = "Both have blackjack — push."
		elif player_blackjack:
			_settle_hand(player_hands[0], "blackjack")
			message = "BLACKJACK! Paid 3 to 2."
		else:
			_settle_hand(player_hands[0], "lose")
			message = "Dealer has blackjack."
		_finish_round()
	else:
		phase = "PLAYER_TURN"
		message = "Your turn: hit, stand, double or split."
		input_locked = false
		_update_ui()
		save_state()


func on_hit() -> void:
	if input_locked or phase != "PLAYER_TURN":
		return
	input_locked = true
	_update_ui()
	await _deal_to_hand(active_hand, false)
	_layout_all(true, 0.14)
	var hand = player_hands[active_hand]
	if DeckUtil.best_value(hand["cards"]) > 21:
		_settle_hand(hand, "bust")
		hand["done"] = true
		message = "BUST!"
		await _wait(0.35)
		await _advance_turn()
	else:
		input_locked = false
		message = "Your turn."
		_update_ui()
		save_state()


func on_stand() -> void:
	if input_locked or phase != "PLAYER_TURN":
		return
	input_locked = true
	player_hands[active_hand]["done"] = true
	_update_ui()
	await _advance_turn()


func on_double() -> void:
	if input_locked or phase != "PLAYER_TURN" or not _can_double():
		return
	var hand = player_hands[active_hand]
	input_locked = true
	bankroll -= hand["bet"]
	hand["bet"] *= 2
	hand["doubled"] = true
	message = "Doubling down..."
	_update_ui()
	await _deal_to_hand(active_hand, false)
	_layout_all(true, 0.14)
	if DeckUtil.best_value(hand["cards"]) > 21:
		_settle_hand(hand, "bust")
		message = "BUST!"
	await _wait(0.3)
	hand["done"] = true
	await _advance_turn()


func on_split() -> void:
	if input_locked or phase != "PLAYER_TURN" or not _can_split():
		return
	var hand = player_hands[active_hand]
	var moving_card: Array = hand["cards"].pop_back()
	var moving_node: Card = hand["nodes"].pop_back()

	bankroll -= hand["bet"]
	var other := _new_hand(hand["bet"])
	other["cards"].append(moving_card)
	other["nodes"].append(moving_node)
	other["split"] = true
	hand["split"] = true

	var aces: bool = int(moving_card[1]) == 14
	if aces:
		hand["split_aces"] = true
		other["split_aces"] = true

	player_hands.insert(active_hand + 1, other)
	input_locked = true
	message = "Splitting..."
	_update_ui()
	_layout_all(true, 0.3)
	await _wait(0.34)

	await _deal_to_hand(active_hand, false)
	await _deal_to_hand(active_hand + 1, false)
	_layout_all(true, 0.14)

	if aces:
		hand["done"] = true
		other["done"] = true
		message = "Split aces — one card each."
		await _wait(0.3)
		await _advance_turn()
	else:
		input_locked = false
		message = "Two hands — play each one."
		_update_ui()
		save_state()


func _advance_turn() -> void:
	while active_hand < player_hands.size() and player_hands[active_hand]["done"]:
		active_hand += 1
	if active_hand < player_hands.size():
		phase = "PLAYER_TURN"
		message = "Your turn — hand %d." % (active_hand + 1)
		input_locked = false
		_update_ui()
		save_state()
	else:
		await _dealer_turn()


func _dealer_turn() -> void:
	phase = "DEALER_TURN"
	message = "Dealer's turn..."
	input_locked = true
	_update_ui()
	save_state()

	await _flip_hole()
	await _wait(0.35)
	while DeckUtil.best_value(dealer_cards) < 17:
		await _deal_to_dealer(false)
		_layout_all(true, 0.12)
		await _wait(0.28)

	var dealer_value := DeckUtil.best_value(dealer_cards)
	for hand in player_hands:
		if hand["outcome"] != "":
			continue
		var player_value := DeckUtil.best_value(hand["cards"])
		if dealer_value > 21 or player_value > dealer_value:
			_settle_hand(hand, "win")
		elif player_value < dealer_value:
			_settle_hand(hand, "lose")
		else:
			_settle_hand(hand, "push")

	await _wait(0.3)
	_finish_round()


func _finish_round() -> void:
	phase = "ROUND_OVER"
	input_locked = false
	message = _result_message()
	_update_ui()
	save_state()


func _settle_hand(hand: Dictionary, outcome: String) -> void:
	if hand["outcome"] != "":
		return
	hand["outcome"] = outcome
	var bet: int = hand["bet"]
	match outcome:
		"blackjack":
			bankroll += bet * 2.5
			stats["blackjacks"] += 1
			stats["wins"] += 1
		"win":
			bankroll += bet * 2
			stats["wins"] += 1
		"push":
			bankroll += bet
			stats["pushes"] += 1
		"bust", "lose":
			stats["losses"] += 1


func _result_message() -> String:
	var parts: Array[String] = []
	for i in range(player_hands.size()):
		var label_text := "Hand %d" % (i + 1) if player_hands.size() > 1 else "You"
		var outcome: String = player_hands[i]["outcome"]
		match outcome:
			"blackjack": parts.append(label_text + ": BLACKJACK!")
			"win": parts.append(label_text + ": Win")
			"push": parts.append(label_text + ": Push")
			"bust": parts.append(label_text + ": Bust")
			"lose": parts.append(label_text + ": Lose")
			_: parts.append(label_text)
	var text := ""
	for i in range(parts.size()):
		if i > 0:
			text += "   ·   "
		text += parts[i]
	return text


func _can_double() -> bool:
	var hand = player_hands[active_hand]
	return hand["cards"].size() == 2 and not hand["done"] \
		and bankroll >= hand["bet"] and not hand["split_aces"]


func _can_split() -> bool:
	var hand = player_hands[active_hand]
	return hand["cards"].size() == 2 and not hand["done"] \
		and DeckUtil.can_split(hand["cards"]) \
		and player_hands.size() < 4 and bankroll >= hand["bet"] \
		and not hand["split_aces"]


# ---------------------------------------------------------------- card helpers

func _new_hand(bet: int) -> Dictionary:
	var label := UIHelper.label("", Vector2.ZERO, Vector2(150, 26), 16,
		Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(label)
	hand_labels.append(label)
	return {
		"cards": [], "bet": bet, "done": false, "doubled": false,
		"split": false, "split_aces": false, "outcome": "",
		"nodes": [], "label": label
	}


func _make_card(data: Array, down: bool) -> Card:
	var card := Card.new()
	card.setup(int(data[0]), int(data[1]), down)
	card.size = Vector2(CARD_W, CARD_H)
	cards_layer.add_child(card)
	card.queue_redraw()
	return card


func _clear_table() -> void:
	for child in cards_layer.get_children():
		child.queue_free()
	dealer_nodes.clear()
	for hand in player_hands:
		hand["nodes"] = []
	for label in hand_labels:
		label.queue_free()
	hand_labels.clear()


func _dealer_target(index: int) -> Vector2:
	var count := dealer_cards.size()
	return Vector2(640.0 - float(count - 1) * OVERLAP / 2.0 + float(index) * OVERLAP, DEALER_Y)


func _hand_center(index: int) -> float:
	var n := player_hands.size()
	if n <= 1:
		return 640.0
	var spacing := 470.0
	if n == 3:
		spacing = 415.0
	elif n >= 4:
		spacing = 285.0
	return 640.0 + (float(index) - float(n - 1) / 2.0) * spacing


func _hand_target(hand_index: int, card_index: int) -> Vector2:
	var count: int = player_hands[hand_index]["cards"].size()
	return Vector2(_hand_center(hand_index) - float(count - 1) * OVERLAP / 2.0
		+ float(card_index) * OVERLAP, PLAYER_Y)


func _deal_to_hand(hand_index: int, down: bool) -> void:
	var data: Array = DeckUtil.draw(deck)
	var card := _make_card(data, down)
	var hand = player_hands[hand_index]
	hand["cards"].append(data)
	hand["nodes"].append(card)
	await _fly_card(card, _hand_target(hand_index, hand["nodes"].size() - 1))


func _deal_to_dealer(down: bool) -> void:
	var data: Array = DeckUtil.draw(deck)
	var card := _make_card(data, down)
	dealer_cards.append(data)
	dealer_nodes.append(card)
	await _fly_card(card, _dealer_target(dealer_nodes.size() - 1))


func _fly_card(card: Card, target: Vector2) -> void:
	card.position = DECK_POS + Vector2(randf_range(-5, 5), randf_range(-4, 4))
	card.scale = Vector2(1.12, 1.12)
	card.rotation = randf_range(-0.12, 0.12)
	card.z_index = 20
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "position", target, 0.36) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(card, "scale", Vector2.ONE, 0.36) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(card, "rotation", 0.0, 0.36).set_ease(Tween.EASE_OUT)
	await tween.finished


func _tween_pos(card: Card, target: Vector2, duration: float) -> void:
	if card.position.distance_to(target) < 0.5:
		return
	var tween := create_tween()
	tween.tween_property(card, "position", target, duration) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _layout_all(animate: bool, duration: float = 0.2) -> void:
	for i in range(dealer_nodes.size()):
		var node: Card = dealer_nodes[i]
		node.z_index = 10 + i
		var target := _dealer_target(i)
		if animate:
			_tween_pos(node, target, duration)
		else:
			node.position = target

	for i in range(player_hands.size()):
		var hand = player_hands[i]
		for j in range(hand["nodes"].size()):
			var node: Card = hand["nodes"][j]
			node.z_index = 10 + j
			var target := _hand_target(i, j)
			if animate:
				_tween_pos(node, target, duration)
			else:
				node.position = target
		var label: Label = hand["label"]
		label.position = Vector2(_hand_center(i) - 75.0, 502.0)
		if hand["cards"].is_empty():
			label.text = "YOU"
			label.modulate = Color.WHITE
		else:
			var total_text := str(DeckUtil.best_value(hand["cards"]))
			var outcome: String = hand["outcome"]
			var short := ""
			match outcome:
				"blackjack": short = "BJ"
				"win": short = "WIN"
				"push": short = "PUSH"
				"bust": short = "BUST"
				"lose": short = "LOSE"
			label.text = ("%s  %s" % [short, total_text]) if short != "" \
				else ("YOU  %s" % total_text)
			if outcome == "bust" or outcome == "lose":
				label.modulate = Color(0.95, 0.38, 0.32)
			elif outcome != "":
				label.modulate = UIHelper.GOLD
			elif phase == "PLAYER_TURN" and player_hands.size() > 1 and i == active_hand:
				label.modulate = UIHelper.GOLD
			else:
				label.modulate = Color.WHITE


func _flip_hole() -> void:
	if dealer_nodes.is_empty():
		return
	var card: Card = dealer_nodes[0]
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2(0.02, 1.0), 0.13) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	await tween.finished
	card.set_face_up()
	tween = create_tween()
	tween.tween_property(card, "scale", Vector2.ONE, 0.13) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await tween.finished


func _shuffle_animation() -> void:
	var duration := 0.62
	var temps: Array[Card] = []
	for i in range(9):
		var card := Card.new()
		card.setup(0, 2, true)
		card.size = Vector2(CARD_W, CARD_H)
		card.position = DECK_POS
		card.z_index = 30
		cards_layer.add_child(card)
		temps.append(card)

	var tween := create_tween()
	tween.set_parallel(true)
	for i in range(temps.size()):
		var card: Card = temps[i]
		var lift := Vector2(sin(float(i) * 0.9) * 84.0, -38.0 - float(i) * 7.0)
		tween.tween_property(card, "position", DECK_POS + lift, duration * 0.45) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "position", DECK_POS, duration * 0.45) \
			.set_delay(duration * 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "rotation", deg_to_rad(sin(float(i) * 1.3) * 24.0),
			duration * 0.45)
		tween.tween_property(card, "rotation", 0.0, duration * 0.45) \
			.set_delay(duration * 0.45)

	var pulse := create_tween()
	pulse.tween_property(deck_card, "scale", Vector2(1.07, 1.07), duration * 0.5) \
		.set_ease(Tween.EASE_OUT)
	pulse.tween_property(deck_card, "scale", Vector2.ONE, duration * 0.5) \
		.set_ease(Tween.EASE_IN)
	await tween.finished
	for card in temps:
		card.queue_free()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# ---------------------------------------------------------------- ui + saving

func _money(value: float) -> String:
	if absf(value - floorf(value)) < 0.001:
		return "$%d" % int(value)
	return "$%.1f" % value


func _update_ui() -> void:
	label_bankroll.text = "BANKROLL   %s" % _money(bankroll)
	label_bet.text = "BET   %s" % _money(current_bet)
	label_stats.text = "W %d  L %d  P %d  BJ %d" % [stats["wins"], stats["losses"],
		stats["pushes"], stats["blackjacks"]]
	label_message.text = message

	var hole_down := dealer_nodes.size() > 0 and dealer_nodes[0].face_down
	if hole_down and dealer_cards.size() >= 2:
		label_dealer_total.text = "%d + ?" % DeckUtil.best_value([dealer_cards[1]])
	elif dealer_cards.is_empty():
		label_dealer_total.text = ""
	else:
		label_dealer_total.text = str(DeckUtil.best_value(dealer_cards))

	var betting := phase == "BETTING" or phase == "ROUND_OVER"
	var playing := phase == "PLAYER_TURN" and not input_locked
	btn_hit.visible = playing
	btn_stand.visible = playing
	btn_double.visible = playing and _can_double_safe()
	btn_split.visible = playing and _can_split_safe()
	btn_deal.visible = betting and not input_locked
	btn_deal.text = "DEAL NEXT" if phase == "ROUND_OVER" else "DEAL"
	btn_menu.disabled = input_locked
	for chip in chip_buttons:
		chip.visible = betting
		chip.modulate = UIHelper.GOLD if int(chip.text.trim_prefix("$")) == current_bet \
			else Color.WHITE
	_layout_all(false)


func _can_double_safe() -> bool:
	if player_hands.is_empty():
		return false
	return _can_double()


func _can_split_safe() -> bool:
	if player_hands.is_empty():
		return false
	return _can_split()


func save_state() -> void:
	var hands_data: Array = []
	for hand in player_hands:
		hands_data.append({
			"cards": hand["cards"],
			"bet": hand["bet"],
			"done": hand["done"],
			"doubled": hand["doubled"],
			"split": hand["split"],
			"split_aces": hand["split_aces"],
			"outcome": hand["outcome"]
		})
	var data := {
		"version": 1,
		"bankroll": bankroll,
		"current_bet": current_bet,
		"phase": phase,
		"message": message,
		"stats": stats,
		"deck": deck,
		"dealer": dealer_cards,
		"hands": hands_data,
		"active_hand": active_hand,
		"hole_down": dealer_nodes.size() > 0 and dealer_nodes[0].face_down
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()


func load_state() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return false

	bankroll = float(data.get("bankroll", 1000.0))
	current_bet = int(data.get("current_bet", 25))
	phase = str(data.get("phase", "BETTING"))
	message = str(data.get("message", ""))
	var loaded_stats = data.get("stats", {})
	if typeof(loaded_stats) == TYPE_DICTIONARY:
		stats = {
			"wins": int(loaded_stats.get("wins", 0)),
			"losses": int(loaded_stats.get("losses", 0)),
			"pushes": int(loaded_stats.get("pushes", 0)),
			"blackjacks": int(loaded_stats.get("blackjacks", 0))
		}
	active_hand = int(data.get("active_hand", 0))

	_clear_table()
	deck = _cards_from_json(data.get("deck", []))
	dealer_cards = _cards_from_json(data.get("dealer", []))

	var hands_data = data.get("hands", [])
	if typeof(hands_data) == TYPE_ARRAY:
		for hd in hands_data:
			if typeof(hd) != TYPE_DICTIONARY:
				continue
			var hand := _new_hand(int(hd.get("bet", 25)))
			hand["cards"] = _cards_from_json(hd.get("cards", []))
			hand["done"] = bool(hd.get("done", false))
			hand["doubled"] = bool(hd.get("doubled", false))
			hand["split"] = bool(hd.get("split", false))
			hand["split_aces"] = bool(hd.get("split_aces", false))
			hand["outcome"] = str(hd.get("outcome", ""))
			player_hands.append(hand)

	var hole_down := bool(data.get("hole_down", false))
	for i in range(dealer_cards.size()):
		dealer_nodes.append(_make_card(dealer_cards[i], hole_down and i == 0))
	for hand in player_hands:
		for card_data in hand["cards"]:
			hand["nodes"].append(_make_card(card_data, false))

	if phase != "BETTING" and phase != "PLAYER_TURN" and phase != "ROUND_OVER":
		var settled := false
		for hand in player_hands:
			if hand["outcome"] != "":
				settled = true
		phase = "ROUND_OVER" if settled else "PLAYER_TURN"

	active_hand = clampi(active_hand, 0, maxi(player_hands.size() - 1, 0))
	input_locked = false
	_layout_all(false)
	_update_ui()
	return true


func _cards_from_json(raw) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for c in raw:
		if typeof(c) == TYPE_ARRAY and c.size() >= 2:
			out.append([int(c[0]), int(c[1])])
	return out
