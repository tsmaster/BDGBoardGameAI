extends SceneTree
## godot --headless --path . -s examples/test_pig.gd
## Tests expectiminimax on hand-worked trees and on Pig.

var failures := 0

## One decision between a sure thing and a gamble. Gambling reaches a chance
## node; after one of its outcomes the opponent picks the result.
class GambleState:
	extends BDGGameState

	var sure := 0.0
	var at := "start"
	var value := 0.0  # for player 0

	func _init(p_sure: float = 0.0) -> void:
		sure = p_sure

	func clone() -> BDGGameState:
		var s := GambleState.new(sure)
		s.at = at
		s.value = value
		return s

	func get_current_player() -> int:
		return 1 if at == "reply" else 0

	func is_chance_node() -> bool:
		return at == "chance"

	func get_chance_outcomes() -> Array:
		return [["good", 0.75], ["bad", 0.25]] if at == "chance" else []

	func get_legal_moves() -> Array:
		match at:
			"start":
				return ["sure", "gamble"]
			"reply":
				return [0.8, 1.0]
		return []

	func apply_move(move: Variant) -> void:
		if at == "chance":
			at = "reply" if move == "good" else "end"
			value = -1.0
		elif at == "reply":
			at = "end"
			value = move
		elif move == "sure":
			at = "end"
			value = sure
		else:
			at = "chance"

	func is_terminal() -> bool:
		return at == "end"

	func get_terminal_value(player: int) -> float:
		return value if player == 0 else -value


## Pig whose evaluate() is the exact value from the solver. A correct search then
## returns the exact value at any depth.
class OraclePig:
	extends PigState

	var solver: PigSolver

	func _init(p_solver: PigSolver) -> void:
		super._init(p_solver.target)
		solver = p_solver

	func clone() -> BDGGameState:
		var s := OraclePig.new(solver)
		_copy_to(s)
		return s

	func evaluate(player: int) -> float:
		assert(not rolling)
		var chance := solver.win(scores[current], scores[1 - current], turn_total)
		var for_current := 2.0 * chance - 1.0
		return for_current if player == current else -for_current


## A random tree for testing pruning with chance. Plies cycle through a chance
## node and then two decisions, one per player, so the second decision can be
## cut off. Pig never has that shape.
class TreeState:
	extends BDGGameState

	const PLIES := 9

	var path: Array[int] = []
	var seed_value := 0

	func clone() -> BDGGameState:
		var s := TreeState.new()
		s.path = path.duplicate()
		s.seed_value = seed_value
		return s

	func get_current_player() -> int:
		return 1 if path.size() % 3 == 2 else 0

	func is_chance_node() -> bool:
		return path.size() % 3 == 0 and not is_terminal()

	func get_chance_outcomes() -> Array:
		return [[0, 0.2], [1, 0.3], [2, 0.5]] if is_chance_node() else []

	func get_legal_moves() -> Array:
		if is_terminal() or is_chance_node():
			return []
		return [0, 1, 2, 3]

	func apply_move(move: Variant) -> void:
		path.append(move)

	func is_terminal() -> bool:
		return path.size() >= PLIES

	func get_terminal_value(player: int) -> float:
		return evaluate(player)

	## A repeatable pseudo-random value for each position.
	func evaluate(player: int) -> float:
		var value := (hash([seed_value, path]) % 2001) / 1000.0 - 1.0
		return value if player == 0 else -value


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failures += 1

func _pig(target: int, mine: int, theirs: int, total: int, player := 0) -> PigState:
	var s := PigState.new(target)
	s.current = player
	s.scores[player] = mine
	s.scores[1 - player] = theirs
	s.turn_total = total
	return s

## A random position where the player to move has a choice.
func _random_choice(target: int, rng: RandomNumberGenerator) -> PigState:
	var mine := rng.randi_range(0, target - 3)
	return _pig(target, mine, rng.randi_range(0, target - 1),
		rng.randi_range(2, target - mine - 1), rng.randi_range(0, 1))

