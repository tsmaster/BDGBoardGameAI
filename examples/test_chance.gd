extends SceneTree
## godot --headless --path . -s examples/test_chance.gd

var failures := 0

## A tiny race for testing chance nodes. Each turn rolls four coins (0 to 4),
## then the player takes the roll or passes. A roll of 0 only allows a pass.
## First to TARGET wins.
class RaceState:
	extends BDGGameState

	const TARGET := 12
	const NO_ROLL := -1
	const TAKE := "take"
	const PASS := "pass"

	var scores: Array[int] = [0, 0]
	var current := 0
	var roll := NO_ROLL

	func clone() -> BDGGameState:
		var s := RaceState.new()
		s.scores = scores.duplicate()
		s.current = current
		s.roll = roll
		return s

	func get_current_player() -> int:
		return current

	func is_chance_node() -> bool:
		return roll == NO_ROLL and not is_terminal()

	func get_chance_outcomes() -> Array:
		if not is_chance_node():
			return []
		return [[0, 0.0625], [1, 0.25], [2, 0.375], [3, 0.25], [4, 0.0625]]

	func get_legal_moves() -> Array:
		if is_terminal() or is_chance_node():
			return []
		return [PASS] if roll == 0 else [TAKE, PASS]

	func apply_move(move: Variant) -> void:
		if is_chance_node():
			roll = move
			return
		if move == TAKE:
			scores[current] += roll
		roll = NO_ROLL
		current = 1 - current

	func is_terminal() -> bool:
		return scores[0] >= TARGET or scores[1] >= TARGET

	func get_terminal_value(player: int) -> float:
		return 1.0 if scores[player] >= TARGET else -1.0


## Two chance nodes in a row, to check that both are resolved. The first has an
## impossible outcome.
class DoubleChanceState:
	extends BDGGameState

	var results := []

	func is_terminal() -> bool:
		return false

	func is_chance_node() -> bool:
		return results.size() < 2

	func get_chance_outcomes() -> Array:
		if results.is_empty():
			return [["never", 0.0], ["first", 1.0]]
		return [["second", 1.0], ["never", 0.0]]

	func apply_move(move: Variant) -> void:
		results.append(move)


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failures += 1

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _init() -> void:
	# Defaults keep deterministic games unchanged
	var t := TicTacToeState.new()
	check(not t.is_chance_node() and t.get_chance_outcomes().is_empty(),
		"a game without chance has no chance nodes")
	check(t.resolve_chance_nodes(_rng(1)).is_empty() and t.get_legal_moves().size() == 9,
		"resolving a decision node changes nothing")

	# Resolving
	var s := RaceState.new()
	var applied := s.resolve_chance_nodes(_rng(1))
	check(applied.size() == 1 and applied[0] == s.roll, "returns the applied roll")
	check(not s.is_chance_node() and not s.get_legal_moves().is_empty() and s.current == 0,
		"leaves a decision node for the same player")
	var d := DoubleChanceState.new()
	check(d.resolve_chance_nodes(_rng(1)) == ["first", "second"],
		"resolves consecutive chance nodes, skipping impossible outcomes")
	var over := RaceState.new()
	over.scores[0] = RaceState.TARGET
	check(over.resolve_chance_nodes(_rng(1)).is_empty(), "does nothing when terminal")

	# Sampling
	var rng := _rng(2)
	var start := RaceState.new()
	var counts := [0, 0, 0, 0, 0]
	const SAMPLES := 32000
	for i in SAMPLES:
		counts[start.sample_chance_outcome(rng)] += 1
	var close := true
	for pair in start.get_chance_outcomes():
		close = close and absf(float(counts[pair[0]]) / SAMPLES - pair[1]) < 0.01
	check(close, "outcomes appear in proportion to their probabilities %s" % [counts])
	check(start.roll == RaceState.NO_ROLL, "sampling does not apply the outcome")
	var a := RaceState.new()
	var b := RaceState.new()
	var rng_a := _rng(3)
	var rng_b := _rng(3)
	var same := true
	for i in 20:
		same = same and a.sample_chance_outcome(rng_a) == b.sample_chance_outcome(rng_b)
	check(same, "the same seed gives the same outcomes")

	# Random AI plays whole games
	var ai := BDGRandomAI.new()
	ai.set_seed(4)
	var dice := _rng(5)
	var finished := 0
	for g in 100:
		var game := RaceState.new()
		for turn in 1000:
			game.resolve_chance_nodes(dice)
			if game.is_terminal():
				finished += 1
				break
			game.apply_move(ai.choose_move(game))
	check(finished == 100, "Random AI finishes 100 games with chance (%d)" % finished)

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
