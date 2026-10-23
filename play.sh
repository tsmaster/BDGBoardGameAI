#!/usr/bin/env bash
# Play against an AI in the terminal.
# Usage: ./play.sh [game] [ai] [strength] [first|second]
#   game:     tictactoe | cromwell                         (default tictactoe)
#   ai:       Random | Minimax | "Minimax (alpha-beta)" | MCTS   (default MCTS)
#   strength: minimax plies or MCTS iterations; 0 = default    (default 0)
#   side:     first (you move first) | second                  (default first)
# Examples:
#   ./play.sh tictactoe "Minimax (alpha-beta)" 9
#   ./play.sh cromwell MCTS 3000 second
# Set GODOT to override the engine binary.
set -u
cd "$(dirname "$0")"
GODOT="${GODOT:-../../GodotEngine/4.7/Godot_v4.7.2-stable_linux.x86_64}"
if [[ ! -x "$GODOT" ]]; then
	echo "Godot binary not found or not executable: $GODOT (set GODOT=/path/to/godot)" >&2
	exit 2
fi
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then sed -n '2,12p' "$0"; exit 0; fi

[[ -f .godot/global_script_class_cache.cfg ]] || "$GODOT" --headless --path . --import >/dev/null 2>&1

exec "$GODOT" --headless --path . -s examples/play_cli.gd -- \
	"${1:-tictactoe}" "${2:-MCTS}" "${3:-0}" "${4:-first}" 2> >(grep -vE "leaked|cleanup \(core" >&2)
