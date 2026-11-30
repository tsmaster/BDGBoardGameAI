class_name BDGAIPlayer
extends RefCounted
## Base class for all AI algorithms. Swap implementations at runtime freely.

var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

## Make results reproducible.
func set_seed(seed_value: int) -> void:
	rng.seed = seed_value

## Human-readable algorithm name for UI menus.
func get_display_name() -> String:
	return "AI"

## Pick a move for state.get_current_player(). Must not mutate `state`.
## Returns null if there are no legal moves. `state` must not be a chance node.
func choose_move(_state: BDGGameState) -> Variant:
	push_error("BDGAIPlayer.choose_move() not implemented")
	return null
