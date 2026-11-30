class_name BDGMCTSAI
extends BDGAIPlayer
## Monte Carlo Tree Search (UCT) with random playouts.

## Stop after this many iterations, or max_time_ms, whichever comes first.
## Set max_time_ms to 0 to disable the time limit.
var iterations := 1000
var max_time_ms := 0
var exploration := 1.4142
## Playouts stop after this many moves and score via evaluate() (0 = no cap).
var max_rollout_depth := 0

## Nodes hold references to their children only. A reference back to the parent
## would make a cycle, which reference counting never frees.
class _Node:
	var move: Variant            # move that led here from parent
	var mover := 0               # player who made that move
	var untried: Array
	var children: Array[_Node] = []
	var visits := 0
	var wins := 0.0              # score for `mover`, each playout in [0, 1]

func _init(p_iterations: int = 1000, p_max_time_ms: int = 0) -> void:
	super._init()
	iterations = p_iterations
	max_time_ms = p_max_time_ms

func get_display_name() -> String:
	return "MCTS %d" % iterations

func choose_move(state: BDGGameState) -> Variant:
	var moves := state.get_legal_moves()
	if moves.is_empty():
		return null
	if moves.size() == 1:
		return moves[0]
	var root := _Node.new()
	root.untried = moves.duplicate()
	root.mover = state.get_current_player()
	var start := Time.get_ticks_msec()
	var i := 0
	while i < iterations:
		if max_time_ms > 0 and Time.get_ticks_msec() - start >= max_time_ms:
			break
		_iterate(root, state)
		i += 1
	# Most-visited child is the most robust choice.
	var best: _Node = root.children[0]
	for c in root.children:
		if c.visits > best.visits:
			best = c
	return best.move

func _iterate(root: _Node, root_state: BDGGameState) -> void:
	var node := root
	var path: Array[_Node] = [root]
	var state := root_state.clone()
	# Selection
	while node.untried.is_empty() and not node.children.is_empty():
		node = _select_child(node)
		path.append(node)
		state.apply_move(node.move)
	# Expansion
	if not node.untried.is_empty():
		var idx := rng.randi() % node.untried.size()
		var move = node.untried[idx]
		node.untried[idx] = node.untried[-1]
		node.untried.pop_back()
		var child := _Node.new()
		child.move = move
		child.mover = state.get_current_player()
		state.apply_move(move)
		if not state.is_terminal():
			child.untried = state.get_legal_moves()
		node.children.append(child)
		path.append(child)
	# Simulation
	var depth := 0
	while not state.is_terminal():
		if max_rollout_depth > 0 and depth >= max_rollout_depth:
			break
		var legal := state.get_legal_moves()
		state.apply_move(legal[rng.randi() % legal.size()])
		depth += 1
	# Backpropagation: score each node from its own mover's perspective.
	for visited in path:
		var v := state.get_terminal_value(visited.mover) if state.is_terminal() else state.evaluate(visited.mover)
		visited.visits += 1
		visited.wins += (v + 1.0) * 0.5

func _select_child(node: _Node) -> _Node:
	var best: _Node = null
	var best_score := -INF
	var log_n := log(float(node.visits))
	for c in node.children:
		var score := c.wins / c.visits + exploration * sqrt(log_n / c.visits)
		if score > best_score:
			best_score = score
			best = c
	return best
