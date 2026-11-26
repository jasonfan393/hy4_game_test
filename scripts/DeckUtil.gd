extends RefCounted
class_name DeckUtil

# Suits: 0 = spades, 1 = hearts, 2 = diamonds, 3 = clubs.
# Ranks: 2..10, 11 = J, 12 = Q, 13 = K, 14 = A.

static func make_deck() -> Array:
	var d: Array = []
	for s in range(4):
		for r in range(2, 15):
			d.append([s, r])
	return d


static func shuffle(deck: Array, rng: RandomNumberGenerator = null) -> void:
	var generator := rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()
	for i in range(deck.size() - 1, 0, -1):
		var j := generator.randi_range(0, i)
		var tmp: Array = deck[i]
		deck[i] = deck[j]
		deck[j] = tmp


static func draw(deck: Array) -> Array:
	if deck.is_empty():
		return [0, 2]
	return deck.pop_back()


static func rank_value(rank: int) -> int:
	return mini(rank, 10)


static func best_value(cards: Array) -> int:
	var total := 0
	var aces := 0
	for c in cards:
		var r: int = c[1]
		if r == 14:
			aces += 1
			total += 11
		elif r >= 10:
			total += 10
		else:
			total += r
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total


static func is_soft(cards: Array) -> bool:
	var total := 0
	var aces := 0
	for c in cards:
		var r: int = c[1]
		if r == 14:
			aces += 1
			total += 11
		elif r >= 10:
			total += 10
		else:
			total += r
	return aces > 0 and total <= 21


static func is_blackjack(cards: Array) -> bool:
	if cards.size() != 2 or best_value(cards) != 21:
		return false
	var has_ace := false
	var has_ten := false
	for c in cards:
		if c[1] == 14:
			has_ace = true
		if rank_value(c[1]) == 10:
			has_ten = true
	return has_ace and has_ten


static func can_split(cards: Array) -> bool:
	if cards.size() != 2:
		return false
	return rank_value(cards[0][1]) == rank_value(cards[1][1])
