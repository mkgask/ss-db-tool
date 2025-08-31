#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/lockfile.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./lockfile.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/utilities/lockfile.sh"

pass=0; fail=0

(
	releaseLock || true
	acquireLock
	checkLockExists
	releaseLock
	! checkLockExists
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
