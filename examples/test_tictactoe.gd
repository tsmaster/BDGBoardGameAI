extends SceneTree
## godot --headless --path . -s examples/test_tictactoe.gd

var failures := 0

func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failures += 1

func _state(p0: Array, p1: Array, to_move: int) -> TicTacToeState:
	var s := TicTacToeState.new()
	for i in p0:
		s.cells[i] = 0
	for i in p1:
		s.cells[i] = 1
	s.current = to_move
	return s

## Plays `a` (as player a_player) against `b`; returns a's terminal value.
func _play(a: BDGAIPlayer, b: BDGAIPlayer, a_player: int) -> float:
	var s := TicTacToeState.new()
	while not s.is_terminal():
		var ai := a if s.get_current_player() == a_player else b
		s.apply_move(ai.choose_move(s))
	return s.get_terminal_value(a_player)

func _init() -> void:
	# Rules
	var s := TicTacToeState.new()
	check(s.get_legal_moves().size() == 9 and not s.is_terminal(), "empty board: 9 moves, not terminal")
	var w := _state([0, 1, 2], [3, 4], 1)
	check(w.is_terminal() and w.get_terminal_value(0) == 1.0 and w.get_terminal_value(1) == -1.0
		and w.get_legal_moves().is_empty(), "row win is terminal with no moves")
	var d := _state([0, 1, 5, 6, 7], [2, 3, 4, 8], 1)
	check(d.is_terminal() and d.get_terminal_value(0) == 0.0, "full board with no line is a draw")
	var c := s.clone()
	c.apply_move(4)
	check(s.cells[4] == -1 and c.cells[4] == 0 and c.current == 1, "clone is independent; apply_move switches turn")

	# Tactics, for every minimax configuration
	for ab in [false, true]:
		var tag := "alpha-beta" if ab else "plain"
		var ai := BDGMinimaxAI.new(2, ab)
		check(ai.choose_move(_state([0, 1], [3, 8], 0)) == 2, "%s minimax takes the win" % tag)
		ai = BDGMinimaxAI.new(4, ab)
		check(ai.choose_move(_state([0, 1], [4], 1)) == 2, "%s minimax blocks the loss" % tag)
	check(BDGMinimaxAI.new(2).choose_move(_state([0, 1, 5, 6, 7], [2, 3, 4, 8], 1)) == null,
		"no moves returns null")

	# Perfect play: 9-ply never loses; alpha-beta prunes
	var losses := 0
	var opponents := {"Random": BDGRandomAI.new(), "MCTS 300": BDGMCTSAI.new(300), "itself": BDGMinimaxAI.new(9, true)}
	for name in opponents:
		var wins := 0
		var draws := 0
		for g in 10:
			var v := _play(BDGMinimaxAI.new(9, true), opponents[name], g % 2)
			if v < 0:
				losses += 1
			elif v > 0:
				wins += 1
			else:
				draws += 1
		print("     9-ply vs %s: %d wins, %d draws" % [name, wins, draws])
	check(losses == 0, "9-ply alpha-beta never loses")
	var self_draws := 0
	for g in 6:
		if _play(BDGMinimaxAI.new(9, true), BDGMinimaxAI.new(9, false), g % 2) == 0.0:
			self_draws += 1
	check(self_draws == 6, "perfect vs perfect always draws")
	var ab := BDGMinimaxAI.new(9, true)
	var pl := BDGMinimaxAI.new(9, false)
	ab.choose_move(TicTacToeState.new())
	pl.choose_move(TicTacToeState.new())
	check(ab.nodes_visited < pl.nodes_visited / 5, "alpha-beta visits far fewer nodes (%d vs %d)" % [ab.nodes_visited, pl.nodes_visited])

	# Weak/strong ordering
	var random_wins := 0
	for g in 20:
		if _play(BDGMCTSAI.new(300), BDGRandomAI.new(), g % 2) > 0:
			random_wins += 1
	check(random_wins >= 15, "MCTS 300 beats Random in >=15/20 (%d)" % random_wins)

	# The MCTS search tree is freed after each move
	var mcts := BDGMCTSAI.new(300)
	var objects_before := Performance.get_monitor(Performance.OBJECT_COUNT)
	for g in 3:
		mcts.choose_move(TicTacToeState.new())
	var kept := int(Performance.get_monitor(Performance.OBJECT_COUNT) - objects_before)
	check(kept == 0, "MCTS leaves no objects behind (%d)" % kept)

	# Registry
	for n in BDGAIRegistry.get_names():
		check(BDGAIRegistry.create(n) != null and BDGAIRegistry.create(n).choose_move(TicTacToeState.new()) != null,
			"registry creates '%s' and it moves" % n)

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
