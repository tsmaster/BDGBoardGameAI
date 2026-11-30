extends SceneTree
## Measures search depths against "hold at 20" and optimal play in 100-point Pig.
## Takes several minutes:  godot --headless --path . -s examples/pig_tournament.gd
## Optional user args: games, then depths. For example:  -- 4000 1 2 3

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var games := int(args[0]) if args.size() > 0 else 2000
	var depths := []
	for i in range(1, args.size()):
		depths.append(int(args[i]))
	if depths.is_empty():
		depths = [1, 2, 3]

	var start := Time.get_ticks_msec()
	var solver := PigSolver.new(100)
	print("solved 100-point Pig in %d s" % ((Time.get_ticks_msec() - start) / 1000))
	print("first player wins %.4f of optimal games" % solver.win(0, 0, 0))
	var optimal := func(s: PigState) -> String: return solver.best_move(s)
	print("win rates over %d games:" % games)
	print("optimal vs hold at 20: %.1f%%" % (
		100 * PigPlayers.win_rate(optimal, PigPlayers.hold_at_20, games, 10)))
	for depth in depths:
		var ai := BDGMinimaxAI.new(depth, true)
		ai.set_seed(depth)
		var search := func(s: PigState) -> String: return ai.choose_move(s)
		var vs_hold := PigPlayers.win_rate(search, PigPlayers.hold_at_20, games, 10)
		print("depth %d vs hold at 20: %.1f%%" % [depth, 100 * vs_hold])
		var vs_optimal := PigPlayers.win_rate(search, optimal, games, 11)
		print("depth %d vs optimal:    %.1f%%" % [depth, 100 * vs_optimal])
	quit()
