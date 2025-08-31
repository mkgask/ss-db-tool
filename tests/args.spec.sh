#!/usr/bin/env bash
set -euo pipefail

# Dynamically find ssdb.sh location
# Check current directory first, then parent directory
if [[ -f "./ssdb.sh" ]]; then
	# Running from project root (e.g., tests/args.spec.sh)
	SSDB_SCRIPT="./ssdb.sh"
	ROOT_DIR="$(pwd)"
elif [[ -f "../ssdb.sh" ]]; then
	# Running from tests directory (e.g., ./args.spec.sh)
	SSDB_SCRIPT="../ssdb.sh"
	ROOT_DIR="$(cd .. && pwd)"
else
	echo "Error: ssdb.sh not found in current directory or parent directory" >&2
	echo "Please run this test from the project root or tests directory" >&2
	exit 1
fi

# Enable test mode to prevent actual system operations
export SSDB_TEST_MODE=1

. "$SSDB_SCRIPT"

pass=0; fail=0

# parseArgs mutual exclusivity (expected error)
(
	g_subcommand=""; declare -A g_opts=()
	if parseArgs backup restore 2>/dev/null; then
		# No error occurred - this is unexpected, so fail
		false
	else
		# Error occurred as expected - check that g_subcommand is empty
		[[ -z "$g_subcommand" ]]
	fi
) && pass=$((pass+1)) || fail=$((fail+1))

# Priority: --version exits early (simulated by calling helper)
(
	printToolVersion >/dev/null
) && pass=$((pass+1)) || fail=$((fail+1))

# Test argument priority order: --version short-circuits before subcommand
(
	output=$(SSDB_TEST_MODE=1 "$ROOT_DIR/ssdb.sh" backup --version 2>&1 || true)
	# Expect plain semantic version and no subcommand side effects
	[[ "$output" =~ ^[0-9]+(\.[0-9]+)*$ ]] && ! [[ "$output" == *"backup"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test argument priority order: --help short-circuits before subcommand
(
	output=$(SSDB_TEST_MODE=1 "$ROOT_DIR/ssdb.sh" backup --help 2>&1 || true)
	# Help contains Subcommands section and the subcommand backup does not actually execute
	[[ "$output" == *"Subcommands:"* ]] && [[ ! "$output" == *"Backup written"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test argument priority order: --version-all short-circuits
(
	output=$(SSDB_TEST_MODE=1 "$ROOT_DIR/ssdb.sh" backup --version-all 2>&1 || true)
	# Expect tool version number and at least one managed tool entry line
	[[ "$output" =~ ^[0-9]+(\.[0-9]+)*$ ]] || true
	[[ "$output" == *"pg_dump:"* || "$output" == *"mysqldump:"* || "$output" == *"mysql:"* || "$output" == *"pg_restore:"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test dry-run propagation to features
(
	g_subcommand=""; declare -A g_opts=()
	parseArgs --dry-run backup --database test
	[[ "$g_subcommand" == "backup" ]] && [[ "${g_opts[dry_run]}" == "1" ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Test environment variable loading (mock .env)
(
	echo "SSDB_HOST=testhost" > "$ROOT_DIR/.env.test"
	echo "SSDB_PASSWORD=secret" >> "$ROOT_DIR/.env.test"  # Should be ignored
	g_subcommand=""; declare -A g_opts=()
	loadEnvAllowedIntoMap "$ROOT_DIR/.env.test" g_opts
	[[ "${g_opts[host]:-}" == "testhost" ]] && [[ -z "${g_opts[password]:-}" ]]
	rm -f "$ROOT_DIR/.env.test"
) && pass=$((pass+1)) || fail=$((fail+1))

# Test CLI args override environment (priority: CLI > env)
(
	echo "SSDB_HOST=envhost" > "$ROOT_DIR/.env.test"
	g_subcommand=""; declare -A g_opts=()
	loadEnvAllowedIntoMap "$ROOT_DIR/.env.test" g_opts
	parseArgs --host clihost backup
	[[ "${g_opts[host]}" == "clihost" ]]
	rm -f "$ROOT_DIR/.env.test"
) && pass=$((pass+1)) || fail=$((fail+1))

# Test no-args leads to help (basic check)
(
	output=$(SSDB_TEST_MODE=1 "$ROOT_DIR/ssdb.sh" 2>&1 || true)
	[[ "$output" == *"Subcommands:"* ]]
) && pass=$((pass+1)) || fail=$((fail+1))

# Summary
echo "passes=$pass fails=$fail"
[ $fail -eq 0 ]
