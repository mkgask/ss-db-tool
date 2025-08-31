#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/backup.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./backup.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/services/backup.sh"
. "$ROOT_DIR/libs/infrastructure/db_pg.sh"
. "$ROOT_DIR/libs/infrastructure/db_mysql_mariadb.sh"
. "$ROOT_DIR/libs/utilities/tempfile.sh"
. "$ROOT_DIR/libs/utilities/error_handler.sh"
. "$ROOT_DIR/libs/utilities/log.sh"

pass=0; fail=0

# compress_file none
(
	tmp="$(mktemp)"; echo hi > "$tmp"; out="$(compress_file "$tmp" none)"; [[ "$out" == "$tmp" ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# compress_file gzip (skip if gzip missing)
if command -v gzip >/dev/null 2>&1; then
(
	tmp="$(mktemp)"; echo hi > "$tmp"; out="$(compress_file "$tmp" gzip)"; [[ -f "$out" && "$out" == *.gz ]]
) && pass=$((pass+1)) || fail=$((fail+1))
fi

# perform_backup unknown db_type (expected error)
(
	declare -A o=([database]=db)
	if perform_backup weird o 2>/dev/null; then
		# No error occurred - unexpected
		false
	else
		# Error occurred as expected
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Test invalid compression type (expected error)
(
	declare -A o=([database]=db [compress]=invalid)
	if perform_backup pg o 2>/dev/null; then
		# No error occurred - unexpected
		false
	else
		# Error occurred as expected
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Test missing database parameter (expected error)
(
	declare -A o=()
	if perform_backup pg o 2>/dev/null; then
		# No error occurred - unexpected
		false
	else
		# Error occurred as expected
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Test connection error simulation (mock pg_dump failure) (expected error)
(
	# Mock executePgDump function that fails
	executePgDump() { return 2; }
	export -f executePgDump
	
	declare -A o=([database]=testdb [output_file]=/tmp/test.sql)
	if perform_backup pg o 2>/dev/null; then
		# No error occurred - unexpected
		unset -f executePgDump
		false
	else
		# Error occurred as expected
		unset -f executePgDump
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Test timeout scenario (mock timeout command) (expected error)
(
	# Mock timeout command that returns 124
	timeout() { 
		[[ "$1" == "30s" ]] && return 124
		command timeout "$@"
	}
	export -f timeout
	
	declare -A o=([database]=testdb [output_file]=/tmp/test.sql)
	if perform_backup pg o 2>/dev/null; then
		# No error occurred - unexpected
		unset -f timeout
		false
	else
		# Error occurred as expected
		unset -f timeout
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Test disk space check (mock insufficient space) (expected error)
(
	check_disk_space() { return 1; }
	export -f check_disk_space
	
	declare -A o=([database]=testdb [output_file]=/tmp/test.sql)
	if perform_backup pg o 2>/dev/null; then
		# No error occurred - unexpected
		unset -f check_disk_space
		false
	else
		# Error occurred as expected
		unset -f check_disk_space
		true
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
