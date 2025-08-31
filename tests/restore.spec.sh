#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/restore.spec.sh)
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./restore.spec.sh)
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$ROOT_DIR/libs/services/restore.sh"
. "$ROOT_DIR/libs/utilities/tempfile.sh"
. "$ROOT_DIR/libs/utilities/error_handler.sh"
. "$ROOT_DIR/libs/utilities/log.sh"

pass=0; fail=0

# decompress_file passthrough
(
	echo "hello" > /tmp/rst.sql
	[[ "$(decompress_file /tmp/rst.sql)" == "hello" ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test invalid database type
(
	declare -A o=([database]=db [input_file]=/tmp/test.sql)
	! perform_restore invalid o 2>/dev/null
) && pass=$((pass+1)) || fail=$((fail+1))

# Test missing input file
(
	declare -A o=([database]=db [input_file]=/nonexistent/file.sql)
	! perform_restore pg o 2>/dev/null
) && pass=$((pass+1)) || fail=$((fail+1))

# Test connection error simulation (mock psql failure)
(
	# Mock psql command that fails
	psql() { return 2; }
	export -f psql
	
	echo "SELECT 1;" > /tmp/test_restore.sql
	declare -A o=([database]=testdb [input_file]=/tmp/test_restore.sql)
	! perform_restore pg o 2>/dev/null
	
	unset -f psql
	rm -f /tmp/test_restore.sql
) && pass=$((pass+1)) || fail=$((fail+1))

# Test timeout during restore (mock timeout command)
(
	# Mock timeout command that returns 124
	timeout() { 
		[[ "$1" == "30s" ]] && return 124
		command timeout "$@"
	}
	export -f timeout
	
	echo "SELECT 1;" > /tmp/test_restore.sql
	declare -A o=([database]=testdb [input_file]=/tmp/test_restore.sql)
	! perform_restore pg o 2>/dev/null
	
	unset -f timeout
	rm -f /tmp/test_restore.sql
) && pass=$((pass+1)) || fail=$((fail+1))

# Test decompression of gzip file
(
	if command -v gzip >/dev/null 2>&1; then
		echo "SELECT 1;" > /tmp/test.sql
		gzip /tmp/test.sql  # Creates /tmp/test.sql.gz
		content="$(decompress_file /tmp/test.sql.gz)"
		[[ "$content" == "SELECT 1;" ]]
		rm -f /tmp/test.sql.gz
	else
		true  # Skip test if gzip not available
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
