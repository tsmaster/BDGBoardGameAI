extends SceneTree
## Headless smoke test:  godot --headless --path . -s examples/ai_tournament.gd

func _init() -> void:
	var names := BDGAIRegistry.get_names()
	for a in names:
		for b in names:
			var wins := [0, 0, 0]  # a wins, b wins, draws
			for g in 10:
				var ais := [BDGAIRegistry.create(a, 200 if a == "MCTS" else 0), BDGAIRegistry.create(b, 200 if b == "MCTS" else 0)]
				var s := TicTacToeState.new()
				# Alternate who starts so neither side is favored.
				var first := g % 2
				while not s.is_terminal():
					var p := s.get_current_player()
					s.apply_move(ais[(p + first) % 2].choose_move(s))
				var va := s.get_terminal_value((0 + first) % 2)
				wins[0 if va > 0 else (1 if va < 0 else 2)] += 1
			print("%-22s vs %-22s  A:%d B:%d draw:%d" % [a, b, wins[0], wins[1], wins[2]])
	quit()
