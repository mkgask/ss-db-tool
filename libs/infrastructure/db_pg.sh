#!/usr/bin/env bash

# PostgreSQL operations

connectPg() {
	# $1: assoc array name with connection options
	local -n _o="$1"
	local args=("-h" "${_o[host]:-localhost}")
	[[ -n "${_o[port]:-}" ]] && args+=("-p" "${_o[port]}")
	[[ -n "${_o[user]:-}" ]] && args+=("-U" "${_o[user]}")
	args+=("-d" "${_o[database]}")
	
	# Test connection with a simple query
	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	if ! PGPASSWORD="${_o[password]:-}" timeout "$t_out" psql "${args[@]}" -c "SELECT 1;" >/dev/null 2>&1; then
		return 1
	fi
	return 0
}

executePgDump() {
	# $1: assoc array name with options
	local -n _o="$1"
	
	# Dry-run only: simulate pg_dump execution (test mode handled in service layer)
	if [[ "${_o[dry_run]:-}" == "1" ]]; then
		echo "-- Mock pg_dump output for database: ${_o[database]}"
		echo "-- Host: ${_o[host]:-localhost}, User: ${_o[user]:-}"
		[[ -n "${_o[table]:-}" ]] && echo "-- Table: ${_o[table]}"
		echo "SELECT 1; -- Mock backup data"
		return 0
	fi
	
	local args=("-h" "${_o[host]:-localhost}")
	[[ -n "${_o[port]:-}" ]] && args+=("-p" "${_o[port]}")
	[[ -n "${_o[user]:-}" ]] && args+=("-U" "${_o[user]}")
	[[ -n "${_o[table]:-}" ]] && args+=("-t" "${_o[table]}")
	args+=("${_o[database]}")
	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	PGPASSWORD="${_o[password]:-}" timeout "$t_out" pg_dump "${args[@]}"
}

executePgRestore() {
	local -n _o="$1"

	# Test mode or dry-run: simulate when not explicitly mocked; if psql is mocked as a function, let it run
	if { [[ "${SSDB_TEST_MODE:-}" == "1" ]] || [[ "${_o[dry_run]:-}" == "1" ]]; } && [[ "$(type -t psql 2>/dev/null || echo)" != "function" ]]; then
		logInfo "[MOCK] Would execute psql restore for database: ${_o[database]}"
		return 0
	fi

	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	PGPASSWORD="${_o[password]:-}" timeout "$t_out" psql -h "${_o[host]:-localhost}" ${_o[port]:+ -p "${_o[port]}"} -U "${_o[user]}" -d "${_o[database]}" -f "${_o[input_file]}"
}
