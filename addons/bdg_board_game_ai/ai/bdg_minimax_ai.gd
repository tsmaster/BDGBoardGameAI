class_name BDGMinimaxAI
extends BDGAIPlayer
## Fixed-depth minimax with optional alpha-beta pruning. On games with chance
## nodes it is expectiminimax: a chance node is worth the probability-weighted
## average of its outcomes.
##
## Alpha-beta cannot cut off between the outcomes of a chance node, so it saves
## much less on games with chance. It still gives the same values.

## Decisions to look ahead (1 = just evaluate the results of our own moves).
## Chance nodes are free: they are always expanded, even at the depth limit.
var depth := 4
var use_alpha_beta := true
## Nodes visited by the last choose_move(); handy for comparing pruning.
var nodes_visited := 0
## Value of the move picked by the last choose_move(), from the mover's view.
var last_value := 0.0

var _root_player := 0

func _init(p_depth: int = 4, p_use_alpha_beta: bool = true) -> void:
	super._init()
	depth = p_depth
	use_alpha_beta = p_use_alpha_beta

func get_display_name() -> String:
	return "Minimax %d-ply%s" % [depth, " + alpha-beta" if use_alpha_beta else ""]

func choose_move(state: BDGGameState) -> Variant:
	var moves := state.get_legal_moves()
	if moves.is_empty():
		return null
	_root_player = state.get_current_player()
	nodes_visited = 0
	var best_value := -INF
	var best_moves := []
	for move in moves:
		var child := state.clone()
		child.apply_move(move)
		# Full window per root move so ties are exact and can be broken randomly.
		var value := _search(child, depth - 1, -INF, INF)
		if value > best_value:
			best_value = value
			best_moves = [move]
		elif value == best_value:
			best_moves.append(move)
	last_value = best_value
	return best_moves[rng.randi() % best_moves.size()]

## Value from _root_player's perspective. Whose turn it is decides max vs min,
## so passes and extra turns work.
func _search(state: BDGGameState, remaining: int, alpha: float, beta: float) -> float:
	nodes_visited += 1
	if state.is_terminal():
		return state.get_terminal_value(_root_player)
	if state.is_chance_node():
		return _average(state, remaining)
	if remaining <= 0:
		return state.evaluate(_root_player)
	var maximizing := state.get_current_player() == _root_player
	var best := -INF if maximizing else INF
	for move in state.get_legal_moves():
		var child := state.clone()
		child.apply_move(move)
		var value := _search(child, remaining - 1, alpha, beta)
		if maximizing:
			best = maxf(best, value)
			alpha = maxf(alpha, best)
		else:
			best = minf(best, value)
			beta = minf(beta, best)
		if use_alpha_beta and alpha >= beta:
			break
	return best

## Expected value of a chance node. Each outcome is searched with a full window,
## because a bound on one outcome says nothing exact about the average.
func _average(state: BDGGameState, remaining: int) -> float:
	var sum := 0.0
	for pair in state.get_chance_outcomes():
		if pair[1] <= 0.0:
			continue
		var child := state.clone()
		child.apply_move(pair[0])
		sum += pair[1] * _search(child, remaining, -INF, INF)
	return sum
