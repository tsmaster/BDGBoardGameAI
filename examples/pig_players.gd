class_name PigPlayers
extends RefCounted
## Helpers shared by the Pig test and tournament.

## The usual rule of thumb: roll until the turn total reaches 20.
static func hold_at_20(state: PigState) -> String:
	var legal := state.get_legal_moves()
	if legal.size() == 1:
		return legal[0]
	return PigState.HOLD if state.turn_total >= 20 else PigState.ROLL

## Plays `games` games to 100, swapping who starts, and returns the share won by
## `a`. Each player is a Callable taking a PigState and returning a move.
static func win_rate(a: Callable, b: Callable, games: int, seed_value: int) -> float:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	var wins := 0
	for g in games:
		var s := PigState.new()
		var a_player := g % 2
		while true:
			s.resolve_chance_nodes(dice)
			if s.is_terminal():
				break
			var player: Callable = a if s.current == a_player else b
			s.apply_move(player.call(s))
		if s.get_terminal_value(a_player) > 0:
			wins += 1
	return float(wins) / games
