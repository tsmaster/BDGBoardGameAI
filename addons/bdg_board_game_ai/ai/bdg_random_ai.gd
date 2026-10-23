class_name BDGRandomAI
extends BDGAIPlayer

func get_display_name() -> String:
	return "Random"

func choose_move(state: BDGGameState) -> Variant:
	var moves := state.get_legal_moves()
	if moves.is_empty():
		return null
	return moves[rng.randi() % moves.size()]
