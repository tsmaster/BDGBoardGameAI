class_name PigState
extends BDGGameState
## The dice game Pig, a small test game with chance.
##
## On your turn, roll the die as often as you like. A 2 to 6 adds to your turn
## total. A 1 loses the turn total and ends your turn. Holding adds the turn
## total to your score and ends your turn. First to `target` wins.
##
## Moves are ROLL and HOLD. Choosing ROLL leads to a chance node whose outcomes
## are the die faces 1 to 6. HOLD needs a turn total, and once holding would win
## it is the only move.

const ROLL := "roll"
const HOLD := "hold"
const SIDES := 6
## The turn total at which evaluate() assumes a player holds.
const HOLD_AT := 20

var target := 100
var scores: Array[int] = [0, 0]
var current := 0
var turn_total := 0
## True after ROLL, until the die outcome is applied.
var rolling := false

## Expected points from a turn, by turn total below HOLD_AT.
static var _turn_values := PackedFloat64Array()

func _init(p_target: int = 100) -> void:
	target = p_target

func clone() -> BDGGameState:
	var s := PigState.new(target)
	_copy_to(s)
	return s

func _copy_to(s: PigState) -> void:
	s.scores = scores.duplicate()
	s.current = current
	s.turn_total = turn_total
	s.rolling = rolling

func get_current_player() -> int:
	return current

func is_chance_node() -> bool:
	return rolling

func get_chance_outcomes() -> Array:
	var out := []
	if rolling:
		for face in range(1, SIDES + 1):
			out.append([face, 1.0 / SIDES])
	return out

func get_legal_moves() -> Array:
	if rolling or is_terminal():
		return []
	if turn_total == 0:
		return [ROLL]
	if scores[current] + turn_total >= target:
		return [HOLD]
	return [ROLL, HOLD]

func apply_move(move: Variant) -> void:
	if rolling:
		rolling = false
		if move == 1:
			_end_turn()
		else:
			turn_total += move
	elif move == ROLL:
		rolling = true
	else:
		scores[current] += turn_total
		_end_turn()

func _end_turn() -> void:
	turn_total = 0
	current = 1 - current

func is_terminal() -> bool:
	return scores[0] >= target or scores[1] >= target

func get_terminal_value(player: int) -> float:
	return 1.0 if scores[player] >= target else -1.0

## Compares the points each player still needs. The player to move is credited
## with what the turn is expected to bring, and the other player with half of a
## fresh turn. Holding, rolling and busting then agree with each other from one
## position to the next. If they do not, searches of different depths disagree
## wildly.
func evaluate(player: int) -> float:
	if scores[current] + turn_total >= target:
		return 1.0 if player == current else -1.0
	var points: Array[float] = [float(scores[0]), float(scores[1])]
	points[current] += turn_value(turn_total)
	points[1 - current] += turn_value(0) * 0.5
	var need: Array[float] = [0.0, 0.0]
	for p in 2:
		need[p] = maxf(target - points[p], 1.0)
	var other := 1 - player
	return (need[other] - need[player]) / (need[other] + need[player])

## Points a turn is expected to bank from a turn total of `total`, for a player
## who holds at HOLD_AT. A fresh turn is worth about 8.
static func turn_value(total: int) -> float:
	if total >= HOLD_AT:
		return total
	if _turn_values.is_empty():
		_turn_values.resize(HOLD_AT)
		for k in range(HOLD_AT - 1, -1, -1):
			var sum := 0.0
			for face in range(2, SIDES + 1):
				var next := k + face
				sum += next if next >= HOLD_AT else _turn_values[next]
			_turn_values[k] = sum / SIDES
	return _turn_values[total]
