class_name BDGGameState
extends RefCounted
## Abstract interface a game implements so any BDGAIPlayer can play it.
##
## Two-player, alternating (or pass-capable), full-information.
## A "move" is an opaque Variant (int, Vector2i, Array, ...). The AI only passes
## moves back into apply_move(), so the game defines their meaning.
##
## Chance (dice, card draws) is optional. A game with chance has two kinds of
## non-terminal state:
##   decision node  the current player picks from get_legal_moves()
##   chance node    is_chance_node() is true, get_legal_moves() is empty, and
##                  apply_move() takes an outcome from get_chance_outcomes()
## choose_move() is only for decision nodes, so call resolve_chance_nodes()
## first. If an outcome leaves a player with nothing to do, offer a single
## "pass" move at the following decision node.
##
## BDGMinimaxAI and BDGMCTSAI cannot search games with chance yet.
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

## All legal moves for the current player. Empty when terminal or at a chance
## node.
func get_legal_moves() -> Array:
	push_error("BDGGameState.get_legal_moves() not implemented")
	return []

## Apply a move (or, at a chance node, an outcome) in place and advance the
## game.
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

## True when what happens next is decided by chance, not by a player. Games
## without chance keep the default.
func is_chance_node() -> bool:
	return false

## At a chance node, every possible result as [outcome, probability] pairs. An
## outcome is an opaque Variant, like a move. Probabilities must sum to 1.
## get_current_player() is still the player whose turn it is.
func get_chance_outcomes() -> Array:
	return []

## Picks one outcome of this chance node at random, weighted by probability,
## without applying it. Returns null if there are no outcomes.
func sample_chance_outcome(rng: RandomNumberGenerator) -> Variant:
	var outcomes := get_chance_outcomes()
	var target := rng.randf()
	var total := 0.0
	var chosen: Variant = null
	for pair in outcomes:
		if pair[1] <= 0.0:
			continue
		# Kept in case rounding leaves the total just short of the target.
		chosen = pair[0]
		total += pair[1]
		if target < total:
			break
	if chosen == null:
		push_error("BDGGameState: a chance node has no possible outcome")
	return chosen

## Samples and applies outcomes until this state is a decision node or terminal.
## Changes this state in place. Returns the outcomes applied, in order, so a game
## can show the rolls. Does nothing if this is not a chance node.
func resolve_chance_nodes(rng: RandomNumberGenerator) -> Array:
	var applied := []
	while not is_terminal() and is_chance_node():
		var outcome: Variant = sample_chance_outcome(rng)
		if outcome == null:
			break
		apply_move(outcome)
		applied.append(outcome)
	return applied
