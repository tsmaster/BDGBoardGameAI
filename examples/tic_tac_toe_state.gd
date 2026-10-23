class_name TicTacToeState
extends BDGGameState
## Reference implementation of BDGGameState. Moves are cell indices 0..8.

const LINES := [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]

var cells: Array[int] = [-1, -1, -1, -1, -1, -1, -1, -1, -1]  # -1 empty, else player
var current := 0

func clone() -> BDGGameState:
	var s := TicTacToeState.new()
	s.cells = cells.duplicate()
	s.current = current
	return s

func get_current_player() -> int:
	return current

func get_legal_moves() -> Array:
	var out := []
	if _winner() != -1:
		return out
	for i in 9:
		if cells[i] == -1:
			out.append(i)
	return out

func apply_move(move: Variant) -> void:
	cells[move] = current
	current = 1 - current

func is_terminal() -> bool:
	return _winner() != -1 or not cells.has(-1)

func get_terminal_value(player: int) -> float:
	var w := _winner()
	if w == -1:
		return 0.0
	return 1.0 if w == player else -1.0

func _winner() -> int:
	for l in LINES:
		var c := cells[l[0]]
		if c != -1 and c == cells[l[1]] and c == cells[l[2]]:
			return c
	return -1

## Optional helpers used by examples/play_cli.gd (not part of BDGGameState).
func render() -> String:
	var rows := []
	for r in 3:
		var cols := []
		for c in 3:
			var v := cells[r * 3 + c]
			cols.append(str(r * 3 + c + 1) if v == -1 else ("X" if v == 0 else "O"))
		rows.append(" " + " | ".join(cols))
	return "\n---+---+---\n".join(rows)

func describe_move(move: Variant) -> String:
	return str(move + 1)

func player_label(player: int) -> String:
	return "X" if player == 0 else "O"
