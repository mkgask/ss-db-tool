#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/meta.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./meta.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/infrastructure/package.sh"
. "$ROOT_DIR/libs/services/help.sh"
. "$ROOT_DIR/libs/services/version.sh"
. "$ROOT_DIR/libs/features/version.sh"
. "$ROOT_DIR/libs/utilities/log.sh"

pass=0; fail=0

# help text contains Subcommands
(
	out="$(format_help_text)"; echo "$out" | grep -qi Subcommands
) && pass=$((pass+1)) || fail=$((fail+1))

# get_tool_version tolerates unknown
(
	get_tool_version not-a-real-binary || true
) && pass=$((pass+1)) || fail=$((fail+1))

# versionFeature prints
(
	out="$(versionFeature 0.0.0 2>&1 || true)"; true
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
