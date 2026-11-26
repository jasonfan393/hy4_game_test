extends SceneTree

# Development harness: drives the game and writes screenshots to /tmp/opencode.
# Run with: godot --path . --script res://tests/DriveTest.gd

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _until(condition: Callable, limit: int = 400) -> void:
	var i := 0
	while not condition.call() and i < limit:
		i += 1
		await process_frame
	if i >= limit:
		print("TIMEOUT waiting for condition")


func _shot(path: String) -> void:
	await _frames(3)
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)


func _check(condition: bool, text: String) -> void:
	if condition:
		print("PASS ", text)
	else:
		failures += 1
		print("FAIL ", text)


# start_round() shuffles and then awaits the shuffle animation, so the deck can
# be overridden immediately after the call for deterministic test hands.
func _forced_round(game, arrangement: Array) -> void:
	game.start_round()
	game.deck = arrangement
	await _until(func(): return game.phase == "PLAYER_TURN" or game.phase == "ROUND_OVER")


func _run() -> void:
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(8)
	await _shot("/tmp/opencode/menu.png")

	main._start_game(false)
	await _frames(5)
	var game = main.game
	game.new_game()
	await _frames(3)
	_check(game.phase == "BETTING", "new game starts in betting phase")

	# Draw order is reversed: last element is dealt first.
	# player 8S, dealer hole 10S, player 8H, dealer up 6C
	await _forced_round(game, [
		[0, 2], [1, 3], [2, 4], [3, 5], [0, 6], [1, 7], [2, 9], [3, 10],
		[3, 6], [1, 8], [0, 10], [0, 8]
	])
	_check(game.phase == "PLAYER_TURN", "dealing reaches player turn (phase=%s)" % game.phase)
	_check(DeckUtil.best_value(game.player_hands[0]["cards"]) == 16, "forced player hand is 16")
	_check(DeckUtil.can_split(game.player_hands[0]["cards"]), "forced hand can split")
	await _shot("/tmp/opencode/game_dealt.png")

	game.on_split()
	await _until(func(): return not game.input_locked)
	_check(game.player_hands.size() == 2, "split creates two hands")
	_check(game.bankroll == 950.0, "split deducts second bet (bankroll=%s)" % game.bankroll)
	await _shot("/tmp/opencode/game_split.png")

	game.on_double()
	await _until(func(): return not game.input_locked)
	_check(int(game.player_hands[0]["bet"]) == 50, "double raises bet to 50")
	_check(game.player_hands[0]["outcome"] == "bust", "doubled hand busts")
	_check(game.active_hand == 1, "busted hand auto-advances to the next hand")
	await _shot("/tmp/opencode/game_double.png")

	var guard := 0
	while game.phase == "PLAYER_TURN" and guard < 8:
		guard += 1
		game.on_stand()
		await _until(func(): return not game.input_locked or game.phase != "PLAYER_TURN")
	await _until(func(): return game.phase == "ROUND_OVER")
	_check(game.phase == "ROUND_OVER", "round finishes (phase=%s)" % game.phase)
	await _shot("/tmp/opencode/game_result.png")

	# Save / load round trip in the middle of a hand.
	game.new_game()
	await _forced_round(game, [
		[0, 2], [1, 3], [2, 4], [3, 5],
		[0, 6], [1, 9], [0, 10], [0, 7]
	])
	game.on_hit()
	await _until(func(): return not game.input_locked and game.phase == "PLAYER_TURN")
	var before_bankroll: float = game.bankroll
	var before_cards: int = game.player_hands[0]["cards"].size()
	game.save_state()

	var loaded = load("res://scripts/BlackjackGame.gd").new()
	root.add_child(loaded)
	await _frames(3)
	_check(loaded.load_state(), "save file loads")
	_check(loaded.bankroll == before_bankroll, "loaded bankroll matches")
	_check(loaded.player_hands[0]["cards"].size() == before_cards, "loaded hand matches")
	_check(loaded.dealer_nodes.size() == 2, "loaded dealer cards rebuilt (%d)" % loaded.dealer_nodes.size())
	_check(loaded.phase == "PLAYER_TURN", "loaded phase is player turn (got %s)" % loaded.phase)
	await _shot("/tmp/opencode/game_loaded.png")

	# A bust on a single hand must end the turn without pressing Stand.
	game.new_game()
	await _forced_round(game, [
		[0, 2], [1, 3], [2, 5], [3, 7],
		[2, 5], [3, 6], [0, 10], [1, 9], [0, 13]
	])
	game.on_hit()
	await _until(func(): return game.phase == "ROUND_OVER")
	_check(game.player_hands[0]["outcome"] == "bust", "single hand busts")
	_check(game.player_hands[0]["done"], "busted hand is marked done")
	_check(game.phase == "ROUND_OVER", "round ends without pressing Stand (phase=%s)" % game.phase)

	print("FAILURES ", failures)
	quit()