func _test_rules() -> void:
	var s := PigState.new(20)
	check(s.get_legal_moves() == [PigState.ROLL], "a turn starts with a roll")
	s.apply_move(PigState.ROLL)
	check(s.is_chance_node() and s.get_legal_moves().is_empty()
		and s.get_chance_outcomes().size() == 6, "rolling leads to a six-way chance node")
	s.apply_move(4)
	check(s.turn_total == 4 and s.get_legal_moves().size() == 2, "a 4 adds to the turn total")
	s.apply_move(PigState.HOLD)
	check(s.scores == [4, 0] and s.current == 1 and s.turn_total == 0, "holding banks it")
	s.apply_move(PigState.ROLL)
	s.apply_move(5)
	s.apply_move(PigState.ROLL)
	s.apply_move(1)
	check(s.scores == [4, 0] and s.current == 0 and s.turn_total == 0, "a 1 loses the turn total")
	var w := _pig(20, 15, 0, 5)
	check(w.get_legal_moves() == [PigState.HOLD], "a winning turn total must be held")
	w.apply_move(PigState.HOLD)
	check(w.is_terminal() and w.get_terminal_value(0) == 1.0 and w.get_terminal_value(1) == -1.0,
		"reaching the target wins")

func _test_hand_worked() -> void:
	# Gamble: 0.75 * 0.8 (the opponent's best reply) + 0.25 * -1 = 0.35
	for ab in [false, true]:
		var tag := "alpha-beta" if ab else "plain"
		var ai := BDGMinimaxAI.new(2, ab)
		check(ai.choose_move(GambleState.new(0.3)) == "gamble" and is_equal_approx(ai.last_value, 0.35),
			"%s takes a gamble worth 0.35 over 0.3" % tag)
		check(ai.choose_move(GambleState.new(0.4)) == "sure" and is_equal_approx(ai.last_value, 0.4),
			"%s takes 0.4 over that gamble" % tag)

func _test_against_solver(solver: PigSolver) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for depth in [1, 2, 3, 4]:
		var worst := 0.0
		var wrong := 0
		for n in 60:
			var plain := _random_choice(solver.target, rng)
			var s := OraclePig.new(solver)
			plain._copy_to(s)
			var ai := BDGMinimaxAI.new(depth, true)
			var move = ai.choose_move(s)
			var exact := solver.win(s.scores[s.current], s.scores[1 - s.current], s.turn_total)
			worst = maxf(worst, absf(ai.last_value - (2.0 * exact - 1.0)))
			if move != solver.best_move(s):
				wrong += 1
		check(worst < 1e-6 and wrong == 0,
			"depth %d with exact leaf values is exact (error %s, %d wrong moves)"
				% [depth, String.num_scientific(worst), wrong])

func _test_pruning() -> void:
	var worst := 0.0
	var pruned := 0
	var full := 0
	for n in 20:
		# Start at the first decision, below the opening chance node.
		var s := TreeState.new()
		s.seed_value = n
		s.apply_move(0)
		var ab := BDGMinimaxAI.new(4, true)
		var pl := BDGMinimaxAI.new(4, false)
		ab.choose_move(s)
		pl.choose_move(s)
		worst = maxf(worst, absf(ab.last_value - pl.last_value))
		pruned += ab.nodes_visited
		full += pl.nodes_visited
	check(worst < 1e-9 and pruned < full,
		"alpha-beta matches plain search with chance, using fewer nodes (%d vs %d)" % [pruned, full])

## A shallow search should hold its own against the usual rule of thumb. Run
## pig_tournament.gd for a fuller measurement.
func _test_strength() -> void:
	var ai := BDGMinimaxAI.new(2, true)
	ai.set_seed(3)
	const GAMES := 400
	var search := func(s: PigState) -> String: return ai.choose_move(s)
	var rate := PigPlayers.win_rate(search, PigPlayers.hold_at_20, GAMES, 4)
	check(rate > 0.45,
		"depth 2 holds its own against hold at 20 (%.1f%% of %d games)" % [100 * rate, GAMES])

func _init() -> void:
	_test_rules()
	_test_hand_worked()
	_test_against_solver(PigSolver.new(30))
	_test_pruning()
	_test_strength()
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
