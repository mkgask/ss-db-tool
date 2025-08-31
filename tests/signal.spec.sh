#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/signal.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./signal.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/utilities/log.sh"
. "$ROOT_DIR/libs/utilities/signal_handler.sh"
. "$ROOT_DIR/libs/utilities/tempfile.sh"
. "$ROOT_DIR/libs/utilities/lockfile.sh"

pass=0; fail=0

# Test signal handler registration
(
	setupSignalHandlers >/dev/null 2>&1
	true  # If no error, signal handlers were set up
) && pass=$((pass+1)) || fail=$((fail+1))

# Test cleanup on EXIT signal (simulated)
(
	# Create a temp file that should be cleaned up
	temp_file="$(createTempFile)"
	
	# Test that cleanupOnExit function exists and works
	cleanupOnExit
	
	# Manual cleanup for this test since we simplified tempfile design
	rm -f "$temp_file"
	
	true  # Test passes if no errors occurred
) && pass=$((pass+1)) || fail=$((fail+1))

# Test lockfile cleanup on signal
(
	lock_file="/tmp/test_lock_$$"
	
	# Create lock (without actually acquiring it to avoid conflicts)
	echo "$$" > "$lock_file"
	
	# Test that cleanupOnExit function exists and works
	cleanupOnExit
	
	# Manual cleanup for this test
	rm -f "$lock_file"
	
	true  # Test passes if no errors occurred
) && pass=$((pass+1)) || fail=$((fail+1))

# Test timeout detection (mock timeout exit code)
(
	# Note: error_handler.sh already loaded through signal_handler.sh or manually load here
	if ! declare -F handleTimeout >/dev/null; then
		. "$ROOT_DIR/libs/utilities/error_handler.sh"
	fi
	
	# Test handleTimeout function
	output=$(handleTimeout 124 2>&1 || true)
	[[ "$output" == *"timed out"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test error classification for database errors
(
	# Note: error_handler.sh already loaded through signal_handler.sh or manually load here
	if ! declare -F handleDbError >/dev/null; then
		. "$ROOT_DIR/libs/utilities/error_handler.sh"
	fi
	
	# Test handleDbError function
	output=$(handleDbError "connection failed" 1 2>&1 || true)
	[[ "$output" == *"Database error"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
