extends SceneTree
## Play against an AI in the terminal. Use ./play.sh rather than calling directly.
## User args: game ai strength side     e.g.  tictactoe MCTS 1000 first

const GAMES := ["tictactoe", "cromwell"]

func _new_game(game: String) -> BDGGameState:
	match game:
		"tictactoe": return TicTacToeState.new()
		"cromwell": return CromwellCheckersState.new()
	return null

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var game := args[0] if args.size() > 0 else "tictactoe"
	var ai_name := args[1] if args.size() > 1 else "MCTS"
	var strength := int(args[2]) if args.size() > 2 else 0
	var side := args[3] if args.size() > 3 else "first"
	var s := _new_game(game)
	if s == null or not ai_name in BDGAIRegistry.get_names():
		printerr("Unknown game or AI. Games: %s. AIs: %s" % [GAMES, Array(BDGAIRegistry.get_names())])
		quit(2)
		return
	var ai := BDGAIRegistry.create(ai_name, strength)
	var human := 1 if side == "second" else 0
	print("%s: you are %s (%s). AI: %s. Type a move, 'moves' to list them, or 'quit'." % [
		game, s.player_label(human), "moving first" if human == 0 else "moving second", ai.get_display_name()])

	while not s.is_terminal():
		print("\n" + s.render())
		var p := s.get_current_player()
		var moves := s.get_legal_moves()
		if p != human:
			var t0 := Time.get_ticks_msec()
			var m = ai.choose_move(s)
			print("AI (%s) plays %s  [%d ms]" % [s.player_label(p), s.describe_move(m), Time.get_ticks_msec() - t0])
			s.apply_move(m)
			continue
		var chosen: Variant = null
		var have := false
		while not have:
			printraw("Your move (%s)> " % s.player_label(p))
			var raw := OS.read_string_from_stdin(256)
			if raw == "":
				print("\n(input closed)")
				quit()
				return
			var text := raw.strip_edges().to_lower()
			if text == "quit" or text == "q":
				quit()
				return
			if text == "moves":
				print("Legal: " + ", ".join(moves.map(func(x): return s.describe_move(x))))
				continue
			for m in moves:
				if s.describe_move(m).to_lower() == text:
					chosen = m
					have = true
					break
			if not have:
				print("Not a legal move. Type 'moves' to list them.")
		s.apply_move(chosen)

	print("\n" + s.render())
	var v := s.get_terminal_value(human)
	print("You win!" if v > 0 else ("You lose." if v < 0 else "Draw."))
	quit()
