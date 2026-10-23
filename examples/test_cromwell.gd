extends SceneTree
## godot --headless --path . -s examples/test_cromwell.gd

var failures := 0

func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failures += 1

func _init() -> void:
	var s := CromwellCheckersState.new()
	check(s.get_legal_moves().size() == 7, "opening has 7 moves")
	check(not s.is_terminal(), "opening not terminal")

	# Double jump: x at (5,2) jumps o(4,3) -> (3,4), then o(2,5) -> (1,6).
	var d := CromwellCheckersState.from_rows([
		"........", "........", ".....o..", "........",
		"...o....", "..x.....", "........", "........"], 0)
	var m := d.get_legal_moves()
	check(m == [Vector2i(5 * 8 + 2, 3 * 8 + 4)], "jump is forced and only move")
	d.apply_move(m[0])
	check(d.get_current_player() == 0, "same player moves again after jump")
	check(d.get_legal_moves() == [Vector2i(3 * 8 + 4, 1 * 8 + 6)], "chain restricted to jumping piece")
	d.apply_move(d.get_legal_moves()[0])
	check(d.get_current_player() == 1, "turn passes after chain ends")
	check(not d.cells.has(1), "both captured pieces removed")
	check(d.is_terminal() and d.get_terminal_value(0) == 1.0 and d.get_terminal_value(1) == -1.0,
		"opponent with no pieces loses")

	# Mandatory capture beats a simple step.
	var f := CromwellCheckersState.from_rows([
		"........", "........", "........", "........",
		"...o....", "..x.x...", "........", "........"], 0)
	for mv in f.get_legal_moves():
		check(absi(mv.y / 8 - mv.x / 8) == 2, "only jumps offered (%s)" % str(mv))

	# Options.
	var chain_rows := [
		"........", "........", ".....o..", "........",
		"...o....", "..x.....", "........", "........"]
	var opt := CromwellCheckersState.from_rows(chain_rows, 0, {"mandatory_continuation": false})
	opt.apply_move(opt.get_legal_moves()[0])
	check(opt.get_current_player() == 0 and opt.get_legal_moves().has(CromwellCheckersState.STOP),
		"optional continuation offers STOP")
	opt.apply_move(CromwellCheckersState.STOP)
	check(opt.get_current_player() == 1 and opt.chain_piece == -1, "STOP passes the turn")

	var nm := CromwellCheckersState.from_rows([
		"........", "........", "........", "........",
		"...o....", "..x.....", "........", "........"], 0, {"mandatory_capture": false})
	var nm_moves := nm.get_legal_moves()
	check(nm_moves.size() == 2 and nm_moves.has(Vector2i(42, 33)), "non-mandatory capture also offers steps")

	# Player 1's man at (5,2) with an enemy at (4,3) behind it: backward jump to (3,4).
	var back_rows := [
		"........", "........", "........", "........",
		"...x....", "..o.....", "........", "........"]
	var back := CromwellCheckersState.from_rows(back_rows, 1, {"men_jump_backward": true})
	check(back.get_legal_moves() == [Vector2i(5 * 8 + 2, 3 * 8 + 4)], "backward jump allowed when option set")
	var fwd_only := CromwellCheckersState.from_rows(back_rows, 1)
	check(fwd_only.get_legal_moves().size() == 2 and not fwd_only.get_legal_moves().has(Vector2i(42, 28)),
		"backward jump absent by default (steps only)")

	var draw := CromwellCheckersState.from_rows([
		"........", "........", "........", "........",
		"........", "........", "........", "........"], 0, {"stalemate_is_loss": false})
	check(draw.is_terminal() and draw.get_terminal_value(0) == 0.0, "stalemate can be a draw")
	var one_row := CromwellCheckersState.new({"rows_per_side": 1})
	check(one_row.cells.count(0) == 4 and one_row.cells.count(1) == 4, "rows_per_side=1 gives 4 men each")

	# Random playouts terminate, and clone is independent.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var longest := 0
	for g in 200:
		var st := CromwellCheckersState.new()
		var n := 0
		while not st.is_terminal() and n < 1000:
			var lm := st.get_legal_moves()
			st.apply_move(lm[rng.randi() % lm.size()])
			n += 1
		longest = maxi(longest, n)
		if n >= 1000:
			check(false, "playout did not terminate")
			break
	check(longest < 1000, "200 random playouts terminate (longest %d moves)" % longest)
	var c := s.clone()
	c.apply_move(c.get_legal_moves()[0])
	check(s.get_legal_moves().size() == 7 and s.cells != c.cells, "clone is independent")

	# AI matchups (first listed AI moves first as player 0, then swapped).
	var matchups := [
		["MCTS", "Random"], ["Minimax (alpha-beta)", "Random"],
		["MCTS", "Minimax (alpha-beta)"]]
	for mu in matchups:
		var w := [0, 0]
		for g in 6:
			var ai_a := BDGAIRegistry.create(mu[0], 300 if mu[0] == "MCTS" else 4)
			var ai_b := BDGAIRegistry.create(mu[1], 300 if mu[1] == "MCTS" else 4)
			var a_player := g % 2
			var st := CromwellCheckersState.new()
			while not st.is_terminal():
				var ai := ai_a if st.get_current_player() == a_player else ai_b
				st.apply_move(ai.choose_move(st))
			w[0 if st.get_terminal_value(a_player) > 0 else 1] += 1
		print("%s vs %s: %d - %d" % [mu[0], mu[1], w[0], w[1]])

	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
