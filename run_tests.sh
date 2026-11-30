#!/usr/bin/env bash
# Usage: ./run_tests.sh [tictactoe|cromwell|chance|pig|all]    (default: tictactoe)
# Set GODOT to override the engine binary.
set -u
cd "$(dirname "$0")"
GODOT="${GODOT:-../../GodotEngine/4.7/Godot_v4.7.2-stable_linux.x86_64}"
which="${1:-tictactoe}"

if [[ ! -x "$GODOT" ]]; then
	echo "Godot binary not found or not executable: $GODOT (set GODOT=/path/to/godot)" >&2
	exit 2
fi

case "$which" in
	tictactoe) tests=(test_tictactoe) ;;
	cromwell)  tests=(test_cromwell) ;;
	chance)    tests=(test_chance) ;;
	pig)       tests=(test_pig) ;;
	all)       tests=(test_tictactoe test_cromwell test_chance test_pig) ;;
	*) echo "Unknown test '$which' (tictactoe|cromwell|chance|pig|all)" >&2; exit 2 ;;
esac

# Register class_name scripts (needed on a fresh checkout).
"$GODOT" --headless --path . --import >/dev/null 2>&1

status=0
for t in "${tests[@]}"; do
	echo "=== $t ==="
	"$GODOT" --headless --path . -s "examples/$t.gd" 2>&1 | grep -vE "leaked|cleanup \(core|^$|^Godot Engine"
	[[ ${PIPESTATUS[0]} -eq 0 ]] || status=1
done

[[ $status -eq 0 ]] && echo "ALL PASSED" || echo "SOME TESTS FAILED"
exit $status
