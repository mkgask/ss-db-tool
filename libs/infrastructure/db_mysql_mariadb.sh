#!/usr/bin/env bash

# MySQL/MariaDB operations

connectMysql() {
	# $1: assoc array name with connection options
	local -n _o="$1"
	local args=("-h" "${_o[host]:-localhost}")
	[[ -n "${_o[port]:-}" ]] && args+=("-P" "${_o[port]}")
	[[ -n "${_o[user]:-}" ]] && args+=("-u" "${_o[user]}")
	[[ -n "${_o[password]:-}" ]] && args+=("-p${_o[password]}")
	
	# Test connection with a simple query
	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	if ! timeout "$t_out" mysql "${args[@]}" "${_o[database]}" -e "SELECT 1;" >/dev/null 2>&1; then
		return 1
	fi
	return 0
}

executeMysqldump() {
	local -n _o="$1"
	
	# Dry-run only: simulate mysqldump execution (test mode handled in service layer)
	if [[ "${_o[dry_run]:-}" == "1" ]]; then
		echo "-- Mock mysqldump output for database: ${_o[database]}"
		echo "-- Host: ${_o[host]:-localhost}, User: ${_o[user]:-}"
		[[ -n "${_o[table]:-}" ]] && echo "-- Table: ${_o[table]}"
		echo "SELECT 1; -- Mock backup data"
		return 0
	fi
	
	local args=("-h" "${_o[host]:-localhost}")
	[[ -n "${_o[port]:-}" ]] && args+=("-P" "${_o[port]}")
	[[ -n "${_o[user]:-}" ]] && args+=("-u" "${_o[user]}")
	[[ -n "${_o[password]:-}" ]] && args+=("-p${_o[password]}")
	[[ -n "${_o[table]:-}" ]] && args+=("${_o[database]}" "${_o[table]}") || args+=("${_o[database]}")
	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	timeout "$t_out" mysqldump "${args[@]}"
}

executeMysqlRestore() {
	local -n _o="$1"
	
	# Test mode or dry-run: simulate mysql restore execution
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]] || [[ "${_o[dry_run]:-}" == "1" ]]; then
		logInfo "[MOCK] Would execute mysql restore for database: ${_o[database]}"
		return 0
	fi
	
	local args=("-h" "${_o[host]:-localhost}")
	[[ -n "${_o[port]:-}" ]] && args+=("-P" "${_o[port]}")
	[[ -n "${_o[user]:-}" ]] && args+=("-u" "${_o[user]}")
	[[ -n "${_o[password]:-}" ]] && args+=("-p${_o[password]}")
	local t_out="${_o[timeout]:-10}"
	[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
	timeout "$t_out" mysql "${args[@]}" "${_o[database]}" < "${_o[input_file]}"
}
