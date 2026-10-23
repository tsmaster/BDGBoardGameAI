class_name CromwellCheckersState
extends BDGGameState
## Cromwell's Checkers: 8x8 checkers with no kings. After a jump, if the same
## piece can jump again the SAME player moves again (one jump per move, so the
## chain is a run of consecutive moves by one player).
##
## Rules are options (pass a Dictionary to new(); unspecified keys keep defaults):
##   mandatory_capture      true   if any jump exists, a jump must be played
##   mandatory_continuation true   a jump chain must be continued; if false the
##                                 player may end it with the STOP move
##   men_jump_backward      false  men may capture backward (they still only
##                                 step forward)
##   stalemate_is_loss      true   a player with no legal move loses; if false
##                                 the game is a draw
##   rows_per_side          3      starting rows of men per side (1-3)
## Pieces always step forward only, so games terminate even with the options above.
##
## Move = Vector2i(from_square, to_square), square = row * 8 + col, or STOP.
## Player 0 starts at the bottom and moves toward row 0; player 1 starts at the
## top and moves toward row 7. Dark squares are (row + col) odd.

const SIZE := 8
## Ends an optional jump chain and passes the turn.
const STOP := Vector2i(-1, -1)

var mandatory_capture := true
var mandatory_continuation := true
var men_jump_backward := false
var stalemate_is_loss := true
var rows_per_side := 3

var cells: Array[int] = []   # -1 empty, else player id
var current := 0
var chain_piece := -1        # square that just jumped and may/must jump again, or -1

func _init(options: Dictionary = {}) -> void:
	for key in options:
		if not key in self:
			push_error("CromwellCheckersState: unknown option '%s'" % key)
		else:
			set(key, options[key])
	rows_per_side = clampi(rows_per_side, 1, 3)
	cells.resize(SIZE * SIZE)
	cells.fill(-1)
	for r in SIZE:
		for c in SIZE:
			if (r + c) % 2 == 1:
				if r < rows_per_side:
					cells[r * SIZE + c] = 1
				elif r >= SIZE - rows_per_side:
					cells[r * SIZE + c] = 0

## Build a position from 8 strings of 8 chars: '.' empty, 'x' player 0, 'o' player 1.
static func from_rows(rows: Array, to_move: int = 0, options: Dictionary = {}) -> CromwellCheckersState:
	var s := CromwellCheckersState.new(options)
	s.cells.fill(-1)
	for r in SIZE:
		for c in SIZE:
			match String(rows[r])[c]:
				"x": s.cells[r * SIZE + c] = 0
				"o": s.cells[r * SIZE + c] = 1
	s.current = to_move
	return s

func clone() -> BDGGameState:
	var s := CromwellCheckersState.new()
	s.mandatory_capture = mandatory_capture
	s.mandatory_continuation = mandatory_continuation
	s.men_jump_backward = men_jump_backward
	s.stalemate_is_loss = stalemate_is_loss
	s.rows_per_side = rows_per_side
	s.cells = cells.duplicate()
	s.current = current
	s.chain_piece = chain_piece
	return s

func get_current_player() -> int:
	return current

func get_legal_moves() -> Array:
	var moves := []
	if chain_piece != -1:
		_add_jumps(chain_piece, moves)
		if not mandatory_continuation:
			moves.append(STOP)
		return moves
	for sq in cells.size():
		if cells[sq] == current:
			_add_jumps(sq, moves)
	if not moves.is_empty() and mandatory_capture:
		return moves
	for sq in cells.size():
		if cells[sq] == current:
			_add_steps(sq, moves)
	return moves

func apply_move(move: Variant) -> void:
	if move == STOP:
		chain_piece = -1
		current = 1 - current
		return
	var from: int = move.x
	var to: int = move.y
	cells[to] = cells[from]
	cells[from] = -1
	var dr := to / SIZE - from / SIZE
	if absi(dr) == 2:
		cells[(from + to) / 2] = -1
		var more := []
		_add_jumps(to, more)
		if not more.is_empty():
			chain_piece = to
			return  # same player moves again
	chain_piece = -1
	current = 1 - current

func is_terminal() -> bool:
	return get_legal_moves().is_empty()

func get_terminal_value(player: int) -> float:
	# The player to move has no moves.
	if not stalemate_is_loss:
		return 0.0
	return -1.0 if player == current else 1.0

func evaluate(player: int) -> float:
	var mine := 0.0
	var theirs := 0.0
	for sq in cells.size():
		var p := cells[sq]
		if p == -1:
			continue
		var row := sq / SIZE
		var advance := (SIZE - 1 - row) if p == 0 else row   # 0..7
		var v := 1.0 + advance * 0.05
		if p == player:
			mine += v
		else:
			theirs += v
	return clampf((mine - theirs) / 12.0, -0.99, 0.99)

func _dir(player: int) -> int:
	return -1 if player == 0 else 1

func _add_steps(sq: int, out: Array) -> void:
	var r := sq / SIZE
	var c := sq % SIZE
	var nr := r + _dir(cells[sq])
	if nr < 0 or nr >= SIZE:
		return
	for dc in [-1, 1]:
		var nc: int = c + dc
		if nc >= 0 and nc < SIZE and cells[nr * SIZE + nc] == -1:
			out.append(Vector2i(sq, nr * SIZE + nc))

func _add_jumps(sq: int, out: Array) -> void:
	var p := cells[sq]
	var r := sq / SIZE
	var c := sq % SIZE
	var dirs := [_dir(p), -_dir(p)] if men_jump_backward else [_dir(p)]
	for dr: int in dirs:
		var mr := r + dr
		var lr := r + 2 * dr
		if lr < 0 or lr >= SIZE:
			continue
		for dc in [-1, 1]:
			var mc: int = c + dc
			var lc: int = c + 2 * dc
			if lc < 0 or lc >= SIZE:
				continue
			var over := cells[mr * SIZE + mc]
			if over != -1 and over != p and cells[lr * SIZE + lc] == -1:
				out.append(Vector2i(sq, lr * SIZE + lc))

## Optional helpers used by examples/play_cli.gd (not part of BDGGameState).
func render() -> String:
	var out := "  a b c d e f g h\n"
	for r in SIZE:
		out += "%d " % (SIZE - r)
		for c in SIZE:
			var v := cells[r * SIZE + c]
			out += ("x " if v == 0 else "o ") if v != -1 else (". " if (r + c) % 2 == 1 else "  ")
		out += "%d\n" % (SIZE - r)
	return out + "  a b c d e f g h"

func _square_name(sq: int) -> String:
	return "%s%d" % [char(97 + sq % SIZE), SIZE - sq / SIZE]

func describe_move(move: Variant) -> String:
	if move == STOP:
		return "stop"
	return "%s-%s" % [_square_name(move.x), _square_name(move.y)]

func player_label(player: int) -> String:
	return "x" if player == 0 else "o"
