class_name BDGGameState
extends RefCounted
## Abstract interface a game implements so any BDGAIPlayer can play it.
##
## Two-player, alternating (or pass-capable), full-information, deterministic.
## A "move" is an opaque Variant (int, Vector2i, Array, ...). The AI only passes
## moves back into apply_move(), so the game defines their meaning.
##
## Players are ints. Use any ids you like (e.g. 0 and 1).

## Independent copy of this state. Must not share mutable data with the original.
func clone() -> BDGGameState:
	push_error("BDGGameState.clone() not implemented")
	return null

## Id of the player who moves next.
func get_current_player() -> int:
	push_error("BDGGameState.get_current_player() not implemented")
	return 0

## All legal moves for the current player. Empty when terminal.
func get_legal_moves() -> Array:
	push_error("BDGGameState.get_legal_moves() not implemented")
	return []

## Apply a move in place and advance the turn.
func apply_move(_move: Variant) -> void:
	push_error("BDGGameState.apply_move() not implemented")

func is_terminal() -> bool:
	push_error("BDGGameState.is_terminal() not implemented")
	return true

## Final outcome from `player`'s view, only called when is_terminal():
## +1.0 win, 0.0 draw, -1.0 loss.
func get_terminal_value(_player: int) -> float:
	push_error("BDGGameState.get_terminal_value() not implemented")
	return 0.0

## Heuristic for non-terminal states from `player`'s view, in [-1, 1].
## Used by depth-limited minimax. Default 0 (no knowledge); override for strength.
func evaluate(_player: int) -> float:
	return 0.0
