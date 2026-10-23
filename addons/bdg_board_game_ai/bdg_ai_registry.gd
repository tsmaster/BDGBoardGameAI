class_name BDGAIRegistry
extends RefCounted
## Runtime algorithm selection: list names for a menu, create by name.

static func get_names() -> PackedStringArray:
	return PackedStringArray(["Random", "Minimax", "Minimax (alpha-beta)", "MCTS"])

## `strength` is plies for minimax and iterations for MCTS; <= 0 uses defaults.
static func create(ai_name: String, strength: int = 0) -> BDGAIPlayer:
	match ai_name:
		"Random":
			return BDGRandomAI.new()
		"Minimax":
			return BDGMinimaxAI.new(strength if strength > 0 else 4, false)
		"Minimax (alpha-beta)":
			return BDGMinimaxAI.new(strength if strength > 0 else 4, true)
		"MCTS":
			return BDGMCTSAI.new(strength if strength > 0 else 1000)
	push_error("Unknown AI: %s" % ai_name)
	return null
