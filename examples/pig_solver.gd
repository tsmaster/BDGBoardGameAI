class_name PigSolver
extends RefCounted
## Computes optimal Pig: for every position, the chance that the player to move
## wins when both players play perfectly. Method from Neller and Presser,
## "Optimal Play of the Dice Game Pig" (2004).

const TOLERANCE := 1e-9

var target: int
## Indexed by [own score, opponent score, turn total].
var _win := PackedFloat64Array()

func _init(p_target: int = 100) -> void:
	target = p_target
	_win.resize(target * target * target)
	# Scores never go down, so solve the highest score sums first. Within one
	# sum, positions depend on each other, so repeat until they settle.
	for total in range(2 * target - 2, -1, -1):
		var change := 1.0
		while change > TOLERANCE:
			change = 0.0
			for i in range(maxi(0, total - target + 1), mini(total, target - 1) + 1):
				change = maxf(change, _sweep(i, total - i))

## Updates every turn total for one pair of scores and returns the largest
## change. Written without calls to win(), because this is the slow part.
func _sweep(i: int, j: int) -> float:
	var change := 0.0
	var after_one := 1.0 - _win[(j * target + i) * target]
	var base := (i * target + j) * target
	# Turn totals from here up win by holding.
	var needed := target - i
	# Highest first, since each total depends on the ones above it.
	for k in range(needed - 1, -1, -1):
		var sum := after_one
		for face in range(2, PigState.SIDES + 1):
			var next := k + face
			sum += 1.0 if next >= needed else _win[base + next]
		var best := sum / PigState.SIDES
		if k > 0:
			best = maxf(best, 1.0 - _win[(j * target + i + k) * target])
		change = maxf(change, absf(best - _win[base + k]))
		_win[base + k] = best
	return change

## Win chance for the player to move, with `i` points against `j` and a turn
## total of `k`.
func win(i: int, j: int, k: int) -> float:
	if i + k >= target:
		return 1.0
	return _win[_index(i, j, k)]

## Win chance if that player rolls, then plays perfectly.
func roll_value(i: int, j: int, k: int) -> float:
	var sum := 1.0 - win(j, i, 0)
	for face in range(2, PigState.SIDES + 1):
		sum += win(i, j, k + face)
	return sum / PigState.SIDES

## Win chance if that player holds, then plays perfectly.
func hold_value(i: int, j: int, k: int) -> float:
	if i + k >= target:
		return 1.0
	return 1.0 - win(j, i + k, 0)

func best_move(state: PigState) -> String:
	var legal := state.get_legal_moves()
	if legal.size() == 1:
		return legal[0]
	var i := state.scores[state.current]
	var j := state.scores[1 - state.current]
	var k := state.turn_total
	return PigState.ROLL if roll_value(i, j, k) > hold_value(i, j, k) else PigState.HOLD

func _index(i: int, j: int, k: int) -> int:
	return (i * target + j) * target + k
