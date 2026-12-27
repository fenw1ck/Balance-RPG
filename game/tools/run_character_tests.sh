#!/bin/bash
# The character suite (owner, 26 Dec 2026): run while building characters instead of the whole game's tests.
# Body, clothes, rigging and placement on the Characters-tab people.
cd "$(dirname "$0")/.."
GODOT=${GODOT:-~/godot/Godot_v4.7.2-stable_linux.x86_64}
fail=0
for t in tests/people_test.gd tests/character_fit_test.gd; do
	out=$(timeout 600 $GODOT --headless --path . -s $t 2>&1)
	echo "$out" | grep -E "FAIL|failed" 
	echo "$out" | grep -q "FAIL" && fail=1
	# a script that doesn't compile reports nothing: that's a failure too
	echo "$out" | grep -qE "SCRIPT ERROR|Compilation failed" && { echo "  FAIL $t: script errors"; echo "$out" | grep -E "SCRIPT ERROR" | head -3; fail=1; }
done
exit $fail
