#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/utilities.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./utilities.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/utilities/log.sh"
. "$ROOT_DIR/libs/utilities/config.sh"

pass=0; fail=0

# validateOptions
(
	declare -A o=([compress]=gzip)
	validateOptions o
) && pass=$((pass+1)) || fail=$((fail+1))

# validateOptions with invalid compress value (expected error)
(
	declare -A o=([compress]=weird)
	if validateOptions o 2>/dev/null; then
		# No error occurred - unexpected
		false
	else
		# Error occurred as expected
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# loadConfigDefaults
(
	declare -A o=()
	loadConfigDefaults o
	[[ "${o[output_dir]}" == "./backups" ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# mergeEnvironmentOverrides
(
	export SSDB_HOST=envhost
	declare -A o=([host]=cli)
	mergeEnvironmentOverrides o
	[[ "${o[host]}" == "envhost" ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
