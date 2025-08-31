#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/tempfile.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./tempfile.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/utilities/tempfile.sh"

pass=0; fail=0

# Test temp file creation
f="$(createTempFile)"
if [[ -f "$f" ]]; then
	# Test that file has secure permissions (600)
	if [[ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f" 2>/dev/null)" == "600" ]]; then
		pass=$((pass+1))
	else
		fail=$((fail+1))
	fi
	# Manual cleanup since we no longer have registry
	rm -f "$f"
else
	fail=$((fail+1))
fi

# Test that multiple calls return different files
f1="$(createTempFile)"
f2="$(createTempFile)"
if [[ "$f1" != "$f2" && -f "$f1" && -f "$f2" ]]; then
	pass=$((pass+1))
	rm -f "$f1" "$f2"
else
	fail=$((fail+1))
	rm -f "$f1" "$f2"
fi

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
